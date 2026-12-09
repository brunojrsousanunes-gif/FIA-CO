# FIA&CO — estado actual del proyecto

**Fecha de corte:** 28-11-2026  
**Repositorio:** `brunojrsousanunes-gif/FIA-CO`  
**Rama principal observada:** `main`  
**Commit base observado:** `cff58ae24fdd5faa1449fac29bdc0f6e32a646b8`  
**Rama de trabajo aislada:** `work/fia-co-foundation-2026-11-28`  
**Estado de este documento:** primera línea base operativa; debe actualizarse con cada cambio relevante y nunca sustituye la comprobación en vivo.

> **Regla de entrada obligatoria:** antes de responder, recomendar o actuar sobre FIA&CO, consultar el estado actual de GitHub (rama, SHA, PR, archivos y CI) y, si la tarea afecta a Supabase, consultar el proyecto y su estado. Los datos de este documento son un punto de partida fechado, no una verdad permanente.

## 1. Resumen ejecutivo

FIA&CO no debe reiniciarse. Existe una base de código amplia, pruebas y documentación aprovechables. El problema actual es de consolidación: distintas líneas de trabajo, contratos y documentación no están todavía unificados ni validados conjuntamente.

La prioridad es estabilizar las bases antes de añadir nuevas funcionalidades o habilitar uso con datos reales.

**Objetivo funcional:** plataforma B2B para coordinar operaciones entre vendedor, transportista y comprador, con responsabilidades, confirmaciones, evidencias, incidencias, costes y trazabilidad. Flujo de referencia: acuerdo → preparación → seguimiento → entrega → incidencia/revisión si procede → cierre.

**Frontera financiera:** FIA&CO coordina; no recibe, custodia ni mueve fondos. No describirla como prestamista, custodio, entidad financiera o garante. Cualquier pago real depende de proveedor autorizado, contrato, controles y revisión legal.

## 2. Estado comprobado del repositorio

### 2.1 Rama principal y espacio aislado

- `main` se observó en `cff58ae24fdd5faa1449fac29bdc0f6e32a646b8`.
- Se creó `work/fia-co-foundation-2026-11-28` desde ese SHA.
- La comparación posterior confirmó que la rama aislada partía idéntica a `main`, sin commits ni cambios adicionales en el momento de crearla.
- La rama aislada está autorizada para documentación, cambios de código y pruebas, con la condición de no fusionar, desplegar deliberadamente a producción ni modificar Supabase remoto.
- El usuario autorizó commits en esta rama aunque puedan producir vistas previas automáticas. La autorización no incluye merge a `main`, cambios en producción ni operaciones remotas en Supabase.
- La lectura del endpoint de protección de ramas devolvió 403 (`Resource not accessible by integration`). Por tanto, **la configuración de protección de `main` no queda verificada por esta comprobación**. No asumir que está protegida ni desprotegida; comprobar desde un medio autorizado antes de cambiarla.

### 2.2 Solicitudes de cambio relevantes

| PR | Estado observado | Contenido / criterio actual |
|---|---|---|
| #192 | Abierta | Conecta el Centro de Operaciones a un backend autenticado de tres partes. Añade operaciones, participantes, presupuestos, confirmaciones, incidencias, inventario, auditoría/idempotencia y migraciones. No crea cuentas, invitaciones ni datos persistentes de prueba según su descripción. |
| #194 | Abierta, en borrador | Incorpora política de alta progresiva D1-D3, pruebas, fixtures sintéticos y documentación de arquitectura, auditoría y plan de migraciones. El módulo de alta es todavía una política pura: no está conectado por sí solo a formularios, Auth, invitaciones ni persistencia. |
| #187 | Abierta, no fusionable automáticamente | Solo modifica `frontend/css/home-production.css` (+100/-0), pero su rama está 1 ahead/2 behind y GitHub informa mergeable=false/dirty. main ya contiene el commit visual posterior 3c20afc y estilos equivalentes con otra variante. Se excluye de W-019 para no sobrescribir la portada vigente; queda para revisión visual/rebase separado. |

No fusionar ninguna de estas PR por el mero hecho de estar abierta o tener CI verde.

### 2.3 Comparación inicial de #192 y #194

- #192: 39 archivos modificados en la comparación consultada.
- #194: 19 archivos modificados.
- Un único archivo compartido: `scripts/run-mvp-tests.sh`.
- Ambas ramas parten del mismo commit base de `main`.
- Los dos cambios del archivo de pruebas no son intercambiables:
  - #192 incorpora pruebas de aislamiento de operación privada, caché del service worker e idempotencia frontend.
  - #194 incorpora pruebas de alta progresiva, contrato de fixtures y limpieza sintética de Supabase.
- La integración debe conservar las adiciones pertinentes de ambas ramas y resolver el orden de ejecución; no escoger simplemente la versión de una PR.

### 2.4 CI histórico consultado

