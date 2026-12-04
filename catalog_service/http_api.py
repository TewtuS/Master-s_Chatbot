"""HTTP adapter shared by local development and the Vercel Python function."""
import hmac
from http.server import BaseHTTPRequestHandler
import json
import logging
import os
from urllib.parse import parse_qs, urlsplit

from catalog_service.store import CatalogError, SEED, Store, freshness

MAX_BODY = 100_000

class CatalogHandler(BaseHTTPRequestHandler):
    def reply(self, status, payload):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Cache-Control', 'no-store')
        self.send_header('X-Content-Type-Options', 'nosniff')
        self.end_headers()
        self.wfile.write(body)

    def authenticate(self):
        token = os.environ.get('CATALOG_ADMIN_TOKEN', '')
        if len(token) < 24:
            raise CatalogError('Admin access is not configured. Set a server-side CATALOG_ADMIN_TOKEN of at least 24 characters.', 503)
        supplied = self.headers.get('Authorization', '')
        if not hmac.compare_digest(supplied.encode(), ('Bearer ' + token).encode()):
            raise CatalogError('Administrator access required.', 401)

    def handle_catalog(self, method):
        try:
            query = parse_qs(urlsplit(self.path).query)
            admin = method == 'POST' or query.get('admin') == ['1']
            if admin:
                self.authenticate()
            # Cloud deployments must never silently persist changes to /tmp.
            if os.environ.get('VERCEL') and not os.environ.get('CATALOG_DATABASE_URL'):
                if admin:
                    raise CatalogError('Persistent database is not connected. Configure CATALOG_DATABASE_URL before editing.', 503)
                seed = json.loads(SEED.read_text())
                programs = [freshness(p) for p in seed['programs'] if not query.get('school') or p['school_id'] == query['school'][0]]
                return self.reply(200, dict(programs=programs, storage='bundled_snapshot', editable=False, coverage_note=seed['coverage_note']))
            store = Store()
            if method == 'GET':
                if query.get('history'):
                    if not admin:
                        raise CatalogError('Administrator access required.', 401)
                    return self.reply(200, {'history': store.history(query['history'][0])})
                return self.reply(200, dict(programs=store.list(query.get('school', [None])[0], admin=admin), storage='postgresql' if store.url else 'sqlite', editable=admin, coverage_note=json.loads(SEED.read_text())['coverage_note']))
            try:
                size = int(self.headers.get('Content-Length', '0'))
            except ValueError:
                raise CatalogError('Invalid request size.') from None
            if size <= 0 or size > MAX_BODY:
                raise CatalogError('Request body must be between 1 and 100000 bytes.', 413)
            try:
                payload = json.loads(self.rfile.read(size))
            except (ValueError, UnicodeDecodeError):
                raise CatalogError('Request body must be valid JSON.') from None
            if not isinstance(payload, dict):
                raise CatalogError('Request body must be an object.')
            result = store.change(payload.get('action'), payload.get('program'), payload.get('expected_revision'), payload.get('note'))
            self.reply(200, {'program': result})
        except CatalogError as exc:
            self.reply(exc.status, {'error': str(exc)})
        except Exception as exc:
            # Database exceptions may contain connection details: log type only.
            logging.error('Catalog request failed: %s', type(exc).__name__)
            self.reply(503, {'error': 'Catalog storage is temporarily unavailable. Retry or check the server configuration.'})

    def do_GET(self):
        self.handle_catalog('GET')

    def do_POST(self):
        self.handle_catalog('POST')
