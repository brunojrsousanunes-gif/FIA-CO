import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createSupabaseBrowserClient, validatePublicConfig } from '../frontend/js/supabase-browser-client.js';

const valid=validatePublicConfig('https://example.supabase.co','sb_publishable_12345678901234567890');
assert.equal(valid.url,'https://example.supabase.co');
assert.throws(()=>validatePublicConfig('http://example.supabase.co','sb_publishable_12345678901234567890'),/SUPABASE_URL_INVALID/);
assert.throws(()=>validatePublicConfig('https://example.invalid','sb_publishable_12345678901234567890'),/SUPABASE_URL_INVALID/);
assert.throws(()=>validatePublicConfig('https://example.supabase.co','sb_secret_12345678901234567890'),/SUPABASE_SECRET_KEY_FORBIDDEN_IN_BROWSER/);
assert.throws(()=>validatePublicConfig('https://example.supabase.co','service_role_12345678901234567890'),/SUPABASE_SECRET_KEY_FORBIDDEN_IN_BROWSER/);
const serviceRolePayload=Buffer.from(JSON.stringify({role:'service_role'})).toString('base64url');
const anonPayload=Buffer.from(JSON.stringify({role:'anon'})).toString('base64url');
assert.throws(()=>validatePublicConfig('https://example.supabase.co',`eyJhbGciOiJub25lIn0.${serviceRolePayload}.signature`),/SUPABASE_SECRET_KEY_FORBIDDEN_IN_BROWSER/);
assert.doesNotThrow(()=>validatePublicConfig('https://example.supabase.co',`eyJhbGciOiJub25lIn0.${anonPayload}.signature`));

const originalFetch=globalThis.fetch;
let capturedRequest;
globalThis.fetch=async(url,options)=>{
  capturedRequest={url,options};
  return{ok:true,status:200,json:async()=>({ok:true})};
};
try{
  const client=createSupabaseBrowserClient({
    url:'https://example.supabase.co',
    publishableKey:'sb_publishable_12345678901234567890',
    getAccessToken:()=> 'test-access-token'
  });
  assert.deepEqual(await client.request('/rest/v1/operations',{
    cache:'force-cache',credentials:'include'
  }),{ok:true});
  assert.equal(capturedRequest.options.cache,'no-store','authenticated API responses must not enter the browser HTTP cache');
  assert.equal(capturedRequest.options.credentials,'omit','Supabase requests must not attach ambient browser cookies');
  assert.equal(capturedRequest.options.headers.get('authorization'),'Bearer test-access-token');
  assert.equal(capturedRequest.options.headers.get('apikey'),'sb_publishable_12345678901234567890');

  await client.request('/rest/v1/operations',{
    headers:{Authorization:'Bearer attacker-token',authorization:'Bearer alternate-token',apikey:'attacker-key','X-Trace':'safe'}
  });
  assert.equal(capturedRequest.options.headers.get('authorization'),'Bearer test-access-token','caller headers must not override the authenticated session');
  assert.equal(capturedRequest.options.headers.get('apikey'),'sb_publishable_12345678901234567890','caller headers must not override the publishable key');
  assert.equal(capturedRequest.options.headers.get('x-trace'),'safe','non-credential custom headers must be preserved');

  const anonymousClient=createSupabaseBrowserClient({
    url:'https://example.supabase.co',
    publishableKey:'sb_publishable_12345678901234567890'
  });
  await anonymousClient.request('/auth/v1/signup',{
    headers:{Authorization:'Bearer sb_publishable_attacker_override'}
  });
  assert.equal(capturedRequest.options.headers.get('authorization'),null,
    'an unauthenticated request must not send the publishable API key or a caller-supplied value as a Bearer JWT');
  assert.equal(capturedRequest.options.headers.get('apikey'),'sb_publishable_12345678901234567890',
    'unauthenticated requests must still carry the publishable key in apikey');


  await client.refreshSession('test-refresh-token');
  assert.equal(capturedRequest.url,'https://example.supabase.co/auth/v1/token?grant_type=refresh_token');
  assert.equal(capturedRequest.options.method,'POST');
  assert.equal(capturedRequest.options.headers.get('authorization'),null,
    'refresh must use the refresh token body without attaching the expired access token');
  assert.equal(capturedRequest.options.headers.get('apikey'),'sb_publishable_12345678901234567890');
  assert.equal(capturedRequest.options.cache,'no-store');
  assert.equal(capturedRequest.options.credentials,'omit');

  await client.signOut();
  assert.equal(capturedRequest.url,'https://example.supabase.co/auth/v1/logout','signOut must call the Supabase Auth logout endpoint');
  assert.equal(capturedRequest.options.method,'POST','signOut must use POST');
  assert.equal(capturedRequest.options.headers.get('authorization'),'Bearer test-access-token','signOut must send the active session token');
  assert.equal(capturedRequest.options.cache,'no-store');
  assert.equal(capturedRequest.options.credentials,'omit');
  assert.ok(capturedRequest.options.signal instanceof AbortSignal,'signOut must have an abort signal to bound remote logout waiting');
}finally{
  globalThis.fetch=originalFetch;
}

