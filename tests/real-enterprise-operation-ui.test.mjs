import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const html=readFileSync(new URL('../frontend/operation-center-private.html',import.meta.url),'utf8');
const js=readFileSync(new URL('../frontend/js/operation-center-private.js',import.meta.url),'utf8');

assert.match(html,/data-real-operation-list/,'Debe existir un listado separado para operaciones empresariales reales.');
assert.match(html,/data-real-incident-form/,'Debe existir un formulario específico para incidencias reales.');
assert.match(html,/data-synthetic-scenario/,'Los controles de simulación deben estar aislados del flujo real.');

assert.match(js,/organizations\.is_synthetic=eq\.false&organizations\.status=eq\.active/,'La lista de empresas del usuario debe limitarse a sus membresías reales y activas.');
assert.match(js,/is_synthetic=eq\.false&order=updated_at\.desc/,'La consulta de operaciones reales debe quedar filtrada y protegida por RLS.');
assert.match(js,/state\.realOperations=operations\.filter\(item=>item\.is_synthetic===false&&item\.status!=='draft'\)/,'Solo se publican en el listado compartido los expedientes reales no borrador.');
assert.match(js,/state\.soloFirstOperations=operations\.filter\(item=>item\.is_synthetic===false&&item\.created_by===state\.user\?\.id/,'La gestión de enlaces externos debe quedar limitada al creador de la operación.');
assert.match(js,/button\.addEventListener\('click',\(\)=>loadDetail\(operation\)\)/,'Las operaciones compartidas deben abrir el detalle autenticado existente.');
assert.match(js,/\$\('\[data-synthetic-scenario\]',ui\.detail\)\.hidden=op\.is_synthetic!==true/,'Las simulaciones no deben aparecer en operaciones reales.');
assert.match(js,/\$\('\[data-real-incident-form\]',ui\.detail\)\.hidden=op\.is_synthetic===true\|\|\['completed','cancelled'\]\.includes\(op\.status\)\|\|!acceptedRealParticipant/,'Solo participantes empresariales que ya aceptaron pueden registrar incidencias y nunca en expedientes cerrados.');
assert.match(js,/metadata:\{synthetic:state\.selected\?\.is_synthetic===true\}/,'La confirmación debe reflejar el tipo real de expediente.');
assert.match(js,/async function submitRealIncident\(event\)[\s\S]*?getPendingRequestKey\('real_operation_incident'/,'El registro de incidencias reales debe reutilizar una clave idempotente.');
assert.match(js,/IDEMPOTENCY_KEY_REUSED[\s\S]*?clearPendingRequestKey\(pending\.storageKey\)/,'Una incidencia repetida debe verificarse antes de confirmar.');
assert.match(js,/async function resolveRealIncident\(incident\)[\s\S]*?state\.selected\.created_by!==state\.user\?\.id/,'La interfaz solo debe ofrecer resolución al creador de la operación.');
assert.match(js,/realIncidentActions\.append\(button\)/,'Las incidencias abiertas deben ofrecer resolución cuando corresponda.');
assert.match(js,/op\.is_synthetic===false&&acceptedRealParticipant&&op\.created_by===state\.user\?\.id/,'Solo el creador que haya aceptado su participación puede resolver incidencias reales.');

assert.match(html,/data-real-operation-create-form/,'Debe existir un formulario para crear borradores tripartitos reales.');
assert.match(html,/data-real-operation-create-message/,'El formulario debe explicar los requisitos de acceso empresarial.');
assert.match(html,/name="seller"/,'Debe seleccionar una empresa vendedora.');
assert.match(html,/name="carrier"/,'Debe seleccionar una empresa transportista.');
assert.match(html,/name="buyer"/,'Debe seleccionar una empresa compradora.');
assert.match(html,/La publicación compartida sigue bloqueada hasta que las tres empresas cumplan la autorización L3/,'La interfaz debe distinguir borrador de publicación compartida.');
assert.match(js,/organizations\.length<3/,'El formulario no debe habilitarse si el usuario no tiene tres membresías empresariales reales.');
assert.match(js,/create_real_operation_draft/,'La creación real debe tener clave idempotente propia.');
assert.match(js,/\/rest\/v1\/rpc\/create_operation_draft/,'La interfaz debe llamar al RPC real de borradores, no al RPC sintético.');
assert.match(js,/target_seller_organization:\\s*seller/,'La solicitud debe enviar el vendedor al RPC real.');
assert.match(js,/target_carrier_organization:\\s*carrier/,'La solicitud debe enviar el transportista al RPC real.');
assert.match(js,/target_buyer_organization:\\s*buyer/,'La solicitud debe enviar el comprador al RPC real.');
assert.match(js,/Todavía no está publicado ni se han enviado invitaciones/,'La confirmación no debe presentar el borrador como publicado.');
assert.match(js,/state\.soloFirstOrganizations\.some\(item=>item\.organization_id===id\)/,'No se deben poder enviar organizaciones fuera de las membresías cargadas.');

console.log('Real enterprise operation UI contract passed');
