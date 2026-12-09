# SDD — consolidación de cimientos FIA&CO

**Versión:** 0.1 — borrador de trabajo  
**Fecha:** 28-11-2026  
**Estado:** especificación inicial; contratos pendientes de cerrar tras inventario completo.  
**Rama:** `work/fia-co-foundation-2026-11-28`

## 1. Problema

El repositorio contiene varias piezas útiles, pero no existe todavía una integración verificada entre las líneas de trabajo de Centro de Operaciones (#192) y alta progresiva (#194). Se han detectado diferencias entre contratos de roles, estados de operación, controles de acceso, auditoría y documentación. Supabase aparece INACTIVE y su historial remoto actual no se ha podido consultar.

El riesgo no es solo de compilación: las diferencias pueden producir permisos incoherentes, estados incompatibles, duplicación de efectos o pérdida de trazabilidad.

## 2. Objetivo

Establecer una base coherente, verificable y mantenible para integrar las piezas existentes sin reiniciar el proyecto, sin perder funcionalidades ni decisiones y sin modificar producción o Supabase remoto.

## 3. Alcance autorizado

- Trabajar en `work/fia-co-foundation-2026-11-28`.
- Inspeccionar, documentar, modificar código y pruebas en esta rama.
- Ejecutar pruebas locales/aisladas cuando el entorno lo permita.
- Preparar commits y vistas previas de rama autorizadas por el propietario.
- Actualizar documentos de estado, mapa, catálogo, registro y traspaso con evidencia.

## 4. Fuera de alcance sin autorización específica

- Merge a `main`.
- Despliegue de producción o cambios de configuración productiva.
- Reactivar Supabase, crear branches/proyectos de Supabase con posible coste, aplicar SQL/migraciones remotas, cambiar Auth/Storage/RLS remotos o modificar datos.
- Borrar cuentas, organizaciones, operaciones, evidencias, documentos, ramas o PR.
- Añadir servicios de pago o dependencias con coste.
- Habilitar uso con datos reales o declarar el piloto listo.

## 5. Principios y reglas de negocio que no se deben alterar

1. FIA&CO coordina operaciones B2B entre vendedor, transportista y comprador; no recibe, custodia ni mueve fondos.
2. Una identidad personal puede relacionarse con varias organizaciones, manteniendo separados sus espacios, pertenencias y permisos.
3. Identidad, pertenencia, cargo, representación, permiso, nivel Trust L0-L4, requisito documental D1-D3 y aprobación humana son conceptos diferentes.
4. La pertenencia revocada debe cortar el acceso que dependa de esa pertenencia, incluso cuando la persona fuera creadora histórica de la operación.
5. La autorización se valida en servidor; no confiar en claims, roles, IDs o verificaciones enviados por el navegador.
6. La incorporación progresiva solicita solo datos necesarios para la acción concreta. Las funciones de PR #194 son selectores de requisitos, no autenticación, verificación, concesión de permisos ni persistencia.
7. No convertir la simulación local en flujo real por defecto. Mantener separación visible entre demo y backend autenticado.
8. La IA Maestra no recibe comunicación directa IA-a-IA desde asistentes de espacios empresariales. El circuito de transmisión exige revisión y autorización humana; el backend conserva la autoridad.

## 6. Áreas afectadas y dependencias

### A. Identidad, pertenencia y permisos
- Código base: `core/identity/access-control.mjs`.
- Propuesta alta progresiva: `core/identity/progressive-intake.mjs`, `core/identity/document-requirements.mjs` en #194.
- Persistencia: `organization_members`, `organizations`, relaciones de participantes y políticas RLS.
- Contrato de autorización: no existe un único enum de cargos que deba traducirse directamente. Identidad = usuario Auth; pertenencia = organization_members activa; participación = operation_participants con rol seller/buyer/carrier y aceptación; representación de riesgo alto = verificaciones/eventos L3; nivel Trust y aprobación humana son controles separados.
- La autoridad backend reside en RLS y RPC SQL con comprobaciones servidoras. Los nombres OWNER/ADMIN/OPERATOR/VIEWER de core/identity/access-control.mjs y member/manager/admin/ceo de member_role no son equivalentes ni conceden por sí solos permisos universales. El cargo organiza; el permiso efectivo depende de persona, organización, recurso, acción, finalidad y vigencia. No crear tablas nuevas en esta consolidación.

### B. Operaciones y estados
- Código #192: `core/operations/operation-engine.mjs`, Centro de Operaciones frontend y RPC SQL.
- Estados JS observados: `DRAFT`, `AWAITING_ACCEPTANCE`, `CONDITIONED`, `IN_PROGRESS`, `DELIVERED`, `ACCEPTED`, `READY_FOR_RELEASE`, `RELEASE_REQUESTED`, `DISPUTED`, `CLOSED`, `CANCELLED`.
- Estados SQL observados en funciones: `draft`, `invited`, `accepted`, `in_transit`, `delivered`, `completed`, `disputed`, `cancelled`.
- Contrato por entorno: el motor JS y OPERATION-ENGINE.md describen la máquina local de demostración; su documentación declara que no es autoridad transaccional. El backend Supabase usa su propio contrato de estados, impuesto por RPC y base de datos. No convertir uno en el otro por equivalencia nominal.
- Backend SQL observado: draft → invited → accepted → in_transit → delivered → completed, con disputed/cancelled y bloqueo financiero temporal. El motor local añade CONDITIONED, READY_FOR_RELEASE, RELEASE_REQUESTED y CLOSED. Estos pasos de liberación siguen siendo prototipo/no implementados en el backend; no afirmar integración PSP ni liberación real.

### C. Auditoría, idempotencia y concurrencia
- Código SQL: operation_audit_events, append_operation_audit y RPC de creación/aceptación/transición/reserva/ofertas. append_operation_audit bloquea la fila de operations con FOR UPDATE antes de encadenar e insertar el evento; las RPC revisadas ejecutan acción y auditoría en la misma transacción.
- Regla: operación y evento deben confirmarse en una misma transacción o patrón outbox transaccional.
- Reintento idéntico: mismo resultado sin duplicar efectos.
- Misma clave con actor, empresa, rol, payload o versión diferente: rechazo explícito.
- Cambios de autorización durante espera de locks: revalidación después del lock.
- Verificar orden de locks, colisiones y alcance real de claves de idempotencia.

### D. Migraciones y Supabase
- #192 añade cuatro migraciones base de operación/aislamiento y diez de hardening.
- Diez hardening en orden cronológico: 150000, 150100, 150200, 150400, 150500, 150600, 150700, 150800, 150900, 151000.
- Ocho de las diez incluyen BEGIN/COMMIT explícitos; 150100 y 150700 no. Confirmar atomicidad efectiva del runner y decidir si deben envolverse.
- La 150700 cambia grants de lectura por columna; validar frontend, RLS y lectura de cada rol.
- La 151000 crea solo triggers ausentes; validar que no duplique los existentes.
- El historial remoto no se pudo consultar el 28-11 porque Supabase está INACTIVE. Los datos del informe 18-11 son históricos, no estado remoto actual.
- No ejecutar cambios remotos.

### E. Documentación y pruebas
- #194 también cambia `DECISION-LOG.md`, `PROJECT-MAP.md` y `WORK-REGISTER.md`; esta rama ya ha actualizado esos documentos. Al integrar, resolver por contenido, no sobrescribirlos con una versión antigua.
- #192 y #194 comparten `scripts/run-mvp-tests.sh`. La versión final debe incluir las pruebas añadidas por ambas ramas.
- CI conjunto verificado en PR #195: batería MVP y cadena completa de baselines/migraciones pasan en PostgreSQL 16 y 17.6. PR #195 permanece en borrador y no se fusiona.

## 7. Secuencia de implementación

1. **Inventario exacto:** revisar todos los diffs de #192 y #194, incluyendo archivos nuevos, borrados, renombrados y cambios de workflow. Registrar SHA por rama.
2. **Contratos:** cerrar primero identidad/pertenencia/roles; después estados/transiciones; después auditoría/idempotencia. Registrar decisiones y compatibilidad.
3. **Migraciones:** revisar cada archivo con su baseline, funciones previas, grants, RLS, triggers y orden. Verificar transacción y runner. Preparar tests negativos y positivos.
4. **Integración:** incorporar los cambios en capas sobre esta rama, conservando ambas versiones de pruebas y resolviendo los cambios documentales de #194 con los documentos actuales.
5. **Verificación:** ejecutar sintaxis, batería MVP, migraciones completas en PostgreSQL efímero 16 y 17.6, pruebas SQL de tres empresas, finanzas, inventario, concurrencia, idempotencia y permisos.
6. **Auditoría independiente:** revisión de seguridad del diff integrado y de la matriz de permisos/estados. Quien implementa no certifica por sí solo.
7. **Cierre:** actualizar estado, registro, mapa y traspaso. Presentar resultados y riesgos residuales. No merge ni Supabase remoto.

## 8. Criterios de aceptación

- No se pierde ninguna función, prueba o documento útil de #192/#194.
- El script de pruebas contiene la unión de las adiciones pertinentes de ambas PR, sin duplicados.
- Existe un único contrato documentado de roles/capacidades y una única fuente autoritativa para autorización.
- La pertenencia revocada bloquea lectura y escritura por todas las rutas relevantes.
- Existe un contrato único de estados y transiciones, o un adaptador explícito y probado entre contratos heredados.
- Cada transición identifica actor autorizado, estado previo, versión esperada y clave de petición.
- Reintentos idénticos no duplican efectos; reuso no equivalente se rechaza.
- Acción y auditoría son atómicas o quedan protegidas por outbox transaccional.
- Migraciones pasan desde baseline limpio en PostgreSQL 16 y 17.6, sin duplicar triggers ni grants.
- Pruebas positivas y negativas cubren tres organizaciones independientes, usuarios con múltiples pertenencias y revocación.
- Ningún test usa datos reales ni modifica Supabase remoto.
- CI se ejecuta sobre el commit exacto integrado y termina correctamente.
- Auditoría independiente no deja hallazgos críticos/altos abiertos para el alcance validado.

## 9. Riesgos y preguntas abiertas

- ¿Cuál es la matriz canónica de cargos y permisos? La debe definir el producto, apoyándose en el inventario real; no inferirla de los nombres actuales.
- Mantener separados los estados del motor demo y del backend hasta que exista una implementación server-side del flujo de liberación; no inventar una traducción que convierta completed en CLOSED ni que simule estados PSP.
- ¿Qué versión exacta de baseline/migraciones reproduce la base histórica y cómo reconciliarla sin tocar el proyecto INACTIVE?
- ¿Qué rutas de frontend dependen de columnas que la migración 150700 deja de exponer?
- Resuelto 28-11: el workflow aplica cada baseline/migración mediante psql -f sin --single-transaction; no existe transacción automática por archivo. Por ello, 150700 requiere BEGIN/COMMIT explícitos; 150100 es una sola sentencia DDL.
- ¿El hash-chain de auditoría SQL soporta concurrencia y fallos de inserción sin huecos o mutaciones parciales?
- ¿Qué pruebas de CI pueden ejecutarse en una rama de trabajo sin abrir PR? El workflow actual de MVP se activa en PR hacia main, workflow_dispatch o pushes a ramas expresamente enumeradas; la rama de trabajo no está en la lista de push.

## 10. Evidencia y cambios

- Rama de trabajo creada desde `main` SHA `cff58ae24fdd5faa1449fac29bdc0f6e32a646b8`.
- Estado inicial y documentación de continuidad actualizados en esta rama.
- No se ha modificado código funcional, workflows, `main`, producción ni Supabase remoto.
- No se ha ejecutado CI integrado sobre esta rama.

## 11. Revalidación técnica en vivo — 28-11-2026

### GitHub y CI

- main continúa en SHA cff58ae24fdd5faa1449fac29bdc0f6e32a646b8.
- El commit de integración de código 434320f1ec57e5f9adb98f05bc8e4b53d97db030 pasó CI #793; el checkpoint documental 7201f623f76bb04c4dcf2a674804477cff4579d4 pasó CI #794; el checkpoint de auditoría a5789645c5ded7064b10549077b90162cbcbc2fb pasó CI #795. En ese último checkpoint la rama estaba 23 commits por delante y 0 por detrás de main; 64 archivos modificados.
- PR #192: abierta, no borrador, HEAD 0962ba6102ce341ef323d3c7a886d8ef82cbe000, 39 archivos, sin fusionar. CI 44336484863: success en el commit exacto.
- PR #194: abierta, borrador, HEAD a68f2778f9844d1c20ccb008c993d8e07ab66318, 19 archivos, sin fusionar. CI 44338301228: success en el commit exacto.
- PR #195 se abrió como borrador de validación, sin fusionar. CI #793 pasó en el HEAD 434320f1ec57e5f9adb98f05bc8e4b53d97db030, con los dos jobs PostgreSQL 16 y 17.6 en success. El run #792 anterior falló por una aserción heredada que exigía logout fire-and-forget; se corrigió la prueba y el run posterior pasó.

### Integración de pruebas

- scripts/run-mvp-tests.sh es el único archivo compartido entre los diffs de código de #192 y #194.
- #192 añade private-operation-center-synthetic-isolation.test.mjs, service-worker-cache.test.mjs y frontend-idempotency.test.mjs.
- #194 añade progressive-intake.test.mjs, synthetic-fixture-contract.test.mjs y synthetic-supabase-cleanup-script.test.mjs.
- Las seis adiciones son distintas y deben coexistir; no se debe reemplazar la versión completa de una PR por la otra.

### Hallazgo de atomicidad

- .github/workflows/mvp-tests.yml aplica los archivos de baseline y migración mediante psql -f en un bucle, sin --single-transaction.
- 20261115010000_make_l3_authorization_retry_idempotent.sql contiene una sola sentencia DDL, atómica por sí misma.
- 20261115070000_minimize_company_verification_column_visibility.sql contiene cuatro sentencias REVOKE/GRANT sin transacción explícita. Si una sentencia posterior falla, las anteriores pueden quedar aplicadas en el entorno de ejecución. Corrección requerida antes de integrar: añadir BEGIN y COMMIT al archivo de migración y volver a ejecutar CI.
- tests/three-company-postgres-integration.sql comprueba permisos de columna permitidos y denegados de la 150700; esa prueba no verifica por sí sola la atomicidad del archivo.

### PR #194: alcance comprobado

- progressive-intake.mjs y document-requirements.mjs son selectores de requisitos. Sus comentarios y resultados indican que no autentican, verifican documentos, conceden permisos ni persisten información.
- El fixture se marca DOCUMENTED_NOT_SEEDED, prohíbe cuentas Auth y seed remoto y usa identificadores simbólicos.
- El script de limpieza sintética es una rutina administrativa destructiva, con IDs/recuentos fijados y aserciones; solo se ha inspeccionado estáticamente. No ejecutar en remoto ni en esta fase.

### Supabase

- La consulta viva de get_project confirma FIA-CO etttredbkbcgqwciipls en INACTIVE, región eu-west-1, PostgreSQL 17.6.
- No se consultó el historial de migraciones porque el proyecto está inactivo. No se reactivó, modificó ni escribió en remoto.

Estado W-019: EN CURSO. Integración aislada y CI conjunto verificados; falta revisión de seguridad independiente. No merge ni Supabase remoto.

## 12. Cierre de contratos y hallazgos de revisión estática — 28-11-2026

### Identidad y permisos

- La especificación de espacios empresariales define permisos configurables por persona, organización, área, recurso, acción, finalidad, vigencia, concedente y aprobación. Departamentos y cargos no conceden acceso implícito.
- El esquema actual aporta identidad Auth, pertenencia activa, participación por operación y autoridad L3. El servidor aplica RLS/RPC. Las etiquetas OWNER/ADMIN/OPERATOR/VIEWER y member/manager/admin/ceo no deben fusionarse ni tratarse como una tabla de equivalencias.
- La gestión granular por departamento/acción todavía no está implementada. Esta consolidación no crea un sistema paralelo ni nuevas tablas para aparentar que lo está.

### Estados de operación

- Se conserva la separación documentada: core/operations/operation-engine.mjs es motor local de demostración; las RPC y restricciones SQL son la autoridad del backend.
- El backend SQL termina hoy en completed después de la confirmación de recepción; no tiene estados persistidos READY_FOR_RELEASE, RELEASE_REQUESTED o CLOSED. El motor local sí los representa, pero no ejecuta ni ordena movimientos de fondos.
- El estado SQL blocked se utiliza como bloqueo financiero temporal y conserva status_before_block; no debe interpretarse como una fase normal del ciclo de vida.
- No se añade una traducción automática entre los dos motores en esta fase. La UI backend sigue mostrando el estado que devuelve SQL. Cualquier futura convergencia exige implementación y pruebas server-side, además de integración PSP autorizada.

### Auditoría e idempotencia

- append_operation_audit bloquea la fila de la operación antes de leer el último hash e insertar el evento. Las RPC de creación, aceptación y transición revisadas escriben el cambio y su evento dentro de la misma transacción PostgreSQL; un fallo de auditoría revierte la operación.
- La cadena SHA-256 es una comprobación encadenada de cambios, no una firma digital ni una garantía criptográfica frente a un administrador de base de datos capaz de reescribir los datos.
- La migración 150200 valida actor, tipo, rol/payload y versión para los reintentos de las RPC revisadas. La auditoría independiente debe revisar también las rutas de cotización, inventario, incidencias y triggers.

### Hallazgos de interfaz y recuperación

- En frontend/js/operation-center.js se corrigió la segunda ruta: logoutBackend espera la revocación remota, aplica timeout y distingue cierre local de revocación confirmada. La prueba de contrato pasó en CI #793. W-017 sigue abierto solo para la prueba runtime de Auth, no disponible mientras Supabase esté INACTIVE.
- core/recovery/operation-backup.mjs calcula SHA-256 sin clave sobre el propio contenido del backup. Detecta corrupción accidental si el digest se conserva aparte, pero no autentica el origen ni impide que alguien modifique contenido y recalcule el digest. No presentarlo como backup autenticado, cifrado o restauración probada.
- PR #194 añade document-requirements.mjs como selector puro de requisitos, con permiso/validación/persistencia explícitamente falsos. Se añadió document-requirements.test.mjs y pasó en CI #793.

### Resultado de esta fase

- Contratos de identidad/permisos y separación de estados quedan definidos sin inventar equivalencias ni crear tablas duplicadas.
- La integración de #192/#194 está en la rama W-019; 150700 tiene BEGIN/COMMIT; las pruebas nuevas y el CI conjunto pasan. Sigue pendiente la auditoría de seguridad independiente y la verificación runtime de Auth/entorno remoto.
- W-019 permanece EN CURSO. Ningún cambio de producción, merge o escritura en Supabase remoto está autorizado por esta tarea.

## 13. Resultado de integración y verificación — 28-11-2026

- Commit integrado y validado: 434320f1ec57e5f9adb98f05bc8e4b53d97db030. PR de validación #195, abierta en borrador, base main cff58ae24fdd5faa1449fac29bdc0f6e32a646b8, sin merge.
- CI #793: success en PostgreSQL 16 y 17.6. Ambos jobs completaron sintaxis, Pages contract, batería MVP y cadena completa de baselines/migraciones más pruebas SQL de inventario, tres empresas, finanzas y concurrencia.
- Pasaron explícitamente backend-logout-contract, migration-transaction-contract, document-requirements, progressive-intake y synthetic-fixture-contract.
- Revisión estática de las diez migraciones de hardening: las 16 funciones SECURITY DEFINER inspeccionadas tienen SET search_path explícito y seguro; no se encontraron search_path = public, SQL dinámico EXECUTE FORMAT ni GRANT ALL. 150100 es una sola sentencia DDL; las otras nueve migraciones están envueltas en BEGIN/COMMIT.
- La migración 150700 ya aplica sus cuatro REVOKE/GRANT dentro de una transacción explícita.
- Límites residuales: Supabase remoto continúa INACTIVE y su historial actual no se puede consultar; no se ha ejecutado Auth real, aplicado SQL remoto, creado cuentas ni sembrado datos. La revisión de seguridad independiente sigue pendiente.
- La suma SHA-256 del módulo de backup no autentica el origen; no equivale a backup cifrado ni restauración verificada. La cadena SHA-256 de auditoría tampoco es una firma digital frente a un administrador privilegiado.
## 14. Inventario de PR #187 — 28-11-2026

- PR #187 sigue abierta, no borrador, sin fusionar. HEAD 8e1a9d3d9952a5b17fb442d38cbe73f5ee6a99e6; base histórica a1f75838f643f0fd08778e00df637f42ca919c7d; modifica únicamente frontend/css/home-production.css (+100/-0).
- La rama de #187 está 1 commit por delante y 2 por detrás de main; GitHub devuelve mergeable=false y mergeable_state=dirty.
- main contiene el commit posterior 3c20afc920bda8e5714604cab0918ed67b15e1ac (14-11-2026, Integrate three-company demo into FIA&CO) y un bloque de estilos actual para .demo-expedient, .demo-metrics y .demo-case. El CSS de #187 vuelve a declarar esos selectores con una variante visual distinta y solapa el diseño vigente.
- Decisión de consolidación: no copiar ni fusionar #187 en W-019. Se conserva abierta para revisión visual/rebase separado; así se evita sobrescribir la versión actual de la portada y del expediente público. PR #195 integra #192/#194, no #187.

## 15. Revisión complementaria frontend y verificación CI — 28-11-2026

### Superficies y frontera público/privado

- El artefacto Pages público incluye `frontend/operation-center.html`; excluye `operation-center-private.html` y sus JS/CSS mediante `config/pages-public-allowlist.txt`. El test `pages-public-private-boundary.test.mjs` comprueba la exclusión y el artefacto generado.
- La página pública combina dos modos: simulación local sintética y un panel autenticado de Supabase que consulta operaciones reales y permite crear un borrador persistente. El encabezado general dice `DEMO SINTÉTICA`, aunque el panel real advierte que no usa datos demo y que crea registros persistentes. No se ha detectado que el panel omita RLS/Auth; el problema identificado es la ambigüedad entre los modos. Antes de piloto, la UI debe distinguir inequívocamente la simulación de cualquier acción persistente y advertir junto al punto de escritura.
- El centro privado de pruebas se mantiene fuera de Pages público y consulta exclusivamente operaciones, organizaciones y solicitudes sintéticas según sus filtros y pruebas de contrato.
- Hay dos adaptadores frontend de Supabase: `operation-center.js` implementa Auth/REST directamente; `operation-center-private.js` usa `supabase-browser-client.js`. No se fusionan automáticamente porque las superficies tienen finalidades distintas, pero debe evaluarse reutilizar el cliente común para reducir divergencia sin mezclar permisos ni datos.

### CI posterior al registro de auditoría

- El commit `eb8fefe03013b6dce887463f7566edcc44988cd4` (addendum de revisión estática) pasó CI #797, run `46088362929`, con ambos jobs PostgreSQL 16 y 17.6 en `success`.
- La ejecución completó sintaxis JavaScript, contrato Pages, batería automatizada y aplicación de la cadena completa de migraciones más pruebas SQL de inventario, tres empresas, finanzas y concurrencia.

### Estado actualizado

- Integración aislada #192/#194 y CI hasta #797: verificados en la rama W-019.
- Seguridad: revisión estática interna ampliada, pero auditoría independiente pendiente.
- Supabase remoto: INACTIVE; Auth runtime e historial de migraciones no verificables.
- Dictamen: **UNRESOLVED para datos reales**. No merge, despliegue, reactivación remota ni uso empresarial real.
- Siguiente trabajo: resolver la ambigüedad de modos de la página pública y evaluar el adaptador común; después preparar pruebas adversariales independientes y entorno aislado.


## 16. Corrección de claridad de entorno — 28-11-2026

- Se aclaró la página pública `operation-center.html` para diferenciar la simulación local del panel autenticado real. La consulta se identifica como datos reales protegidos por RLS; el formulario y botón indican que crean un borrador persistente en Supabase; se advierte que no se deben introducir datos empresariales reales antes de la habilitación expresa del piloto.
- Se añadieron aserciones al contrato Pages para evitar que esos avisos desaparezcan en cambios posteriores.
- CI #803 (run `46089244801`) pasó en PostgreSQL 16 y 17.6 sobre HEAD `55933452c3ea210aabc1aece3c8b78d1d710fdde`.
- La corrección es informativa, no un bloqueo técnico de escrituras. La habilitación real debe seguir dependiendo de los gates server-side y de autorización de piloto; no se ha creado una bandera ni se ha cambiado SQL.


### Trazabilidad de CI #802–#804 — 28-11-2026

- #802 falló en sintaxis JavaScript en ambos motores por una regex mal escapada en el nuevo test Pages. La causa fue localizada en el log: `SyntaxError: Invalid regular expression flags`.
- Se corrigió el test con aserciones de texto literal. #803 pasó sobre el código corregido en PostgreSQL 16 y 17.6; #804 pasó sobre el checkpoint documental posterior.
- La prueba sigue verificando la presencia literal de la etiqueta, aviso de persistencia y bloqueo informativo; no se eliminó ni debilitó la aserción.


## 17. Cliente Supabase compartido — 28-11-2026

### Cambio aplicado

- `operation-center.js` y `operation-center-private.js` comparten ahora `supabase-browser-client.js`; desaparecen sus llamadas directas de Auth/REST. Se conserva la separación funcional: el centro público consulta operaciones reales autorizadas y mantiene su demo local; el centro privado trabaja solo con entidades sintéticas.
- El cliente común fija `cache: no-store`, `credentials: omit`, clave publishable y cabecera Authorization desde el token de sesión, sin permitir que cabeceras aportadas por el llamador reemplacen credenciales.
- Se añade `refreshSession(refreshToken)` sin bearer de sesión caducado; la renovación rota los tokens y actualiza la sesión solo si sigue siendo la sesión vigente.
- El logout común solicita revocación con AbortController de 10 segundos. Ambos centros limpian el estado local y muestran si la revocación remota se confirmó o no.
- Se convierte el script público a módulo ES, se añaden los módulos comunes y la configuración publishable a la allowlist Pages y se actualizan versiones de caché.
- Las pruebas cubren refresh sin Authorization anterior, logout, ausencia de fetch directo, uso común por ambos centros y ausencia de claves secretas en el módulo público.

### Verificación

- CI #816, run `46090336032`, HEAD `c9a9c42b822c66474ec28ecde05b155431795738`: success en PostgreSQL 16 y 17.6. Batería, Pages contract y migraciones completas superadas.
- Los fallos intermedios #807–#815 fueron investigados en logs: tests heredados aún exigían claves hardcoded, fetch directo y versiones anteriores; además, un test nuevo contenía una regex inválida. Se actualizaron los contratos para reflejar el diseño común, sin eliminar los controles. #816 es la ejecución completa posterior a esas correcciones.

### Riesgos residuales

- No se ha probado Auth real, rotación/revocación GoTrue ni RLS remoto: Supabase sigue INACTIVE.
- La clave publishable es pública por diseño; nunca debe sustituirse por service_role/secret. El test protege esta frontera.
- El aviso de no usar datos empresariales reales antes del piloto es informativo, no un kill-switch server-side.
- Sigue pendiente auditoría de seguridad independiente. No merge ni despliegue.


## 18. Validación de rol JWT en el generador de configuración — 28-11-2026

- El generador de configuración pública valida ahora el rol interno de JWT legacy: solo permite `anon`; rechaza `service_role` y payloads inválidos antes de escribir `supabase-public-config.js`. Las claves `sb_publishable_` se mantienen admitidas.
- La prueba ejecuta el generador en un directorio temporal: un JWT `service_role` debe fallar y no crear salida; un JWT `anon` debe generar configuración. No toca el fichero real.
- CI #818 y #819: success en PostgreSQL 16 y 17.6; #819 cubre el HEAD `7e013b394c2efc9244558d211eb47814eba544f7`.


### Cierre de validación del generador — 28-11-2026

- CI #820 (run `46090817810`) pasó en PostgreSQL 16 y 17.6 sobre HEAD `35a495b1ab9a4ef31e7e01ffcfc5e44f8c03831c`.
- Incluye sintaxis JS, contrato Pages, batería automatizada y cadena completa de migraciones/pruebas SQL. La prueba temporal del generador confirma el rechazo de JWT `service_role`.
## 13. Revisión adversarial adicional: estado de organización — 28-11-2026

### Hallazgo

El estado de organización tiene valores `active`, `suspended` y `closed`. La creación de operaciones y algunas rutas (por ejemplo, envío de ofertas logísticas) ya exigían `active`, pero las funciones centrales de lectura/gestión y la aceptación de invitaciones se apoyaban en membresía activa sin comprobar siempre el estado de la organización.

### Corrección

Nueva migración aditiva `20261115110000_enforce_active_organization_operation_access.sql`:
- `can_access_operation`: solo concede acceso por titularidad o participación si la organización correspondiente está activa.
- `can_manage_operation`: requiere organización titular activa y membresía activa.
- `has_operation_role`: exige organización activa, membresía activa, rol aceptado por la misma identidad (`accepted_by`) y L3 compartido; se conserva como helper interno sin EXECUTE para roles cliente.
- `is_org_finance_manager`: requiere organización activa además de membresía/rol financiero.
- `accept_operation_invitation`: comprueba organización activa y membresía antes y después de bloquear operación/participante.

### Criterios de prueba y resultado

- Organización compradora suspendida: no puede leer operación ni aceptar invitación.
- Organización titular suspendida: no puede gestionar la operación ni consultar su resumen financiero.
- El escenario restituye el estado original de la membresía de prueba, sin dejar efectos entre pruebas.
- La batería de contratos valida que el helper conserva accepted_by y L3.
- CI #829, HEAD `aabd80e33d121cca290087e931230758a2579db7`: success en PostgreSQL 16 y 17.6.

### Límites

La prueba demuestra comportamiento de PostgreSQL efímero y contratos del repositorio. No demuestra el comportamiento de Supabase Auth/GoTrue real ni del proyecto remoto, que continúa INACTIVE. No equivale a pentest ni auditoría externa.

### Ampliación — gate central de confianza compartida — 28-11-2026

La revisión detectó que el helper `private.organization_has_trust_level` también alimenta la autorización de confirmaciones y los gates de confianza compartida. La migración nueva incorpora ahí el estado activo de la organización, manteniendo íntegra la comprobación de la última autorización L3, la vigencia de la autoridad y el orden de eventos de revocación. Se prueba el camino positivo con empresa activa/L3 vigente y el negativo tras suspender la empresa. Se añade asimismo la denegación de lectura y aceptación de invitaciones revocadas. CI #839 (PostgreSQL 16 y 17.6) pasó. Los fallos intermedios #833–#838 se investigaron y corrigieron; no son resultados positivos. Supabase remoto sigue INACTIVE.

### Ampliación — evidencia por rol y límites de inventario/Storage — 28-11-2026

El trigger `private.validate_evidence_role` incorpora el estado activo de la organización específica del rol, evitando que un usuario con membresía en otra empresa activa use ese acceso al expediente para cargar fotos como empresa suspendida. El tipo genérico `document` conserva el comportamiento compartido bajo RLS. CI #843 pasó en PostgreSQL 16 y 17.6.

Queda PENDIENTE una decisión funcional: si una empresa suspendida mantiene lectura de inventario o puede registrar movimientos. El helper actual de inventario valida membresía/rol, no el estado de organización; no se altera hasta que esa regla esté definida. También queda pendiente verificar Storage real: no se encontró configuración de buckets/policies `storage.objects` en las migraciones revisadas y Supabase remoto continúa INACTIVE.

### Ampliación — separación de identidad entre participantes — 28-11-2026

El contrato de prueba ya exigía tres identidades diferentes para seller, buyer y carrier, pero la RPC no aplicaba esa condición a cuentas con membresías múltiples. La migración ahora comprueba, tras bloquear la operación, que el usuario no haya aceptado otro rol distinto en el mismo expediente. El bloqueo serializa intentos concurrentes; el reintento del mismo papel sigue siendo idempotente. Prueba negativa incluida. CI #847 pasó en PostgreSQL 16 y 17.6.

### Ampliación — verificación concurrente — 28-11-2026

Se incorporó una prueba de concurrencia multi-sesión: dos aceptaciones simultáneas de roles distintos por la misma identidad, serializadas mediante el bloqueo de la operación. El resultado debe ser exactamente una aceptación y un rechazo por identidad ya vinculada. CI #852 pasó en PostgreSQL 16 y 17.6. La misma batería conserva los ensayos concurrentes de sobre-reserva de inventario y revocación de membresía durante una transición.


### Ampliación de SDD — ciclo de vida del destinatario de notificaciones — 28-11-2026

**Requisito de autorización:** una notificación dirigida a una organización solo puede ser leída por una identidad con membresía activa en esa organización mientras la propia organización mantenga `status='active'`. El acceso general al expediente a través de otra empresa participante no sustituye este control de destinatario. Las notificaciones sin organización destinataria conservan la visibilidad para participantes que superen `can_access_operation`.

**Implementación en rama aislada:** la política `notifications_recipient_select` de `operation_notifications` une `organization_members` con `organizations` y exige ambos estados activos.

**Aceptación:** una identidad miembro de dos empresas, con una de ellas suspendida, no puede leer la notificación de la empresa suspendida y sí puede leer la de su empresa activa. La prueba se ejecuta en el flujo SQL de tres empresas.

**Verificación:** CI #854, run `46099542759`, commit `7b4418baa9086821af722bd9912f2d613b987e52`, success en PostgreSQL 16 y 17.6. Esto valida el esquema y la política en PostgreSQL efímero; no acredita el proyecto Supabase remoto ni Auth/GoTrue real.


### Ampliación SDD — frontera entre metadatos de evidencia y Storage físico — 28-11-2026

**Estado comprobado:** `operation_evidence` almacena metadatos de evidencia. El cliente no puede leer `storage_path`; el trigger valida fotografías por organización y rol. El tipo genérico `document` conserva el flujo de metadatos compartidos sujeto a RLS y acceso al expediente. Los módulos frontend revisados no contienen carga/descarga de archivos ni creación de URL firmadas. No se encontró configuración de bucket/policies `storage.objects` en los artefactos revisados.

**Límite:** no existe evidencia suficiente para afirmar que los archivos físicos se estén almacenando o protegiendo en Supabase Storage. El proyecto remoto está INACTIVE y su configuración efectiva no es verificable.

**Criterios previos a integrar Storage:** bucket privado; políticas separadas de lectura, escritura y borrado con autorización de organización/operación/rol; path generado y validado por servidor; límites de tipo/tamaño y escaneo si corresponde; expiración y revocación de URLs firmadas; pruebas negativas de acceso entre empresas, operación suspendida, invitación revocada y sesión revocada. No crear buckets ni activar servicios en esta fase.


### Límite SDD — generación frente a consumo de notificaciones — 28-11-2026

La base de datos genera avisos operativos mediante triggers y los almacena en `operation_notifications`. La revisión de los módulos público y privado del Centro de Operaciones no encontró consultas ni interfaz de lectura de esa tabla. Tampoco se encontró policy RLS de UPDATE para `read_at`, aunque exista grant de columna; por ello el marcado de lectura no está verificado y debe permanecer denegado por defecto.

**Estado:** generación backend comprobada; bandeja visual, preferencias, agrupación/prioridad y ciclo de lectura pendientes de especificación e integración. La corrección de aislamiento por organización destinataria activa está implementada en la rama y probada en CI #854. No confundir esa corrección con una capa de avisos completa.


### Ampliación SDD — autorización de RPC de inventario entre empresas — 28-11-2026

Las RPC SECURITY DEFINER de inventario no pueden confiar únicamente en RLS de las tablas, porque ejecutan con privilegios del definidor. Las pruebas SQL comprueban expresamente que un manager de una organización distinta no puede usar `record_inventory_movement` ni `reserve_inventory_item` para escribir sobre un artículo ajeno; el resultado esperado es `INVENTORY_FORBIDDEN`.

CI #868, run `46100336630`, commit `bc3f7513788909db6d1daed4c3e1d9cf93bec380`: success en PostgreSQL 16 y 17.6; el log incluye el marcador `CROSS-ORGANIZATION INVENTORY RPC WRITES DENIED: PASS`.

La migración `20261114170000_bind_ceo_membership_to_l3_authority.sql` ya incluye el rol `ceo` en `private.is_inventory_manager`. No se altera el helper ni la decisión aún pendiente sobre empresas suspendidas.


### Ampliación SDD — vista de stock y RLS de tenant

La prueba de aislamiento multiempresa verifica también `public.inventory_stock` bajo `authenticated`: un miembro de otra empresa debe obtener cero filas. La vista está configurada con `security_invoker=true`, por lo que las políticas RLS de las tablas base se aplican al invocador. CI #873, run `46100500960`: success en PostgreSQL 16 y 17.6. Esta comprobación complementa las pruebas de lectura de tablas y denegación de RPC SECURITY DEFINER entre empresas.


### Ampliación SDD — cierre de la matriz de escritura de inventario

La matriz de autorización entre empresas cubre las tres RPC SECURITY DEFINER:
- `record_inventory_movement`: deniega movimientos sobre artículos de otra organización.
- `reserve_inventory_item`: deniega reservas sobre artículos de otra organización.
- `release_inventory_reservation`: deniega liberar/cumplir una reserva de otra organización.

Cada rechazo debe ser `INVENTORY_FORBIDDEN`. La prueba de liberación usa un fixture con ID estable y después lo libera con el propietario para mantener el estado de stock esperado. La vista `inventory_stock` también se comprueba sin filas para un manager de otra empresa. CI #879, run `46100697588`: success en PostgreSQL 16 y 17.6.

Esto no decide ni altera el comportamiento de inventario para empresas suspendidas.
