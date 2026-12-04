"""Transactional catalog with SQLite locally and PostgreSQL in deployment."""
import copy
import datetime as dt
import json
import os
from pathlib import Path
import re
import sqlite3
import uuid
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
SEED = ROOT / 'assets/data/catalog_seed.json'
OFFICIAL_HOSTS = {
    'edinburgh': {'study.ed.ac.uk', 'www.ed.ac.uk'},
    'tu-delft': {'www.tudelft.nl', 'tudelft.nl'},
    'ubc-vancouver': {'www.grad.ubc.ca', 'www.cs.ubc.ca', 'masterdatascience.ubc.ca', 'vancouver.calendar.ubc.ca'},
}

class CatalogError(Exception):
    def __init__(self, message, status=400):
        super().__init__(message)
        self.status = status


def today():
    return dt.datetime.now(dt.timezone.utc).date().isoformat()


def freshness(record):
    result = copy.deepcopy(record)
    checked = record.get('last_reviewed_at')
    result['needs_review'] = not checked or (dt.date.fromisoformat(today()) - dt.date.fromisoformat(checked)).days > 30
    return result


def validate(record):
    if not isinstance(record, dict):
        raise CatalogError('Program must be an object.')
    if not re.fullmatch(r'[a-z0-9-]{3,90}', str(record.get('id', ''))):
        raise CatalogError('Use a stable program ID with lowercase letters, numbers and hyphens.')
    if record.get('school_id') not in OFFICIAL_HOSTS:
        raise CatalogError('Choose a supported school.')
    for key in ('name', 'degree', 'subject', 'intake', 'applicant_scope', 'summary'):
        if not isinstance(record.get(key), str) or not record[key].strip() or len(record[key]) > 2000:
            raise CatalogError(f'{key} is required (maximum 2000 characters).')
    sources = record.get('sources')
    if not isinstance(sources, list) or not 1 <= len(sources) <= 20:
        raise CatalogError('Add at least one official source (maximum 20).')
    ids = set()
    for source in sources:
        if not isinstance(source, dict):
            raise CatalogError('Invalid source.')
        sid = source.get('id')
        if not isinstance(sid, str) or not re.fullmatch(r'[a-z0-9-]{1,60}', sid) or sid in ids:
            raise CatalogError('Each source needs a unique ID.')
        ids.add(sid)
        try:
            url = urlsplit(str(source.get('url', '')))
            port = url.port
        except ValueError:
            raise CatalogError('Invalid official source URL.') from None
        if url.scheme != 'https' or url.hostname not in OFFICIAL_HOSTS[record['school_id']] or url.username or url.password or port not in (None, 443):
            raise CatalogError('Sources must use an official HTTPS domain for this school.')
        if not isinstance(source.get('title'), str) or not source['title'].strip():
            raise CatalogError('Each source needs a title.')
        try:
            checked = dt.date.fromisoformat(source['checked_at'])
            if checked > dt.date.fromisoformat(today()):
                raise ValueError()
        except (KeyError, TypeError, ValueError):
            raise CatalogError('Each source needs a valid checked date, not in the future.') from None
    facts = record.get('facts')
    if not isinstance(facts, list) or not 1 <= len(facts) <= 40:
        raise CatalogError('Add at least one sourced fact (maximum 40).')
    for fact in facts:
        if not isinstance(fact, dict):
            raise CatalogError('Invalid fact.')
        for key in ('label', 'value', 'scope'):
            if not isinstance(fact.get(key), str) or not fact[key].strip() or len(fact[key]) > 2000:
                raise CatalogError('Every fact needs a label, value and applicability scope.')
        if fact.get('source_id') not in ids:
            raise CatalogError('Every fact must reference one of this program’s sources.')
    return copy.deepcopy(record)