const privateClient=fs.readFileSync('frontend/js/operation-center-private.js','utf8');
const html=fs.readFileSync('frontend/operation-center-private.html','utf8');
const build=fs.readFileSync('scripts/render-supabase-public-config.mjs','utf8');
const publicConfig=fs.readFileSync('frontend/js/supabase-public-config.js','utf8');

assert.match(privateClient,/createSupabaseBrowserClient/);
assert.match(privateClient,/supabase\.signInWithPassword/);
assert.match(privateClient,/supabase\.signUp/);
assert.match(privateClient,/supabase\.signOut/);
assert.match(privateClient,/async function logout\(\)[\s\S]*?remoteRequest=hasSession\?supabase\.signOut\(\):null;[\s\S]*?clearSession\(\);[\s\S]*?await remoteRequest[\s\S]*?catch\{setMessage\(/);
assert.match(privateClient,/ui\.logout\.addEventListener\('click',logout\)/);
assert.ok(!privateClient.includes('fetch('),'el centro privado debe delegar Auth y REST al adaptador común');
assert.ok(privateClient.includes('supabase-browser-client.js?v=shared-auth-v2'));
assert.doesNotMatch(privateClient,/function headers\(/);
assert.ok(html.includes('operation-center-private.js?v=pilot-security-v8'));
assert.match(build,/SUPABASE_PUBLISHABLE_KEY/);
assert.match(publicConfig,/SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_/);
assert.doesNotMatch(publicConfig,/sb_secret_|service_role/i,'la configuración pública no puede contener claves secretas');

const tempRoot=fs.mkdtempSync(path.join(os.tmpdir(),'fia-supabase-config-test-'));
try{
  const scriptDir=path.join(tempRoot,'scripts');
  const outputDir=path.join(tempRoot,'frontend','js');
  fs.mkdirSync(scriptDir,{recursive:true});
  fs.mkdirSync(outputDir,{recursive:true});
  const scriptPath=path.join(scriptDir,'render-supabase-public-config.mjs');
  fs.copyFileSync('scripts/render-supabase-public-config.mjs',scriptPath);
  const outputPath=path.join(outputDir,'supabase-public-config.js');
  const jwtHeader=Buffer.from(JSON.stringify({alg:'HS256',typ:'JWT'})).toString('base64url');
  const servicePayload=Buffer.from(JSON.stringify({role:'service_role'})).toString('base64url');
  const serviceJwt=`${jwtHeader}.${servicePayload}.signature`;
  const baseEnv={...process.env,SUPABASE_URL:'https://example.supabase.co'};
  const rejected=spawnSync(process.execPath,[scriptPath],{
    cwd:tempRoot,encoding:'utf8',
    env:{...baseEnv,SUPABASE_PUBLISHABLE_KEY:serviceJwt,SUPABASE_ANON_KEY:''}
  });
  assert.notEqual(rejected.status,0,'a service_role JWT must be rejected before writing public config');
  assert.match(rejected.stderr,/SUPABASE_LEGACY_KEY_MUST_BE_ANON/);
  assert.equal(fs.existsSync(outputPath),false,'a rejected privileged key must never be written');

  const anonPayload=Buffer.from(JSON.stringify({role:'anon'})).toString('base64url');
  const anonJwt=`${jwtHeader}.${anonPayload}.signature`;
  const accepted=spawnSync(process.execPath,[scriptPath],{
    cwd:tempRoot,encoding:'utf8',
    env:{...baseEnv,SUPABASE_PUBLISHABLE_KEY:'',SUPABASE_ANON_KEY:anonJwt}
  });
  assert.equal(accepted.status,0,accepted.stderr||accepted.stdout);
  assert.ok(fs.readFileSync(outputPath,'utf8').includes(JSON.stringify(anonJwt)),
    'a legacy anon JWT may be emitted when explicitly supplied');
}finally{
  fs.rmSync(tempRoot,{recursive:true,force:true});
}

assert.match(build,/secret\/service_role key must never be emitted/);


const publicClient=fs.readFileSync('frontend/js/operation-center.js','utf8');
const publicHtml=fs.readFileSync('frontend/operation-center.html','utf8');
const publicAllowlist=fs.readFileSync('config/pages-public-allowlist.txt','utf8');
assert.ok(publicClient.includes('createSupabaseBrowserClient'));
assert.ok(publicClient.includes('supabase.refreshSession'));
assert.ok(publicClient.includes('supabase.signInWithPassword'));
assert.ok(publicClient.includes('supabase.signOut'));
assert.ok(!publicClient.includes('fetch('),'el centro público debe usar el adaptador común, no otro cliente REST/Auth directo');
assert.ok(publicHtml.includes('<script type="module" src="js/operation-center.js?v=shared-auth-v2"></script>'));
assert.ok(publicAllowlist.includes('js/supabase-browser-client.js'));
assert.ok(publicAllowlist.includes('js/supabase-public-config.js'));
assert.ok(privateClient.includes('supabase-browser-client.js?v=shared-auth-v2'));

console.log('supabase browser configuration: ok');
