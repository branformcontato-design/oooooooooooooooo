const SUPABASE_URL = 'https://jmcqlznwqwlwytqqdyxi.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_6FgxCSiAsq4ci8gGOtf4vQ_j7eG8-y_';
const corsHeaders = {'Access-Control-Allow-Origin':'*','Access-Control-Allow-Methods':'GET,POST,PATCH,PUT,DELETE,OPTIONS','Access-Control-Allow-Headers':'authorization,apikey,content-type,prefer,x-client-info'};
async function proxySupabase(request){
  if(request.method==='OPTIONS')return new Response(null,{status:204,headers:corsHeaders});
  const url=new URL(request.url), path=url.searchParams.get('path')||'';
  const allowed=path.startsWith('/auth/v1/')||path.startsWith('/rest/v1/')||path.startsWith('/storage/v1/');
  if(!allowed)return Response.json({error:'Caminho Supabase nao permitido'},{status:400,headers:corsHeaders});
  const headers=new Headers();
  headers.set('apikey',SUPABASE_PUBLISHABLE_KEY);
  headers.set('Authorization',request.headers.get('Authorization')||`Bearer ${SUPABASE_PUBLISHABLE_KEY}`);
  headers.set('Accept',request.headers.get('Accept')||'application/json');
  headers.set('X-Client-Info','gestao-pro-cloudflare-worker-proxy');
  if(request.headers.get('Content-Type'))headers.set('Content-Type',request.headers.get('Content-Type'));
  if(request.headers.get('Prefer'))headers.set('Prefer',request.headers.get('Prefer'));
  const init={method:request.method,headers};
  if(!['GET','HEAD'].includes(request.method))init.body=await request.text();
  try{
    const upstream=await fetch(`${SUPABASE_URL}${path}`,init);
    const responseHeaders=new Headers(corsHeaders);
    responseHeaders.set('Content-Type',upstream.headers.get('Content-Type')||'application/json');
    return new Response(await upstream.text(),{status:upstream.status,headers:responseHeaders});
  }catch(error){return Response.json({error:'Cloudflare Worker nao conseguiu conectar ao Supabase',detail:error.message},{status:502,headers:corsHeaders});}
}
export default {async fetch(request,env){const url=new URL(request.url);if(url.pathname==='/api/supabase'||url.pathname==='/api/supabase.php')return proxySupabase(request);return env.ASSETS.fetch(request);}};





