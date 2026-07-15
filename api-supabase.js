const SUPABASE_URL = 'https://jmcqlznwqwlwytqqdyxi.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_6FgxCSiAsq4ci8gGOtf4vQ_j7eG8-y_';

module.exports = async function handler(req, res) {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,PATCH,PUT,DELETE,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'authorization,apikey,content-type,prefer,x-client-info');

  if (req.method === 'OPTIONS') {
    res.status(204).end();
    return;
  }

  const path = String(req.query.path || '');
  const allowed = path.startsWith('/auth/v1/') ||
    path.startsWith('/rest/v1/') ||
    path.startsWith('/storage/v1/');

  if (!allowed) {
    res.status(400).json({ error: 'Caminho Supabase nao permitido' });
    return;
  }

  const headers = {
    apikey: SUPABASE_PUBLISHABLE_KEY,
    authorization: req.headers.authorization || `Bearer ${SUPABASE_PUBLISHABLE_KEY}`,
    accept: req.headers.accept || 'application/json',
    'x-client-info': 'gestao-pro-pwa-proxy'
  };

  if (req.headers['content-type']) headers['content-type'] = req.headers['content-type'];
  if (req.headers.prefer) headers.prefer = req.headers.prefer;

  const init = { method: req.method, headers };
  if (!['GET', 'HEAD'].includes(req.method)) {
    init.body = typeof req.body === 'string' ? req.body : JSON.stringify(req.body || {});
    if (!headers['content-type']) headers['content-type'] = 'application/json';
  }

  try {
    const upstream = await fetch(`${SUPABASE_URL}${path}`, init);
    const contentType = upstream.headers.get('content-type') || 'application/json';
    const body = await upstream.text();
    res.status(upstream.status);
    res.setHeader('content-type', contentType);
    res.send(body);
  } catch (error) {
    res.status(502).json({ error: 'Proxy nao conseguiu conectar ao Supabase', detail: error.message });
  }
};