- #192: ejecución GitHub Actions `44336484863`, commit `0962ba6102ce341ef323d3c7a886d8ef82cbe000`, resultado `success`, 18-11-2026.
- #194: ejecución GitHub Actions `44338301228`, commit `a68f2778f9844d1c20ccb008c993d8e07ab66318`, resultado `success`, 18-11-2026.
- Las ejecuciones cubrieron PostgreSQL 16 y 17.6 según la configuración del workflow y las evidencias de las PR.
- Son pruebas individuales de aquellos commits. **No demuestran que #192 y #194 funcionen juntas ni que el HEAD actual de la rama combinada esté validado.**
- El workflow `.github/workflows/mvp-tests.yml` ejecuta sintaxis JS, contrato público Pages, batería de pruebas y cadena de migraciones sobre PostgreSQL efímero. El workflow de Pages se activa por push a `main` o ejecución manual; no por un push ordinario a la rama aislada.

## 3. Supabase: estado y límites

- Proyecto: `FIA-CO`, ref `etttredbkbcgqwciipls`, región `eu-west-1`.
- Consulta realizada el 28-11-2026: estado `INACTIVE`.
- La consulta del historial remoto de migraciones no pudo completarse (tiempo de espera); no hay confirmación actual del historial remoto.
- No se reactivó, modificó ni migró el proyecto.
- No ejecutar `db push`, `migration repair`, SQL remoto, reactivación, cambios Auth/Storage/RLS ni limpieza remota hasta reconciliar el historial y tener una recuperación comprobada, además de autorización específica.

### 3.1 Documentación de PR #194 que debe aprovecharse

Se inspeccionaron en la rama `feature/progressive-participant-onboarding`:

- `docs/SUPABASE-MIGRATION-PLAN-2026-11-18.md`
- `docs/testing/SUPABASE-SYNTHETIC-DATA-CLEANUP-STATUS-2026-11-18.md`
- También se inspeccionó `docs/SECURITY-AUDIT-SUPABASE-2026-11-18.md`. Es una revisión estática y de solo lectura con dictamen `UNRESOLVED` para datos reales; no es pentest ni certificación. Sus datos remotos son históricos del 18-11 y deben contrastarse de nuevo cuando Supabase vuelva a estar disponible.

El plan propone diez actuaciones de endurecimiento relativas a pertenencias/permisos, autorizaciones L3, RPC e idempotencia, revocaciones/reservas, selección y borrado de ofertas logísticas, visibilidad de columnas, autorización de transportistas, inventario y recálculo financiero.

La documentación de limpieza indica que el 18-11-2026 se eliminaron 6 organizaciones sintéticas y 3 operaciones sintéticas; registró 0 organizaciones y 0 operaciones sintéticas restantes y 1 cuenta Auth conservada. El registro W-016 de PR #194 amplía la evidencia de retirada autorizada de la cuenta secundaria Pepitogrillo; no asumir que el estado remoto permanece igual. Es un resultado histórico documentado, no una prueba del estado actual remoto ni de backup/restauración.

## 4. Hallazgos técnicos que gobiernan el orden de trabajo

### 4.1 Contratos de identidad y permisos

Hay vocabularios de roles diferentes en distintas partes del sistema (por ejemplo, `OWNER/ADMIN/OPERATOR/VIEWER` frente a `ceo/admin/manager/member`). Hay que distinguir identidad, pertenencia, cargo, representación y permiso. La autorización final debe depender del servidor y de pertenencia activa; no del estado histórico de creador ni de datos declarados por el navegador.

### 4.2 Estados de operaciones

Se han observado contratos distintos:
- JavaScript: `DRAFT`, `AWAITING_ACCEPTANCE`, `CONDITIONED`, `IN_PROGRESS`, `DELIVERED`, `ACCEPTED`, `READY_FOR_RELEASE`, `RELEASE_REQUESTED`, `DISPUTED`, `CLOSED`, `CANCELLED`.
- SQL: `draft`, `invited`, `accepted`, `in_transit`, `delivered`, `completed`, `disputed`, `cancelled`.

No asumir equivalencias por parecido de nombre. Definir un contrato único, transiciones permitidas, actor autorizado y pruebas de transiciones rechazadas.

### 4.3 Auditoría e integridad

La acción de negocio y su evento de auditoría deben quedar atómicamente vinculados o mediante un outbox transaccional. Un hash-chain local/en memoria no sustituye un registro persistente en base de datos. Probar qué ocurre si falla la escritura del evento.

### 4.4 Migraciones

Se inspeccionaron los diez scripts de endurecimiento en #192. Ocho incluyen bloques explícitos `BEGIN/COMMIT`; dos no los contienen: `20261115010000_make_l3_authorization_retry_idempotent.sql` y `20261115070000_minimize_company_verification_column_visibility.sql`. Esto no demuestra por sí solo que sean incorrectas: hay que verificar el modo de ejecución del runner, la atomicidad efectiva y si conviene añadir transacciones explícitas. La 150700 también requiere revisar grants/RLS y pruebas de lectura por rol.

No aplicar migraciones remotas. Antes: comprobar orden, dependencias, atomicidad, compatibilidad con baseline, repetibilidad y rollback/recuperación.

### 4.5 Otros controles pendientes

