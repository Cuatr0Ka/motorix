/* Service worker de Motorix.
   - Guarda en caché los archivos de la propia app (HTML, JS, fuentes, íconos) para que abra rápido y se pueda instalar.
   - Con red, siempre pide la versión más nueva; solo usa lo guardado si no hay conexión.
   - NUNCA guarda las respuestas de la API (/api): contienen datos del taller y deben venir siempre del servidor. */
const VERSION = 'motorix-v1';

self.addEventListener('install', () => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      // Se borran las cachés de versiones anteriores.
      for (const key of await caches.keys()) {
        if (key !== VERSION) await caches.delete(key);
      }
      await self.clients.claim();
    })(),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin || url.pathname.startsWith('/api')) return;

  event.respondWith(
    (async () => {
      try {
        const response = await fetch(request);
        if (response.ok) {
          const cache = await caches.open(VERSION);
          cache.put(request, response.clone());
        }
        return response;
      } catch (error) {
        // Sin conexión: se usa lo guardado; al abrir la app se muestra la última versión conocida.
        const saved = await caches.match(request);
        if (saved) return saved;
        if (request.mode === 'navigate') {
          const home = await caches.match('/');
          if (home) return home;
        }
        return Response.error();
      }
    })(),
  );
});
