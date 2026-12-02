// Minimal pass-through Service Worker for fullscreen PWA (WebAPK) installability
// without caching large WASM/PCK game binaries that change between deployments.
self.addEventListener('install', () => {
	self.skipWaiting();
});

self.addEventListener('activate', (event) => {
	event.waitUntil(self.clients.claim());
});

self.addEventListener('fetch', () => {});
