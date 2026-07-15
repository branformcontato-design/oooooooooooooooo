const CACHE_NAME = 'studio-flow-pwa-v13';

const STATIC_ASSETS = [
  './manifest.webmanifest?v=13',
  './icons/icon-180.png',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/icon-512-maskable.png',
  'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/dist/umd/supabase.js'
];

const API_PATTERNS = [
  'supabase.co',
  '/rest/v1/',
  '/auth/v1/',
  '/storage/v1/',
  '/api/'
];

function isApiRequest(url) {
  return API_PATTERNS.some((pattern) => url.includes(pattern));
}

function isHtmlResponse(response) {
  const type = response.headers.get('content-type') || '';
  return type.includes('text/html');
}

function offlineResponse() {
  return new Response(
    '<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Sem conexao</title><style>body{margin:0;min-height:100vh;display:grid;place-items:center;font-family:Arial,sans-serif;background:#eef3f8;color:#101827}.box{max-width:420px;padding:24px;text-align:center}h1{margin:0 0 10px;font-size:26px}p{line-height:1.5;color:#475467}</style></head><body><main class="box"><h1>Sem conexao</h1><p>Conecte-se a internet para abrir o Gestao Pro. O app nao usa uma versao antiga salva para evitar dados desatualizados.</p></main></body></html>',
    {
      status: 503,
      statusText: 'Offline',
      headers: { 'Content-Type': 'text/html; charset=utf-8' }
    }
  );
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => cache.addAll(STATIC_ASSETS))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((key) => key !== CACHE_NAME).map((key) => caches.delete(key))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  const url = request.url;

  if (request.method !== 'GET') return;
  if (isApiRequest(url)) return;

  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request, { cache: 'no-store' }).catch(() => offlineResponse())
    );
    return;
  }

  if (request.destination === 'document') {
    event.respondWith(fetch(request, { cache: 'no-store' }));
    return;
  }

  event.respondWith(
    caches.match(request).then((cached) => {
      const networkFetch = fetch(request).then((response) => {
        if (!response || response.redirected) return response;
        if (response.type !== 'opaque' && (!response.ok || isHtmlResponse(response))) return response;

        const copy = response.clone();
        caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
        return response;
      }).catch(() => cached);

      return cached || networkFetch;
    })
  );
});