- Revocación de pertenencia y corte de acceso a datos históricos.
- Idempotencia y concurrencia en operaciones, reservas, ofertas e inventario.
- Verificación documental exclusivamente en servidor.
- Storage privado, políticas, enlaces temporales, revocación y retención.
- Outbox y deduplicación de avisos.
- Separar recuperación comercial (`core/recover/`) de recuperación técnica/backup (`core/recovery/`).
- Validar contexto de IA antes de retrieval; resistencia a prompt injection y autorización humana.
- No conceder a la IA acceso ilimitado a Supabase, dispositivos, secretos o permisos.
- No declarar backup o restauración real hasta ejecutar una prueba de recuperación.

## 5. Método operativo obligatorio

Para cada tarea:
1. Comprobar el estado vivo del repo, rama, SHA, PR, archivos y CI.
2. Leer decisiones, mapa, catálogo y reglas pertinentes.
3. Identificar intención, alcance, dependencias, duplicidades, riesgos, costes y límites.
4. Redactar especificación SDD: problema, objetivo, requisitos, reglas de negocio, módulos afectados, contratos, permisos, riesgos, criterios de aceptación, pruebas y reversión.
5. Seleccionar skills/agentes adecuados y verificar origen, versión, licencia, permisos, seguridad y utilidad. No afirmar que se usó una skill no leída.
6. Implementar en rama aislada.
7. Ejecutar pruebas relevantes y auditoría independiente.
8. Registrar commit, pruebas, resultados y riesgos residuales.
9. Actualizar estado, registro y traspaso.
10. Solicitar autorización expresa antes de merge, despliegue de producción, cambios remotos, acciones destructivas o gasto.

### Niveles de autonomía

- L0: analizar, investigar y consultar.
- L1: preparar documentación, propuestas y pruebas.
- L2: modificar código en entorno/ramas aisladas autorizadas.
- L3: integrar en ramas y verificar CI, según autorización.
- L4: merge a principal, despliegue, producción y acciones sensibles: autorización expresa.

## 6. Plan de consolidación priorizado

| Orden | Bloque | Criterio de salida |
|---:|---|---|
| 1 | Inventario y diferencias de #192/#194/#187 | COMPLETADO: #192/#194 integradas; #187 revisada y excluida por CSS obsoleto/dirty. |
| 2 | Contratos comunes | Matriz canónica de identidad, pertenencia, roles, permisos, Trust y requisitos D1-D3. |
| 3 | Contrato de operaciones | Estados y transiciones únicos, con reglas por actor y pruebas positivas/negativas. |
| 4 | Base de datos | Diez migraciones revisadas, dependencias e historial reconciliados; transacciones, RLS/grants y recuperación comprobados en entorno efímero. |
| 5 | Integración aislada | #192 + #194 integradas sin pérdida de pruebas ni funciones, con CI completo en PostgreSQL 16 y 17.6. |
| 6 | Seguridad independiente | Revisión de permisos, multiempresa, revocación, idempotencia, concurrencia, auditoría, storage y avisos. |
| 7 | Validación integral | Recorrido de tres organizaciones con identidades independientes, datos sintéticos, incidencias y revocaciones. |
| 8 | Preparación de piloto | Solo tras gates técnicos, legales, privacidad, recuperación y operación humana. |

## 7. Lo que no se debe hacer ahora

- No fusionar #192, #194 o #187.
- No cambiar `main` ni su configuración de protección sin revisión/autorización.
- No desplegar producción.
- No reactivar ni modificar Supabase remoto.
- No ejecutar migraciones remotas ni borrar datos.
- No introducir cuentas o documentos reales para probar.
- No añadir funcionalidades nuevas que dependan de contratos aún no unificados.
- No borrar documentación, ramas, PR, contratos comerciales ni funciones por estar aplazadas.
- No confundir CI efímero, demo, simulación y funcionamiento productivo.

## 8. Próxima acción concreta

Siguiente acción: revisión de seguridad independiente del diff integrado y validación de los controles residuales. Después, solo cuando exista un entorno aislado autorizado, probar revocación Auth runtime y reconciliar el historial remoto de migraciones. Mantener sin cambios main, producción y Supabase remoto.

## 9. Especificación de consolidación

La especificación de alcance, contratos, dependencias, criterios de aceptación y riesgos está en [SDD-FOUNDATION-CONSOLIDATION.md](SDD-FOUNDATION-CONSOLIDATION.md), revisada con evidencia de código y CI. La integración está hecha en la rama W-019; no equivale a producción.

## 10. Historial de este documento

- **28-11-2026:** creado en rama aislada `work/fia-co-foundation-2026-11-28` desde `main` SHA `cff58ae24fdd5faa1449fac29bdc0f6e32a646b8`. Primer inventario y comparación de PR #192/#194; consulta Supabase confirmó `INACTIVE`. No se modificaron `main`, producción ni Supabase.

## 11. Revalidación en vivo — 28-11-2026

