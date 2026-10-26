import urllib.request
import json

endpoints = [
    'http://127.0.0.1:8001/api/v1/health',
    'http://127.0.0.1:8001/api/v1/version',
    'http://127.0.0.1:8001/app/',
    'http://127.0.0.1:8001/PulseOps.apk',
    'http://127.0.0.1:8001/PulseOps.exe',
]

for url in endpoints:
    try:
        req = urllib.request.Request(url)
        with urllib.request.urlopen(req) as resp:
            content = resp.read(200)
            print(f"OK {resp.status} : {url} (Length: {resp.headers.get('Content-Length')})")
            if 'version' in url:
                print("   Version payload:", content.decode('utf-8', errors='ignore'))
    except Exception as e:
        print(f"ERR : {url} -> {e}")

class NoRedirectHandler(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None

opener = urllib.request.build_opener(NoRedirectHandler)
try:
    resp = opener.open('http://127.0.0.1:8001/')
    print(f"Root status: {resp.status}")
except urllib.error.HTTPError as e:
    print(f"Root HTTP Status: {e.code}, Location: {e.headers.get('Location')}")
