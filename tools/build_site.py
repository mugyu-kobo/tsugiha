"""Build the public website into docs/ from ekiate.html.

ekiate.html is written for Claude artifacts, which add <html>/<head>/<body> when publishing.
This script adds them for a normal website, plus link-preview tags, the app manifest,
icons, an offline cache, and the site URL used in shared results.

Run:  python3 tools/build_site.py
Then publish the docs/ folder (GitHub Pages: Settings > Pages > Deploy from branch, /docs).
Settings live in site.config.json.
"""
import json, os, re, shutil, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs")
cfg = json.load(open(os.path.join(ROOT, "site.config.json"), encoding="utf-8"))
url = cfg["url"].rstrip("/") + "/"
if "YOUR-GITHUB-NAME" in url:
    print("note: site.config.json still has the placeholder URL; shared links and previews will point there")

page = open(os.path.join(ROOT, "ekiate.html"), encoding="utf-8").read()
# the artifact page carries its own charset/title/viewport-fit tags at the top; the real <head> takes over those
page = re.sub(r'<meta charset="utf-8">\s*', "", page, count=1)
page = re.sub(r"<title>.*?</title>\s*", "", page, count=1)
page = re.sub(r'<meta name="claude:viewport-fit-sides"[^>]*>\s*', "", page, count=1)
page, n = re.subn(r'const GAME_URL = "[^"]*";', f'const GAME_URL = "{url}";', page, count=1)
assert n == 1, "GAME_URL not found in ekiate.html"

version = time.strftime("%Y%m%d%H%M%S")
esc = lambda s: s.replace("&", "&amp;").replace('"', "&quot;").replace("<", "&lt;")
head = f"""<!doctype html>
<html lang="ja">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>{esc(cfg.get("page_title", cfg["title"]))}</title>
<meta name="description" content="{esc(cfg["description"])}">
<meta name="theme-color" content="#1f7a5c">
<link rel="manifest" href="manifest.webmanifest">
<link rel="icon" href="assets/favicon-32.png" sizes="32x32">
<link rel="apple-touch-icon" href="assets/apple-touch-icon.png">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="{esc(cfg["title"])}">
<meta property="og:type" content="website">
<meta property="og:title" content="{esc(cfg.get("page_title", cfg["title"]))}">
<meta property="og:description" content="{esc(cfg["description"])}">
<meta property="og:url" content="{esc(url)}">
<meta property="og:image" content="{esc(url)}assets/og.png">
<meta name="twitter:card" content="summary_large_image">
<style>:root{{color-scheme:light;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}}body{{margin:0;font:14px system-ui,-apple-system,sans-serif}}img{{max-width:100%}}[hidden]{{display:none!important}}</style>
{cfg.get("analytics_html", "")}
<script>window.TSUGIHA_MONEY={json.dumps(cfg.get("money", {}), ensure_ascii=False)};</script>
</head>
<body>
"""
tail = f"""
<script>
if ("serviceWorker" in navigator) addEventListener("load", () => navigator.serviceWorker.register("sw.js?v={version}").catch(() => {{}}));
</script>
</body>
</html>
"""

if os.path.isdir(OUT):
    shutil.rmtree(OUT)
os.makedirs(OUT)
open(os.path.join(OUT, "index.html"), "w", encoding="utf-8").write(head + page + tail)
for f in ("stations.json", "terms.md"):
    shutil.copy(os.path.join(ROOT, f), OUT)
shutil.copytree(os.path.join(ROOT, "assets"), os.path.join(OUT, "assets"))
shutil.copytree(os.path.join(ROOT, "stamps"), os.path.join(OUT, "stamps"))  # stamp pictures (drawn with Google Gemini)
shutil.copytree(os.path.join(ROOT, "bgm"), os.path.join(OUT, "bgm"))  # background music (made with Suno); fetched only when turned on, not cached for offline
stamp_files = json.dumps(["stamps/" + f for f in sorted(os.listdir(os.path.join(ROOT, "stamps"))) if f.endswith(".png")])
open(os.path.join(OUT, ".nojekyll"), "w").close()

# daily reminder: calendar files with a repeating event and an alert, one per time of day.
# Opening one on an iPhone (Safari) offers to add the event to Calendar; no server needed.
REMIND_TIMES = ["0700", "0800", "1200", "1800", "2100"]
os.makedirs(os.path.join(OUT, "reminder"))
start = time.strftime("%Y%m%d")
for hm in REMIND_TIMES:
    ics = "\r\n".join([
        "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//tsugiha//reminder//JA", "CALSCALE:GREGORIAN", "METHOD:PUBLISH",
        "BEGIN:VTIMEZONE", "TZID:Asia/Tokyo", "BEGIN:STANDARD", "DTSTART:19700101T000000", "TZOFFSETFROM:+0900", "TZOFFSETTO:+0900", "TZNAME:JST", "END:STANDARD", "END:VTIMEZONE",
        "BEGIN:VEVENT", f"UID:tsugiha-daily-{hm}@{url.split('/')[2]}", f"DTSTAMP:{start}T000000Z",
        f"DTSTART;TZID=Asia/Tokyo:{start}T{hm}00", "DURATION:PT5M", "RRULE:FREQ=DAILY",
        f"SUMMARY:{cfg['title']} 今日の駅", f"DESCRIPTION:今日の問題が出ています。{url}", f"URL:{url}",
        "BEGIN:VALARM", "ACTION:DISPLAY", f"DESCRIPTION:{cfg['title']} 今日の駅", "TRIGGER:PT0M", "END:VALARM",
        "END:VEVENT", "END:VCALENDAR", ""])
    open(os.path.join(OUT, "reminder", hm + ".ics"), "w", encoding="utf-8", newline="").write(ics)
  # serve files as they are on GitHub Pages

manifest = {
    "name": cfg["title"], "short_name": cfg["title"], "description": cfg["description"],
    "start_url": "./", "scope": "./", "display": "standalone",
    "background_color": "#eef0ec", "theme_color": "#1f7a5c", "lang": "ja",
    "icons": [
        {"src": "assets/icon-192.png", "sizes": "192x192", "type": "image/png"},
        {"src": "assets/icon-512.png", "sizes": "512x512", "type": "image/png"},
        {"src": "assets/icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "maskable"},
    ],
}
json.dump(manifest, open(os.path.join(OUT, "manifest.webmanifest"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)

# offline cache: always try the network first so a new day's puzzle and fixes arrive, fall back to the cache offline
sw = f"""const CACHE = "ekiate-{version}";
const FILES = ["./", "index.html", "stations.json", "terms.md", "manifest.webmanifest", "assets/icon-192.png", "assets/icon-512.png", "assets/apple-touch-icon.png", "assets/hero.png", "assets/train-body.png", "assets/train-lines.png"].concat({stamp_files});
self.addEventListener("install", e => {{ e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting())); }});
self.addEventListener("activate", e => {{ e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); }});
self.addEventListener("fetch", e => {{
  // music streams straight from the network (media uses range requests, which the cache cannot store)
  if (e.request.method !== "GET" || new URL(e.request.url).origin !== location.origin || new URL(e.request.url).pathname.includes("/bgm/")) return;
  e.respondWith(fetch(e.request).then(r => {{ const copy = r.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return r; }}).catch(() => caches.match(e.request, {{ ignoreSearch: true }})));
}});
"""
open(os.path.join(OUT, "sw.js"), "w", encoding="utf-8").write(sw)
print("built", OUT, "for", url)
for f in sorted(os.listdir(OUT)):
    print(" ", f)