- Commit de integración de código validado por CI #793: 434320f1ec57e5f9adb98f05bc8e4b53d97db030. Checkpoint documental posterior validado por CI #794: 7201f623f76bb04c4dcf2a674804477cff4579d4. La rama está 22 commits por delante y 0 por detrás de main; 64 archivos en el diff.
- PR #192 abierta, no borrador, HEAD 0962ba6102ce341ef323d3c7a886d8ef82cbe000; CI 44336484863 éxito en ese SHA.
- PR #194 abierta en borrador, HEAD a68f2778f9844d1c20ccb008c993d8e07ab66318; CI 44338301228 éxito en ese SHA.
- PR #195 abierta en borrador, sin merge. CI #793 y #794 pasaron en PostgreSQL 16 y 17.6; #793 valida el código integrado y #794 el checkpoint documental posterior.
- Se confirmó que el workflow aplica migraciones con psql -f sin transacción automática por archivo. La migración 150700 se corrigió con BEGIN/COMMIT y la cadena completa pasó en PostgreSQL 16 y 17.6.
- El script compartido conserva las seis pruebas distintas de #192 y #194 y añade tres contratos: logout, requisitos documentales y atomicidad de 150700.
- Supabase FIA-CO continúa INACTIVE; no se ha consultado su historial remoto ni se ha modificado.

La tarea W-019 sigue EN CURSO. No se ha fusionado ninguna PR, modificado main, desplegado producción ni escrito en Supabase remoto.

## 12. Cierre de verificación W-019 — 28-11-2026

- PR #192 abierta sin fusionar; PR #194 abierta en borrador sin fusionar; PR #195 abierta en borrador, sin fusionar y con mergeable=true.
- CI #793, #794 y #795 pasaron en PostgreSQL 16 y 17.6. La ejecución anterior #792 falló por una aserción heredada obsoleta; se corrigió y las tres ejecuciones posteriores pasaron.
- Se integraron los cambios funcionales de #192 y los 15 archivos no documentales de #194; se conservaron los documentos de continuidad actuales.
- Se corrigieron logout remoto y atomicidad de 150700. Se añadieron y ejecutaron pruebas para cierre de sesión, requisitos documentales y transacción de migración.
- Supabase FIA-CO permanece INACTIVE. No se reactivó, no se consultó su historial por estar inactivo, no se aplicó SQL ni se escribieron datos remotos.
- W-019 sigue EN CURSO hasta revisión de seguridad independiente. No se fusiona, despliega ni modifica producción.

### Resultado de PR #187

- Se inspeccionó el único archivo cambiado y el historial de home-production.css. main ya contiene una implementación posterior del bloque visual del expediente; la rama #187 está dirty y atrasada. No se integró para proteger la portada actual.


## 13. Continuación verificada — CI #797 y revisión de superficies (28-11-2026)

- Rama W-019: `work/fia-co-foundation-2026-11-28`; último commit comprobado en este corte: `eb8fefe03013b6dce887463f7566edcc44988cd4`.
- CI #797, run `46088362929`: **success** en PostgreSQL 16 y 17.6; sintaxis JS, Pages contract, batería MVP y cadena completa de migraciones/pruebas SQL completadas.
- La página pública `operation-center.html` combina una simulación local y un panel autenticado que consulta operaciones reales y permite crear borradores persistentes. La cabecera general la etiqueta como demo sintética; el panel aclara que sus operaciones son reales. No se ha detectado un bypass de Auth/RLS en la inspección; se registra riesgo MEDIO de confusión de modos, a corregir antes de piloto.
- El centro privado de pruebas permanece fuera del artefacto Pages público, según allowlist y test de frontera.
- Se identifican dos adaptadores frontend Auth/REST: el centro público implementa peticiones directamente y el centro privado usa `supabase-browser-client.js`. Evaluar capa compartida, sin mezclar datos ni permisos.
- La revisión estática adicional y sus límites se documentan en `docs/SECURITY-AUDIT-SUPABASE-2026-11-18.md`.
- Supabase FIA-CO continúa INACTIVE. Auth runtime, historial remoto y controles efectivos del proyecto no son verificables.

**Estado:** W-019 EN CURSO; CI e integración aislada verificadas; auditoría externa y validación runtime pendientes. Dictamen UNRESOLVED para datos reales. Sin merge, despliegue, cambios en main ni escrituras remotas.


## 14. Corrección de claridad del Centro de Operaciones — 28-11-2026

- En `frontend/operation-center.html` se corrigió la etiqueta general que podía hacer parecer sintético el panel autenticado real. Ahora se distinguen demo local y backend real, y se advierte en el panel y junto al botón que la creación de borrador persiste en Supabase.
- El contrato Pages comprueba esos textos para evitar regresiones.
- CI #803, run `46089244801`, validó el commit `55933452c3ea210aabc1aece3c8b78d1d710fdde` con success en PostgreSQL 16 y 17.6.
- La corrección no desactiva técnicamente escrituras reales ni sustituye los gates de piloto. Supabase sigue INACTIVE; no se ha modificado.
- W-019 sigue EN CURSO y el dictamen continúa UNRESOLVED para datos reales.


## 15. Trazabilidad de pruebas — 28-11-2026

- CI #802 falló en sintaxis JS por un escape incorrecto en una regex añadida al test Pages. Se localizó el error en ambos jobs y se corrigió sustituyendo la regex por `String.includes`.
- CI #803 pasó con el código corregido y CI #804 pasó con el checkpoint documental posterior, ambos en PostgreSQL 16 y 17.6.
- El fallo #802 permanece registrado; no se considera prueba superada.


