import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../frontend/js/operation-center.js', import.meta.url), 'utf8');
assert.match(source, /async function logoutBackend\(\{notify=true,revokeRemote=true\}=\{\}\)/);
assert.match(source, /const response=await fetch\(\x60\$\{SB_URL\}\/auth\/v1\/logout\x60/);
assert.match(source, /signal:controller\.signal/);
assert.match(source, /if\(!response\.ok\)throw new Error\('REMOTE_LOGOUT_NOT_CONFIRMED'\)/);
assert.match(source, /no se pudo confirmar la revocación remota/);
assert.match(source, /void logoutBackend\(\)/);
assert.doesNotMatch(source, /if\(current\)fetch\(\x60\$\{SB_URL\}\/auth\/v1\/logout\x60/);

console.log('Backend logout confirmation contract passed');
