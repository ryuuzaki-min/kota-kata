// Menyimpan seluruh gim di perangkat supaya bisa dimainkan tanpa internet.
const V = 'kotakata-@VERSI@';
const B = ['./', 'index.html', 'index.js', 'index.wasm', 'index.pck', 'index.png', 'index.icon.png', 'index.apple-touch-icon.png',
	'index.audio.worklet.js', 'index.audio.position.worklet.js', 'manifest.json', 'ikon-192.png', 'ikon-512.png'];
async function ambil(c, u) {
	for (let i = 0; ; i++) try {
		const r = await fetch(u, { cache: 'no-cache' });
		if (!r.ok) throw new Error(r.status);
		return await c.put(u, r);
	} catch (e) { if (i > 4) throw e; await new Promise(s => setTimeout(s, 800 * (i + 1))); }
}
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(async c => { for (const u of B) await ambil(c, u); await self.skipWaiting(); })));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(k => Promise.all(k.filter(x => x.startsWith('kotakata-') && x !== V).map(x => caches.delete(x)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
	if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
	e.respondWith(caches.open(V).then(c => c.match(e.request, { ignoreSearch: true })).then(r => r || fetch(e.request)));
});