## 16. Cliente Supabase unificado — 28-11-2026

- Los dos centros utilizan ahora `supabase-browser-client.js`; se retiraron las llamadas directas a Auth/REST de ambos módulos.
- La renovación de sesión se realiza sin enviar el bearer anterior y el logout común tiene timeout de diez segundos. Los contratos se prueban.
- El módulo de cliente y la configuración con clave publishable están en la allowlist Pages; los tests comprueban que no se publique una clave secreta.
- CI #816, run `46090336032`, commit `c9a9c42b822c66474ec28ecde05b155431795738`: success en PostgreSQL 16 y 17.6; batería y cadena de migraciones completas.
- Los runs intermedios #807–#815 fallaron por contratos de test heredados o regex/versiones desactualizadas; se investigaron los logs y se corrigieron. #816 pasó tras los cambios.
- Supabase FIA-CO continúa INACTIVE. No hay prueba real de Auth/GoTrue ni reconciliación del historial remoto. W-019 sigue EN CURSO y el dictamen permanece UNRESOLVED para datos reales.


## 17. Generador de configuración pública — 28-11-2026

- Se cerró el defecto del generador que aceptaba JWT legacy por formato sin comprobar el rol. Ahora solo admite JWT `anon` y rechaza `service_role` antes de escribir.
- Test temporal verifica ambos casos sin modificar la configuración real.
- CI #818 y #819: success en PostgreSQL 16 y 17.6; último código comprobado en #819, HEAD `7e013b394c2efc9244558d211eb47814eba544f7`.
- W-019 sigue EN CURSO por revisión externa y validación runtime Auth; Supabase remoto continúa INACTIVE.


## 18. Última CI comprobada — 28-11-2026

- CI #820, run `46090817810`, HEAD `35a495b1ab9a4ef31e7e01ffcfc5e44f8c03831c`: success en PostgreSQL 16 y 17.6.
- Batería automatizada, Pages contract y cadena completa de migraciones/pruebas SQL completadas.
- El generador de configuración pública tiene test ejecutable de rechazo de JWT service_role y aceptación de anon.
- W-019 continúa EN CURSO por revisión independiente y validación runtime Auth; Supabase remoto sigue INACTIVE.
## 17. Revisión adversarial: ciclo de vida de organizaciones — 28-11-2026

- Hallazgo: las funciones centrales `private.can_access_operation`, `private.can_manage_operation`, `private.has_operation_role`, `private.is_org_finance_manager` y la RPC `public.accept_operation_invitation` no aplicaban de forma uniforme el estado de la organización. Una membresía personal activa podía mantener acceso aunque la organización estuviera suspendida o cerrada.
- Corrección aislada en `supabase/migrations/20261115110000_enforce_active_organization_operation_access.sql`: las rutas de acceso, gestión, rol aceptado, finanzas y aceptación de invitación requieren organización activa.
- Se preservaron las barreras previas de `has_operation_role`: rol aceptado, identidad `accepted_by` coincidente y confianza compartida L3. No se concedió EXECUTE directo a authenticated sobre este helper interno.
- Prueba adversarial añadida a `tests/three-company-postgres-integration.sql`: organización compradora suspendida pierde lectura y no puede aceptar invitación; organización titular suspendida pierde gestión y acceso financiero. El fixture restaura el estado anterior de membresía al terminar.
- Contrato estático de migraciones actualizado en `tests/company-inventory-mvp.test.mjs`, incluida la preservación de accepted_by y L3.
- CI #829, run `46093843119`, HEAD `aabd80e33d121cca290087e931230758a2579db7`: **success** en PostgreSQL 16 y 17.6; batería JS, contrato Pages, cadena completa de migraciones, pruebas de inventario y ensayo de tres empresas.
- Fallos intermedios #822–#828 investigados en logs y corregidos; no se consideran pruebas superadas. Causas: lista de migraciones no actualizada, escape incorrecto de regex, regresión temporal del gate accepted_by/L3 al endurecer helper, estado heredado del fixture y llamada directa de prueba a un helper cuyo EXECUTE está deliberadamente revocado.
- Supabase remoto sigue INACTIVE y sin modificaciones. No se ha ejecutado Auth real ni desplegado. La revisión sigue siendo estática/CI; no es pentest ni auditoría independiente.
- PR #195 permanece abierta, draft, sin merge. Rama 60 commits ahead y 0 behind de main en este corte; main intacta.

**Siguiente paso:** continuar revisión adversarial del resto de rutas de autorización multiempresa, especialmente invitaciones revocadas, membresías múltiples, inventario, storage, notificaciones y concurrencia. No fusionar ni desplegar.

### Ampliación verificada — confianza L3 y confirmaciones — 28-11-2026

