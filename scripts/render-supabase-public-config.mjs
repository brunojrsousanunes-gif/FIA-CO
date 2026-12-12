import fs from 'node:fs';
import path from 'node:path';
import process from 'node:process';
import { fileURLToPath } from 'node:url';

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const target=path.join(root,'frontend/js/supabase-public-config.js');
const url=process.env.SUPABASE_URL?.trim();
const key=(process.env.SUPABASE_PUBLISHABLE_KEY||process.env.SUPABASE_ANON_KEY)?.trim();

if(!url||!key)throw new Error('SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY are required');
let parsed;
try{parsed=new URL(url);}catch{throw new Error('SUPABASE_URL is not a valid URL');}
if(parsed.protocol!=='https:'||!parsed.hostname.endsWith('.supabase.co'))throw new Error('SUPABASE_URL must be an HTTPS supabase.co project URL');
if(/^sb_secret_/i.test(key)||/service_role/i.test(key))throw new Error('A secret/service_role key must never be emitted into frontend code');
if(!key.startsWith('sb_publishable_')&&key.split('.').length!==3)throw new Error('Use a Supabase publishable key (legacy anon only when unavoidable)');

const source=`// Generated at build time. This file contains public browser configuration only.\nexport const SUPABASE_URL = ${JSON.stringify(parsed.origin)};\nexport const SUPABASE_PUBLISHABLE_KEY = ${JSON.stringify(key)};\n`;
fs.writeFileSync(target,source,{encoding:'utf8',mode:0o600});

function updateConnectSource(filePath,label){
  const current=fs.readFileSync(filePath,'utf8');
  const pattern=/(connect-src\s+'self'\s+)https:\/\/[a-z0-9-]+\.supabase\.co(\s*;)/i;
  if(!pattern.test(current))throw new Error(label+' does not contain one explicit Supabase connect-src host');
  fs.writeFileSync(filePath,current.replace(pattern,'$1'+parsed.origin+'$2'),{encoding:'utf8',mode:0o644});
}

updateConnectSource(path.join(root,'frontend/_headers'),'Cloudflare _headers');
updateConnectSource(path.join(root,'frontend/operation-center.html'),'Public operations page CSP');
updateConnectSource(path.join(root,'frontend/operation-center-private.html'),'Private operations page CSP');
console.log('Supabase public browser configuration generated.');
