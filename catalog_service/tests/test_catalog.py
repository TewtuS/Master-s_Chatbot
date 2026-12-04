import copy
import datetime as dt
from http.server import ThreadingHTTPServer
import json
import os
from pathlib import Path
import tempfile
import threading
import unittest
from unittest.mock import patch
import urllib.error
import urllib.request

from catalog_service.http_api import CatalogHandler
from catalog_service.store import CatalogError, SEED, Store, freshness

class CatalogTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name) / 'catalog.sqlite3'
        self.env = patch.dict(os.environ, {'CATALOG_SQLITE_PATH': str(self.path), 'CATALOG_ADMIN_TOKEN': 'test-admin-token-with-at-least-24-characters'}, clear=True)
        self.env.start()
        self.addCleanup(self.env.stop)
        self.store = Store()
        self.record = copy.deepcopy(self.store.list('edinburgh', admin=True)[0])
        for source in self.record['sources']:
            source['checked_at'] = dt.date.today().isoformat()

    def test_school_scoping_and_six_sourced_records(self):
        self.assertEqual(6, len(self.store.list()))
        self.assertEqual(2, len(self.store.list('edinburgh')))
        self.assertTrue(all(p['school_id'] == 'ubc-vancouver' for p in self.store.list('ubc-vancouver')))

    def test_draft_publish_history_and_database_restart(self):
        old = self.store.list('edinburgh')[0]['summary']
        self.record['summary'] = 'A source-reviewed updated overview.'
        saved = self.store.change('save_draft', self.record, 1, 'Draft an updated overview.')
        self.assertEqual(old, Store(path=self.path).list('edinburgh')[0]['summary'])
        self.assertTrue(self.store.list('edinburgh', admin=True)[0]['has_unpublished_changes'])
        self.store.change('publish', saved, 2, 'Reviewed the official program page.')
        self.assertEqual(self.record['summary'], Store(path=self.path).list('edinburgh')[0]['summary'])
        self.assertEqual(2, len(self.store.history(self.record['id'])))

    def test_stale_editor_cannot_overwrite_another_revision(self):
        self.store.change('save_draft', self.record, 1, 'First editor save.')
        with self.assertRaises(CatalogError) as error:
            self.store.change('publish', self.record, 1, 'Second editor save.')
        self.assertEqual(409, error.exception.status)

    def test_unpublished_program_stays_hidden_after_reinitialization(self):
        self.store.change('unpublish', self.record, 1, 'Remove pending source review.')
        self.assertEqual(1, len(Store(path=self.path).list('edinburgh')))
        self.assertEqual(2, len(self.store.list('edinburgh', admin=True)))

    def test_invalid_or_cross_school_source_is_rejected(self):
        self.record['sources'][0]['url'] = 'https://www.grad.ubc.ca/some-page'
        with self.assertRaises(CatalogError):
            self.store.change('save_draft', self.record, 1, 'Bad source must fail.')

    def test_missing_fact_evidence_is_rejected(self):
        self.record['facts'][0]['source_id'] = 'missing'
        with self.assertRaises(CatalogError):
            self.store.change('publish', self.record, 1, 'Missing evidence must fail.')

    def test_old_sources_cannot_be_published(self):
        self.record['sources'][0]['checked_at'] = '2020-01-01'
        with self.assertRaises(CatalogError):
            self.store.change('publish', self.record, 1, 'Old source must fail.')
        self.assertTrue(freshness({'last_reviewed_at': '2020-01-01'})['needs_review'])

    def test_new_draft_is_not_visible_until_published(self):
        self.record['id'] = 'edinburgh-new-program'
        self.store.change('save_draft', self.record, 0, 'Create a new draft.')
        self.assertEqual(6, len(self.store.list()))
        self.assertEqual(7, len(self.store.list(admin=True)))

    def start_server(self):
        server = ThreadingHTTPServer(('127.0.0.1', 0), CatalogHandler)
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        return f'http://127.0.0.1:{server.server_port}/api/catalog'

    def test_http_authentication_and_public_draft_isolation(self):
        url = self.start_server()
        with self.assertRaises(urllib.error.HTTPError) as error:
            urllib.request.urlopen(url + '?admin=1')
        self.assertEqual(401, error.exception.code)
        payload = {'action': 'save_draft', 'program': self.record, 'expected_revision': 1, 'note': 'An authenticated draft change.'}
        req = urllib.request.Request(url, data=json.dumps(payload).encode(), headers={'Content-Type': 'application/json', 'Authorization': 'Bearer ' + os.environ['CATALOG_ADMIN_TOKEN']})
        with urllib.request.urlopen(req) as response:
            self.assertEqual(200, response.status)
        with urllib.request.urlopen(url + '?school=edinburgh') as response:
            body = json.load(response)
            self.assertEqual('sqlite', body['storage'])
            self.assertEqual(2, len(body['programs']))
            self.assertNotIn('revision', body['programs'][0])

    def test_cloud_without_database_is_readonly_and_honest(self):
        url = self.start_server()
        with patch.dict(os.environ, {'VERCEL': '1'}):
            with urllib.request.urlopen(url) as response:
                self.assertEqual('bundled_snapshot', json.load(response)['storage'])
            req = urllib.request.Request(url+'?admin=1', headers={'Authorization': 'Bearer '+os.environ['CATALOG_ADMIN_TOKEN']})
            with self.assertRaises(urllib.error.HTTPError) as error:
                urllib.request.urlopen(req)
            self.assertEqual(503, error.exception.code)

if __name__ == '__main__':
    unittest.main()