- La revisión de rutas indirectas detectó que las confirmaciones usan `private.can_submit_operation_confirmation`, que depende de `private.organization_has_trust_level`. Por ello, no bastaba con endurecer las funciones de lectura y gestión.
- La migración `20261115110000_enforce_active_organization_operation_access.sql` ahora exige organización activa dentro de `organization_has_trust_level`, y conserva la autorización L3 vigente: último evento autorizado, autoridad verificada y ausencia de un evento posterior de revocación.
- Se preservan las comprobaciones anteriores de controles verificados, vigencia, L3/L4 y revocación; no se sustituye el sistema de autorización por una comprobación simplificada.
- Se añadieron pruebas para confirmar que un comprador activo y con L3 puede enviar confirmaciones, pero pierde esa capacidad al suspender su organización. El fixture reactiva temporalmente la autorización L3 del vendedor mediante su gestor de zona verificado y no reactiva la antigua membresía CEO suspendida.
- También se añadió una prueba de invitación explícitamente revocada: no permite leer el expediente ni volver a aceptarlo.
- CI #839, run `46094523062`, HEAD `bc4432d5f8f78f7ada291ca2a01014285ff2426a`: success en PostgreSQL 16 y 17.6; batería JS, contrato Pages, migraciones completas y pruebas SQL.
- CI #833–#838 fallaron durante el desarrollo; se inspeccionaron los logs. Se detectaron y corrigieron una regresión del gate L3 de revocación, un fixture de trust que necesitaba reautorización por gestor de zona y un bloque de aserciones estáticas mal insertado. No se presentan esos runs como éxitos.
- Supabase remoto sigue INACTIVE y sin modificaciones. PR #195 permanece draft y sin merge. No hay despliegue ni prueba Auth/GoTrue real.

### Ampliación verificada — evidencia por rol — 28-11-2026

- Hallazgo: el trigger `private.validate_evidence_role` comprobaba rol de participante y membresía activa, pero no el estado de la organización. Una cuenta miembro de dos empresas podía conservar acceso al expediente por la empresa activa e intentar cargar evidencia fotográfica como representante de la empresa suspendida.
- La migración `20261115110000_enforce_active_organization_operation_access.sql` reemplaza el trigger para exigir que la organización del rol de evidencia esté activa. El tipo genérico `document` conserva su flujo compartido; sigue sujeto a RLS y acceso al expediente.
- Prueba positiva: fotografía seller permitida con empresa activa. Prueba negativa: el mismo usuario mantiene acceso al expediente por su membresía buyer activa, pero no puede cargar fotografía del rol seller al suspender la empresa seller.
- CI #843, run `46094844880`, HEAD `eb26d89b6b020cd6abf3af6b85fde0e529faaddb`: success en PostgreSQL 16 y 17.6; batería JS, contrato Pages, migraciones completas, inventario y pruebas adversariales.
- PENDIENTE de decisión funcional: `private.is_inventory_manager` y la lectura de inventario se basan en membresía/rol, no en estado de organización. No se han cambiado porque la documentación no determina si una empresa suspendida debe conservar lectura o ajustes de inventario. Debe definirse antes de imponer un bloqueo.
- PENDIENTE técnico: en las migraciones revisadas no aparece configuración de buckets/policies `storage.objects`; la carga física de archivos y sus políticas no son verificables en el proyecto remoto INACTIVE. La tabla de metadatos de evidencia sí tiene RLS y control de rol.
- Supabase remoto sigue INACTIVE y sin modificaciones. PR #195 permanece draft y sin merge.

### Ampliación verificada — identidad única por rol — 28-11-2026

- Hallazgo: la batería ya exigía tres identidades distintas para aceptar seller/buyer/carrier, pero `public.accept_operation_invitation` no impedía que una cuenta miembro de varias empresas aceptase más de un papel.
- La migración `20261115110000_enforce_active_organization_operation_access.sql` comprueba, después de bloquear la fila de operación y antes de aceptar un papel nuevo, que la identidad no esté ya vinculada a otro rol aceptado en ese expediente. La fila de operación serializa intentos concurrentes. La repetición idempotente del mismo papel aceptado sigue permitida.
- Prueba adversarial: un usuario miembro de seller y buyer acepta seller; el intento posterior de aceptar buyer devuelve `IDENTITY_ALREADY_BOUND_TO_ANOTHER_ROLE` y buyer permanece invitado.
- CI #847, run `46095113083`, HEAD `7a0b3edd6186730fc402ec3d4431e7dd3381d277`: success en PostgreSQL 16 y 17.6.
- Pendientes anteriores se mantienen: decisión sobre lectura/escritura de inventario para empresas suspendidas; verificación de Storage real y políticas de objetos; Auth/GoTrue real; revisión independiente. Supabase remoto sigue INACTIVE y sin modificaciones.

### Ampliación verificada — carrera de aceptación de roles — 28-11-2026

