// Çevrimdışı açılış için basit önbellek. Sayfayı güncellediğinde VERSION'ı artır.
const VERSION = "zb-v4";
const SHELL = [
  "./", "index.html", "config.js", "manifest.webmanifest",
  "icons/icon.svg", "icons/icon-192.png", "icons/icon-512.png", "icons/apple-touch-icon.png"
];

// cache: "reload" → tarayıcının HTTP önbelleğini atla, dosyaları sunucudan taze al.
self.addEventListener("install", e => {
  e.waitUntil(caches.open(VERSION)
    .then(c => c.addAll(SHELL.map(u => new Request(u, { cache: "reload" }))))
    .then(() => self.skipWaiting()));
});

self.addEventListener("activate", e => {
  e.waitUntil(caches.keys()
    .then(keys => Promise.all(keys.filter(k => k !== VERSION).map(k => caches.delete(k))))
    .then(() => self.clients.claim()));
});

// Aynı sitedeki dosyalar: önce ağ (sunucuya "değişti mi?" diye sorar), çevrimdışıysa önbellek.
// Böylece güncellemeler ilk açılışta gelir. Supabase istekleri hiç önbelleğe alınmaz.
self.addEventListener("fetch", e => {
  const url = new URL(e.request.url);
  if (e.request.method !== "GET" || url.origin !== location.origin) return;
  e.respondWith((async () => {
    const cache = await caches.open(VERSION);
    try {
      let res = await fetch(e.request, { cache: "no-cache" });
      // Hata geldiyse (ör. GitHub yeniden yayınlarken kısa süren 404) tarayıcının
      // HTTP önbelleğini tamamen atlayarak bir kez daha dene.
      if (!res.ok) res = await fetch(e.request, { cache: "reload" });
      if (res.ok) { cache.put(e.request, res.clone()); return res; }
      // Hâlâ hata: elimizde sağlam bir kopya varsa onu göster.
      return (await cache.match(e.request, { ignoreSearch: true })) || res;
    } catch {
      return (await cache.match(e.request, { ignoreSearch: true })) || Response.error();
    }
  })());
});