class Store:
    def __init__(self, path=None, database_url=None):
        self.url = database_url if database_url is not None else os.environ.get('CATALOG_DATABASE_URL')
        self.path = Path(path or os.environ.get('CATALOG_SQLITE_PATH', ROOT / '.catalog-data/catalog.sqlite3'))
        if not self.url and os.environ.get('VERCEL'):
            raise CatalogError('Persistent catalog storage is not connected. Configure CATALOG_DATABASE_URL.', 503)
        if not self.url:
            self.path.parent.mkdir(parents=True, exist_ok=True)
        self.initialize()

    def connect(self):
        if self.url:
            import psycopg
            return psycopg.connect(self.url, connect_timeout=10)
        conn = sqlite3.connect(self.path, timeout=10)
        conn.execute('PRAGMA foreign_keys = ON')
        return conn

    def execute(self, conn, sql, args=()):
        return conn.execute(sql.replace('?', '%s') if self.url else sql, args)

    def initialize(self):
        with self.connect() as conn:
            self.execute(conn, '''CREATE TABLE IF NOT EXISTS catalog_programs (
                id TEXT PRIMARY KEY, school_id TEXT NOT NULL, revision INTEGER NOT NULL,
                draft TEXT NOT NULL, published TEXT)''')
            self.execute(conn, '''CREATE TABLE IF NOT EXISTS catalog_audit (
                id TEXT PRIMARY KEY, program_id TEXT NOT NULL, action TEXT NOT NULL,
                revision INTEGER NOT NULL, happened_at TEXT NOT NULL, note TEXT NOT NULL, snapshot TEXT NOT NULL)''')
            for program in json.loads(SEED.read_text())['programs']:
                validate(program)
                text = json.dumps(program)
                self.execute(conn, '''INSERT INTO catalog_programs (id, school_id, revision, draft, published)
                    VALUES (?, ?, 1, ?, ?) ON CONFLICT (id) DO NOTHING''', (program['id'], program['school_id'], text, text))
        # sqlite's connection context commits, but does not close the connection.
        conn.close()

    def list(self, school_id=None, admin=False):
        conn = self.connect()
        try:
            sql = 'SELECT id, school_id, revision, draft, published FROM catalog_programs'
            args = ()
            if school_id:
                sql += ' WHERE school_id = ?'
                args = (school_id,)
            rows = self.execute(conn, sql + ' ORDER BY school_id, id', args).fetchall()
            result = []
            for pid, sid, rev, draft, published in rows:
                if school_id and sid != school_id:
                    continue
                if admin:
                    record = json.loads(draft)
                    record.update(revision=rev, has_published_version=published is not None,
                                  has_unpublished_changes=published != draft)
                elif published:
                    record = json.loads(published)
                else:
                    continue
                result.append(freshness(record))
            return result
        finally:
            conn.close()

    def change(self, action, record, expected_revision, note):
        if action not in ('save_draft', 'publish', 'unpublish'):
            raise CatalogError('Unknown action.')
        if not isinstance(expected_revision, int) or isinstance(expected_revision, bool) or expected_revision < 0:
            raise CatalogError('A valid expected revision is required.')
        if not isinstance(note, str) or not 5 <= len(note.strip()) <= 1000:
            raise CatalogError('Add a review note between 5 and 1000 characters.')
        record = validate(record)
        # Server-owned lifecycle fields cannot be supplied by the client.
        for key in ('revision', 'has_published_version', 'has_unpublished_changes', 'needs_review', 'status', 'last_reviewed_at', 'review_note'):
            record.pop(key, None)
        record['status'] = 'draft'
        conn = self.connect()
        try:
            if not self.url:
                conn.execute('BEGIN IMMEDIATE')
            row = self.execute(conn, 'SELECT revision, school_id, draft FROM catalog_programs WHERE id = ?' + (' FOR UPDATE' if self.url else ''), (record['id'],)).fetchone()
            if (row and row[0] != expected_revision) or (not row and expected_revision != 0):
                raise CatalogError('This record changed. Reload before saving so no one’s work is overwritten.', 409)
            if row and row[1] != record['school_id']:
                raise CatalogError('A program cannot be moved to another school; create a new record.')
            if action == 'unpublish' and not row:
                raise CatalogError('Program not found.', 404)
            revision = expected_revision + 1
            if action == 'publish':
                if any((dt.date.fromisoformat(today()) - dt.date.fromisoformat(s['checked_at'])).days > 30 for s in record['sources']):
                    raise CatalogError('Recheck sources older than 30 days before publishing.')
                record.update(status='published', last_reviewed_at=today(), review_note=note.strip())
            text = json.dumps(record)
            if row:
                self.execute(conn, 'UPDATE catalog_programs SET revision = ?, draft = ? WHERE id = ?', (revision, text, record['id']))
            else:
                self.execute(conn, 'INSERT INTO catalog_programs (id, school_id, revision, draft) VALUES (?, ?, ?, ?)', (record['id'], record['school_id'], revision, text))
            if action == 'publish':
                self.execute(conn, 'UPDATE catalog_programs SET published = ? WHERE id = ?', (text, record['id']))
            elif action == 'unpublish':
                self.execute(conn, 'UPDATE catalog_programs SET published = NULL WHERE id = ?', (record['id'],))
            now = dt.datetime.now(dt.timezone.utc).isoformat()
            self.execute(conn, 'INSERT INTO catalog_audit VALUES (?, ?, ?, ?, ?, ?, ?)', (str(uuid.uuid4()), record['id'], action, revision, now, note.strip(), text))
            conn.commit()
            return dict(record, revision=revision)
        except Exception:
            conn.rollback()
            raise
        finally:
            conn.close()

    def history(self, program_id):
        conn = self.connect()
        try:
            rows = self.execute(conn, 'SELECT action, revision, happened_at, note FROM catalog_audit WHERE program_id = ? ORDER BY revision DESC', (program_id,)).fetchall()
            return [dict(action=a, revision=r, happened_at=t, note=n) for a, r, t, n in rows]
        finally:
            conn.close()
