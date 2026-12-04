import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../frontend/js/operation-center.js', import.meta.url), 'utf8');
const client = readFileSync(new URL('../frontend/js/supabase-browser-client.js', import.meta.url), 'utf8');
assert.match(source, /async function logoutBackend\(\{notify=true,revokeRemote=true\}=\{\}\)/);
assert.match(source, /const remoteRequest=current&&revokeRemote\?supabase\.signOut\(\):null/);
assert.match(source, /backendSession=null;backendRefreshPromise=null/);
assert.match(source, /await remoteRequest/);
assert.match(source, /no se pudo confirmar la revocación remota/);
assert.match(source, /void logoutBackend\(\)/);
assert.doesNotMatch(source, /fetch\(/, 'the operation center must not bypass the shared client');
assert.match(client, /function signOut\(\)[\s\S]*?new AbortController\(\)[\s\S]*?setTimeout\(\(\)=>controller\.abort\(\),10000\)[\s\S]*?request\('\/auth\/v1\/logout'/);

console.log('Backend logout confirmation contract passed');
