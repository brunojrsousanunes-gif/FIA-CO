import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const root=process.cwd();
const allowlist=fs.readFileSync(path.join(root,'config/pages-public-allowlist.txt'),'utf8').split(/\r?\n/).map(v=>v.trim()).filter(v=>v&&!v.startsWith('#'));
for(const rel of ['gestiones.html','css/gestiones-app.css','js/gestiones-app.js','js/supabase-browser-client.js','js/supabase-public-config.js']){
  assert.ok(allowlist.includes(rel),`Missing public app asset in allowlist: ${rel}`);
}
const html=fs.readFileSync(path.join(root,'frontend/gestiones.html'),'utf8');
assert.match(html,/<form data-login-form>/);
assert.doesNotMatch(html,/<aside class="scenario"/);
assert.doesNotMatch(html,/Plantilla sintética|compra de maquinaria|tractor queda bloqueado/);
assert.match(html,/<form data-register-form>/);
assert.match(html,/<section class="create-operation-panel" data-create-operation hidden>/);
assert.match(html,/<ul data-operation-list><\/ul>/);
assert.match(html,/js\/gestiones-app\.js/);
assert.match(html,/connect-src https:\/\/fsqekjbjmewzdozwvqgt\.supabase\.co/);
assert.doesNotMatch(html,/connect-src[^;]*etttredbkbcgqwciipls\.supabase\.co/);
assert.ok(allowlist.includes('js/supabase-test-config.js'),'Missing isolated Supabase TEST config in public allowlist');
const app=fs.readFileSync(path.join(root,'frontend/js/gestiones-app.js'),'utf8');
assert.match(app,/from '\.\/supabase-test-config\.js'/);
assert.doesNotMatch(app,/from '\.\/supabase-public-config\.js'/);
assert.match(app,/create_synthetic_operation_draft/);
assert.match(app,/request_pilot_access/);
assert.match(app,/signInWithPassword/);
console.log('public gestiones app entry and create flow contract: ok');