- Se amplió `tests/concurrency-postgres-integration.sh` con dos sesiones PostgreSQL concurrentes que intentan aceptar seller y buyer usando la misma cuenta multiempresa mientras una tercera sesión mantiene bloqueada la fila de operación.
- Resultado esperado y observado: ambas solicitudes alcanzan la espera de bloqueo; tras liberar la fila, exactamente una aceptación tiene éxito y la otra falla con `IDENTITY_ALREADY_BOUND_TO_ANOTHER_ROLE`. El estado final contiene un solo rol aceptado por esa identidad.
- Se mantienen los otros ensayos concurrentes existentes: dos reservas de stock simultáneas con solo una reserva posible y transición concurrente con revocación de membresía, que debe denegarse en la revalidación posterior al bloqueo.
- CI #852, run `46095599459`, HEAD `7a111c062b596dbf5adda19259d70d03c2c5b549`: success en PostgreSQL 16 y 17.6, incluyendo las tres carreras.
- Fallos #849–#851 se investigaron: IDs de fixture incorrectos y creador sin membresía activa en la primera versión del ensayo; se corrigió para usar el fixture real de tres empresas y la identidad multiempresa autorizada.
- Pendientes: concurrencia de cargas Storage reales, reglas de inventario para empresas suspendidas y pruebas Auth/GoTrue real. Supabase remoto sigue INACTIVE.


### Continuación verificada — aislamiento de notificaciones — 28-11-2026

- Se detectó una incoherencia en `notifications_recipient_select`: el acceso al expediente ya exigía organización activa, pero el filtro del destinatario solo comprobaba membresía activa mediante `private.is_org_member`.
- En una identidad con varias membresías, esto podía mostrar notificaciones de una organización suspendida mientras el usuario conservase acceso al expediente por otra organización activa.
- La migración `20261115110000_enforce_active_organization_operation_access.sql` reemplaza la política para exigir también `organizations.status='active'` en la organización destinataria. Los avisos generales sin destinatario de empresa mantienen el acceso por participación.
- Prueba negativa/positiva añadida: identidad multiempresa no ve el aviso de la organización suspendida, pero sí el de la organización activa.
- CI #854, run `46099542759`, HEAD de código `7b4418baa9086821af722bd9912f2d613b987e52`: **success** en PostgreSQL 16 y 17.6, incluidos batería, Pages, cadena completa de migraciones y prueba de tres empresas.
- La rama W-019 queda 88 commits ahead y 0 behind de main en este corte. PR #195 abierta en borrador, sin merge. main intacta.
- Supabase FIA-CO continúa INACTIVE; no se reactivó, no se aplicó SQL ni se escribieron datos remotos. No hay despliegue.
- Pendientes: decisión funcional sobre inventario de empresas suspendidas; Storage real; Auth/GoTrue runtime; revisión independiente. Dictamen para datos reales: UNRESOLVED.


### Revisión de Storage — 28-11-2026

- Los dos módulos JavaScript de Centro de Operaciones y la página privada revisados no contienen flujo de subida/descarga de archivos ni generación de URL firmada.
- La tabla `operation_evidence` registra metadatos; el acceso cliente a `storage_path` está restringido y el trigger valida fotografías por rol. La ruta genérica `document` permite metadatos compartidos bajo RLS, pero no equivale a almacenar un fichero.
- No se ha localizado configuración de bucket ni políticas `storage.objects` en los artefactos revisados. Supabase remoto sigue INACTIVE, por lo que la configuración efectiva de Storage no es verificable.
- Estado: Storage físico **NO IMPLEMENTADO / NO VERIFICABLE EN REMOTO**. No se han creado buckets, políticas, objetos ni URLs firmadas.
- Gate previo a piloto: bucket privado, políticas por organización/operación/rol, path asignado y validado en servidor, y pruebas negativas de lectura/escritura cruzada y revocación.


### Límite funcional de notificaciones — 28-11-2026

El backend genera registros en `operation_notifications` desde triggers de eventos. En los dos módulos del Centro de Operaciones revisados no hay consulta ni presentación de esos registros. Aunque existe grant de actualización de `read_at`, no se localizó policy RLS de UPDATE, por lo que el marcado de lectura no está demostrado. Estado: generación backend comprobada; bandeja visual y ciclo de lectura pendientes. No presentarlo todavía como sistema de avisos completo ni ampliar permisos sin definir el flujo.


### Verificación adversarial adicional de inventario — 28-11-2026

- Se añadieron pruebas negativas para impedir que un `manager` de una organización use las RPC SECURITY DEFINER `record_inventory_movement` y `reserve_inventory_item` sobre artículos de otra empresa. Ambas deben devolver `INVENTORY_FORBIDDEN`.
- CI #868, run `46100336630`, commit `bc3f7513788909db6d1daed4c3e1d9cf93bec380`: **success** en PostgreSQL 16 y 17.6; el log registra `CROSS-ORGANIZATION INVENTORY RPC WRITES DENIED: PASS`.
- Se comprobó además que `20261114170000_bind_ceo_membership_to_l3_authority.sql` ya autoriza el rol `ceo` en el helper de inventario; no se modificó.
- No se ha cambiado el tratamiento de inventario para organizaciones suspendidas. Esa regla continúa PENDIENTE de decisión funcional.


### Vista de existencias — aislamiento entre empresas — 28-11-2026

La prueba adversarial ahora consulta `public.inventory_stock` como manager de otra organización y exige cero filas, además de comprobar que las tablas base no filtran artículos, movimientos ni reservas. CI #873, run `46100500960`, commit `d76d16b3d9553d5134c92ed960f90eae33bb3bb0`: success en PostgreSQL 16 y 17.6. La vista usa `security_invoker=true`; la prueba valida el resultado bajo el rol `authenticated`.


