const CACHE = "ekiate-20261205122824";
const FILES = ["./", "index.html", "stations.json", "terms.md", "manifest.webmanifest", "assets/icon-192.png", "assets/icon-512.png", "assets/apple-touch-icon.png", "assets/hero.png", "assets/train-body.png", "assets/train-lines.png"].concat(["stamps/bridge.png", "stamps/castle.png", "stamps/city.png", "stamps/flower.png", "stamps/house.png", "stamps/hub.png", "stamps/mountain.png", "stamps/plane.png", "stamps/platform.png", "stamps/school.png", "stamps/sl.png", "stamps/torii.png", "stamps/train.png", "stamps/trainside.png", "stamps/tree.png", "stamps/water.png"]);
self.addEventListener("install", e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(FILES)).then(() => self.skipWaiting())); });
self.addEventListener("activate", e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener("fetch", e => {
  // music streams straight from the network (media uses range requests, which the cache cannot store)
  if (e.request.method !== "GET" || new URL(e.request.url).origin !== location.origin || new URL(e.request.url).pathname.includes("/bgm/")) return;
  e.respondWith(fetch(e.request).then(r => { const copy = r.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return r; }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
