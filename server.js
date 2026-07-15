const http = require('http');
const fs = require('fs');
const path = require('path');

const SUPABASE_URL = 'https://jmcqlznwqwlwytqqdyxi.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_6FgxCSiAsq4ci8gGOtf4vQ_j7eG8-y_';
const PORT = process.env.PORT || 3000;
const ROOT = __dirname;

const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.webmanifest': 'application/manifest+json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.txt': 'text/plain; charset=utf-8',
  '.sql': 'text/plain; charset=utf-8'
};

async function proxySupabase(req, res, url) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,PATCH,PUT,DELETE,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'authorization,apikey,content-type,prefer,x-client-info');
  if (req.method === 'OPTIONS') return res.writeHead(204).end();

  const supabasePath = url.searchParams.get('path') || '';
  const allowed = supabasePath.startsWith('/auth/v1/') ||
    supabasePath.startsWith('/rest/v1/') ||
    supabasePath.startsWith('/storage/v1/');

  if (!allowed) {
    res.writeHead(400, { 'content-type': 'application/json' });
    return res.end(JSON.stringify({ error: 'Caminho Supabase nao permitido' }));
  }

  let body = '';
  req.on('data', chunk => { body += chunk; });
  req.on('end', async () => {
    try {
      const headers = {
        apikey: SUPABASE_PUBLISHABLE_KEY,
        authorization: req.headers.authorization || `Bearer ${SUPABASE_PUBLISHABLE_KEY}`,
        accept: req.headers.accept || 'application/json',
        'x-client-info': 'gestao-pro-local-proxy'
      };
      if (req.headers['content-type']) headers['content-type'] = req.headers['content-type'];
      if (req.headers.prefer) headers.prefer = req.headers.prefer;

      const init = { method: req.method, headers };
      if (!['GET', 'HEAD'].includes(req.method)) init.body = body || '{}';

      const upstream = await fetch(`${SUPABASE_URL}${supabasePath}`, init);
      const text = await upstream.text();
      res.writeHead(upstream.status, {
        'content-type': upstream.headers.get('content-type') || 'application/json',
        'access-control-allow-origin': '*'
      });
      res.end(text);
    } catch (error) {
      res.writeHead(502, { 'content-type': 'application/json', 'access-control-allow-origin': '*' });
      res.end(JSON.stringify({ error: 'Proxy local nao conseguiu conectar ao Supabase', detail: error.message }));
    }
  });
}

const server = http.createServer((req, res) => {
  const url = new URL(req.url, `http://localhost:${PORT}`);
  if (url.pathname === '/api/supabase') return proxySupabase(req, res, url);

  let filePath = path.join(ROOT, decodeURIComponent(url.pathname === '/' ? '/index.html' : url.pathname));
  if (!filePath.startsWith(ROOT)) {
    res.writeHead(403);
    return res.end('Forbidden');
  }

  fs.readFile(filePath, (error, data) => {
    if (error) {
      res.writeHead(404);
      return res.end('Not found');
    }
    res.writeHead(200, { 'content-type': types[path.extname(filePath).toLowerCase()] || 'application/octet-stream' });
    res.end(data);
  });
});

server.listen(PORT, () => {
  console.log(`Gestao Pro rodando em http://localhost:${PORT}`);
});
