"""Automatic check before publishing: plays every screen in headless Chrome and reports errors.

    python3 tools/build_site.py && python3 tools/check.py

It runs three times: the website (Japanese), the website in English, and the page as the iPhone
app sees it (with the app's own bridge script from ios/Tsugiha/AppBridge.swift injected), so a
broken bridge script is caught too. Exit code 1 if anything fails.
"""
import functools, http.server, json, os, re, shutil, socket, subprocess, sys, tempfile, threading

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS = os.path.join(ROOT, "docs")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"


def app_shim():
    """The JavaScript the app injects before the page loads, as Swift writes it."""
    src = open(os.path.join(ROOT, "ios", "Tsugiha", "AppBridge.swift"), encoding="utf-8").read()
    m = re.search(r'static let pageShim = """\n(.*?)\n\s*"""', src, re.S)
    js = m.group(1).replace("\\(handlerName)", "tsugiha")
    js = re.sub(r'\\(.)', lambda e: {"n": "\n", "t": "\t", "\\": "\\", '"': '"'}.get(e.group(1), e.group(1)), js)
    return "window.webkit={messageHandlers:{tsugiha:{postMessage(){}}}};\n" + js


def serve(folder):
    port = socket.socket(); port.bind(("127.0.0.1", 0)); p = port.getsockname()[1]; port.close()
    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *a): pass
    handler = functools.partial(Quiet, directory=folder)
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", p), handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv, p


def run(url):
    profile = tempfile.mkdtemp()
    try:
        out = subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-first-run", f"--user-data-dir={profile}",
                              "--virtual-time-budget=40000", "--dump-dom", url], capture_output=True, text=True, timeout=180).stdout
    finally:
        shutil.rmtree(profile, ignore_errors=True)
    m = re.search(r'<pre id="selftest">(.*?)</pre>', out, re.S)
    if not m:
        return {"ok": False, "errs": ["the self-test did not finish (the page may have stopped with an error)"]}
    return json.loads(m.group(1).replace("&quot;", '"').replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&"))


def main():
    if not os.path.exists(CHROME):
        sys.exit("Google Chrome is needed for this check")
    work = tempfile.mkdtemp()
    site = os.path.join(work, "site")
    shutil.copytree(DOCS, site)
    page = open(os.path.join(site, "index.html"), encoding="utf-8").read()
    open(os.path.join(site, "app.html"), "w", encoding="utf-8").write(page.replace("<head>", "<head><script>" + app_shim() + "</script>", 1))
    srv, port = serve(site)
    ok = True
    for name, path, want_app in [("website", "index.html?selftest", False), ("website (English)", "index.html?selftest&lang=en", False), ("iPhone app page", "app.html?selftest", True)]:
        r = run(f"http://127.0.0.1:{port}/{path}")
        good = r.get("ok") and (r.get("app") == want_app)
        ok &= bool(good)
        print(("OK  " if good else "NG  ") + name, "" if good else json.dumps(r, ensure_ascii=False))
        if want_app and r.get("app") is False:
            print("    the app's bridge script did not run: check pageShim in ios/Tsugiha/AppBridge.swift")
    srv.shutdown(); shutil.rmtree(work, ignore_errors=True)
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