### Cobertura completa de RPC de inventario entre empresas — 28-11-2026

La prueba adversarial cubre ahora las tres RPC SECURITY DEFINER: `record_inventory_movement`, `reserve_inventory_item` y `release_inventory_reservation`. Un manager de otra organización debe recibir `INVENTORY_FORBIDDEN` al intentar escribir o cerrar una reserva ajena. La reserva de prueba se libera después con la identidad propietaria para preservar los balances. También se comprueba que la vista `inventory_stock` no filtra filas entre empresas. CI #879, run `46100697588`, commit `0fceefcf6dee3f5dd6fe92450bf51abd95028f6e`: success en PostgreSQL 16 y 17.6. Sin cambios en la regla funcional pendiente para organizaciones suspendidas.


## Actualización verificada — 09-12-2026

### GitHub y CI

- PR #192 sigue abierta, no fusionada. HEAD consultado: `1323b7224938a67c48bcb2852b456aae856d342f`. Run #985 / `47453033994`: SUCCESS en PostgreSQL 16 y 17.6.
- PR #194 sigue abierta en borrador. HEAD consultado: `a68f2778f9844d1c20ccb008c993d8e07ab66318`. Run #791 / `44338301228`: SUCCESS en PostgreSQL 16 y 17.6.
- PR #195 sigue abierta en borrador. Rama `work/fia-co-foundation-2026-11-28`. Antes de la actualización documental, HEAD `765539a84ede45c12f1f78942320427ff492e08d`; run #883 / `46100853186`: SUCCESS en PostgreSQL 16 y 17.6, con sintaxis JS, contrato Pages, batería automatizada y cadena completa de migraciones/pruebas.
- El 09-12 se añadió el SDD `docs/SDD-REAL-BUSINESS-ONBOARDING-AND-TRIPARTITE-INVITATIONS-V1.md` mediante commit `2c3bd7770a6c0dd61ebc421cf72f632ce284e76e`. Se verificó su lectura desde GitHub. No se encontró ejecución CI asociada a ese commit documental.
- Ninguna PR se ha fusionado en esta actuación. No se ha modificado `main`.

### Supabase remoto — lectura del 09-12-2026

- Proyecto FIA-CO `etttredbkbcgqwciipls`: `ACTIVE_HEALTHY`; PostgreSQL 17.6.1.
- Historial remoto consultable: 22 migraciones registradas.
- Inventario consultado: 65 tablas entre los esquemas incluidos en la consulta.
- Hallazgo del linter: 9 funciones `SECURITY DEFINER` del esquema público ejecutables por `authenticated`. Es un aviso que exige revisar cuerpo, autorización interna y necesidad de exposición; no demuestra por sí solo vulnerabilidad.
- `private.synthetic_cleanup_runs` tiene RLS desactivado. La consulta de privilegios confirma que `anon` y `authenticated` no tienen SELECT/INSERT/UPDATE/DELETE sobre ella. Es endurecimiento pendiente; no se ha observado exposición por permisos de cliente.
- Tres tablas privadas tienen RLS activado sin policies y tampoco conceden privilegios directos a roles cliente. No crear policies ni abrir permisos solo para eliminar el aviso.
- El linter informa de 48 índices sin uso registrado. No eliminarlos sin análisis de consultas, tamaño y carga.
- La protección Auth frente a contraseñas filtradas continúa desactivada por decisión expresa del propietario para esta fase. No modificar.
- No se ejecutó SQL de escritura, migración, cambio Auth/Storage/RLS, reactivación, despliegue ni modificación de datos remotos.

### Brecha funcional confirmada

- El registro actual crea una cuenta Auth y solicita acceso a una organización sintética mediante `request_pilot_access`; la RPC rechaza organizaciones no sintéticas.
- El Centro de Operaciones filtra operaciones y pertenencias sintéticas.
- No se ha encontrado una tabla independiente para invitar personas a una empresa.
- La aceptación de una participación de operación exige que el usuario ya tenga pertenencia activa a la organización participante.
- La RPC `create_operation_draft` existe para tres organizaciones reales distintas y activas, pero la interfaz actual revisada no la invoca.
- Por tanto, el recorrido de alta empresarial e invitación real aún no está conectado de extremo a extremo.

### Siguiente trabajo

- Se creó el SDD de alta empresarial e invitaciones tripartitas con alcance, reglas, diseño, pruebas y límites.
- Mantener W-019 abierto: integración y revisión independiente de las bases.
- Preparar W-020: implementar por etapas el alta empresarial, invitaciones de organización y conexión del expediente real en la rama aislada, después de cerrar contratos y revisar migraciones pendientes.
- Antes de cualquier piloto real: reconciliar las 22 migraciones remotas con la cadena local, revisar las diez migraciones de endurecimiento pendientes, probar recuperación, revisar Auth/GoTrue y diseñar Storage privado.
- Todo sigue limitado a rama aislada y CI con datos sintéticos. Sin merge, despliegue ni cambios remotos.
