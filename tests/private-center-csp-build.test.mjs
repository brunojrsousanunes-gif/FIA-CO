import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const sourceRoot=process.cwd();
const tempRoot=fs.mkdtempSync(path.join(os.tmpdir(),'fia-csp-build-'));
const projectRoot=path.join(tempRoot,'project');
const outputRoot=path.join(tempRoot,'output');
fs.mkdirSync(projectRoot,{recursive:true});

try{
  for(const directory of ['frontend','config','scripts']){
    fs.cpSync(path.join(sourceRoot,directory),path.join(projectRoot,directory),{recursive:true});
  }

  const key='sb_publishable_test_key_for_build_contract';

  function buildFor(url){
    const env={...process.env,SUPABASE_URL:url,SUPABASE_PUBLISHABLE_KEY:key};
    const render=spawnSync(process.execPath,['scripts/render-supabase-public-config.mjs'],{
      cwd:projectRoot,env,encoding:'utf8'
    });
    assert.equal(render.status,0,render.stderr||render.stdout);

    const build=spawnSync(process.execPath,['scripts/build-pages-public.mjs',outputRoot],{
      cwd:projectRoot,env,encoding:'utf8'
    });
    assert.equal(build.status,0,build.stderr||build.stdout);

    const config=fs.readFileSync(path.join(projectRoot,'frontend/js/supabase-public-config.js'),'utf8');
    assert.ok(config.includes(url));

    for(const page of ['operation-center-private.html','guest-collaboration.html']){
      const html=fs.readFileSync(path.join(outputRoot,page),'utf8');
      const csp=html.match(/Content-Security-Policy["'][^>]*content=["']([^"']+)["']/i)?.[1]||'';
      assert.ok(csp.includes(`connect-src 'self' ${url}`),`${page} CSP must allow only its configured Supabase project`);
      const other=url.includes('etttredbkbcgqwciipls')
        ?'fsqekjbjmewzdozwvqgt.supabase.co'
        :'etttredbkbcgqwciipls.supabase.co';
      assert.ok(!csp.includes(other),`${page} CSP must not retain the other environment`);
    }
  }

  buildFor('https://etttredbkbcgqwciipls.supabase.co');
  buildFor('https://fsqekjbjmewzdozwvqgt.supabase.co');
}finally{
  fs.rmSync(tempRoot,{recursive:true,force:true});
}

console.log('Environment-specific Supabase CSP build: PASS');
