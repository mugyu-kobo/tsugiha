"""Copy the built website (docs/) into the iPhone app (ios/Web/).

Run after tools/build_site.py, then build the app in Xcode:
    python3 tools/build_site.py && python3 tools/sync_ios.py
The app serves these files itself, so it works offline and needs no server.
"""
import os
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs")
DST = os.path.join(ROOT, "ios", "Web")

if not os.path.exists(os.path.join(SRC, "index.html")):
    raise SystemExit("docs/index.html not found: run python3 tools/build_site.py first")
if os.path.isdir(DST):
    shutil.rmtree(DST)
# the service worker and calendar files are for the website only
shutil.copytree(SRC, DST, ignore=shutil.ignore_patterns("sw.js", ".nojekyll", "reminder", "manifest.webmanifest", "en", "og_en.png"))
size = sum(os.path.getsize(os.path.join(d, f)) for d, _, fs in os.walk(DST) for f in fs)
print(f"copied docs/ to ios/Web/ ({size / 1e6:.1f} MB)")
