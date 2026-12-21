import assert from 'node:assert/strict';

class FakeElement {
  constructor(){this.value='';this.hidden=false;this.textContent='';this.className='';this.children=[];this.options=[];this.listeners={};this.dataset={};}
  addEventListener(type,callback){this.listeners[type]=callback;}
  append(...nodes){this.children.push(...nodes);}
  replaceChildren(...nodes){this.children=[...nodes];}
  querySelector(){return new FakeElement();}
}
const elements=new Map();
const element=selector=>{if(!elements.has(selector))elements.set(selector,new FakeElement());return elements.get(selector);};
globalThis.document={
  querySelector:element,
  querySelectorAll:()=>[],
  createElement:()=>new FakeElement()
};
globalThis.window={addEventListener(){}};
const storage=new Map();
globalThis.sessionStorage={
  setItem:(key,value)=>storage.set(key,String(value)),
  getItem:key=>storage.get(key)??null,
  removeItem:key=>storage.delete(key)
};
const requests=[];
globalThis.fetch=async(url,options={})=>{
  requests.push({url:String(url),options});
  if(String(url).includes('/auth/v1/signup')){
    return {ok:true,status:200,json:async()=>({access_token:'test-access-token',user:{id:'test-user',email:'pilot@example.test'}})};
  }
  if(String(url).includes('/rest/v1/rpc/request_pilot_access')){
    return {ok:false,status:403,json:async()=>({message:'PILOT_ORGANIZATION_SCOPE_DISABLED',code:'42501'})};
  }
  throw new Error('UNEXPECTED_TEST_REQUEST '+url);
};

element('[data-register-name]').value='Usuario de prueba';
element('[data-register-email]').value='pilot@example.test';
element('[data-register-password]').value='a-unique-test-password-123';
element('[data-register-company]').value='SYN-NARINO';

await import('../frontend/js/gestiones-app.js?registration-regression-test');
const submit=element('[data-register-form]').listeners.submit;
assert.equal(typeof submit,'function','registration form must register its submit handler');
await submit({preventDefault(){}});

assert.ok(requests.some(item=>item.url.includes('/auth/v1/signup')),'Auth signup request must be attempted');
assert.ok(requests.some(item=>item.url.includes('/rest/v1/rpc/request_pilot_access')),'pilot access request must be attempted');
assert.match(element('[data-private-message]').textContent,/cuenta creada/i,
  'a failed access-request RPC must not be reported as a failed account creation');
assert.doesNotMatch(element('[data-private-message]').textContent,/no se pudo crear la cuenta/i);
assert.equal(element('[data-auth]').hidden,true,'the authenticated session must render the private workspace');
assert.equal(element('[data-private-app]').hidden,false,'the authenticated session must render the private workspace');
assert.ok(storage.has('fia_pending_pilot_access'),'the pending access request must remain available for retry');
assert.equal(element('[data-register-password]').value,'','the password field must be cleared after Auth creates the account');

console.log('pilot registration preserves Auth success when access request fails: ok');
