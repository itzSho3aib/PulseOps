import urllib.request
import ssl
import re

ctx = ssl._create_unverified_context()
headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

queries = ['vodafone-egypt', 'vodafone-icon', 'vodafone-symbol', 'vodafone-logo']
for q in queries:
    url = f"https://seeklogo.com/search?q={q}"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, context=ctx) as resp:
            html = resp.read().decode('utf-8', errors='ignore')
            imgs = re.findall(r'https://images\.seeklogo\.com/logo-png/[^\"]+', html)
            print(f"{q}: {len(imgs)} images found")
            for img in imgs[:4]:
                print(f"  -> {img}")
    except Exception as e:
        print(f"{q}: error {e}")
