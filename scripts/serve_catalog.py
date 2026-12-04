"""Serve the Flutter release build, admin editor and persistent local API."""
import os
from pathlib import Path
import secrets
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from catalog_service.http_api import CatalogHandler

DATA = ROOT / '.catalog-data'
DATA.mkdir(exist_ok=True)
(DATA / '.gitignore').write_text('*\n!.gitignore\n')
generated_token = not os.environ.get('CATALOG_ADMIN_TOKEN')
if generated_token:
    token_file = DATA / 'admin-token'
    if not token_file.exists():
        token_file.write_text(secrets.token_urlsafe(32))
        token_file.chmod(0o600)
    os.environ['CATALOG_ADMIN_TOKEN'] = token_file.read_text().strip()

class LocalHandler(CatalogHandler, SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT / 'build/web'), **kwargs)

    def do_GET(self):
        path = urlsplit(self.path).path
        if path == '/api/catalog':
            return self.handle_catalog('GET')
        if path in ('/admin', '/admin/', '/admin/index.html'):
            body = (ROOT / 'web/admin/index.html').read_bytes()
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        return SimpleHTTPRequestHandler.do_GET(self)

    def do_POST(self):
        if urlsplit(self.path).path != '/api/catalog':
            return self.reply(404, {'error': 'Not found.'})
        return self.handle_catalog('POST')

if __name__ == '__main__':
    port = int(os.environ.get('PORT', '8080'))
    print(f'Catalog app: http://127.0.0.1:{port}', flush=True)
    print(f'Editor: http://127.0.0.1:{port}/admin/', flush=True)
    if generated_token:
        print('Admin token is stored locally in .catalog-data/admin-token (never committed).', flush=True)
    else:
        print('Admin token supplied through the server environment.', flush=True)
    ThreadingHTTPServer(('127.0.0.1', port), LocalHandler).serve_forever()
