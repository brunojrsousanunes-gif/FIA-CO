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
- No existe CI de integración conjunta en el estado actual. Los runs individuales del 18-11 no sustituyen esa prueba.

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
- work/fia-co-foundation-2026-11-28 existe y está en da5c46c217f59663949be7acef944c6114b237c5: 15 commits por delante y 0 por detrás de main. La comparación enumera únicamente siete documentos modificados/añadidos; no hay cambios de código funcional en esos 15 commits.
- PR #192: abierta, no borrador, HEAD 0962ba6102ce341ef323d3c7a886d8ef82cbe000, 39 archivos, sin fusionar. CI 44336484863: success en el commit exacto.
- PR #194: abierta, borrador, HEAD a68f2778f9844d1c20ccb008c993d8e07ab66318, 19 archivos, sin fusionar. CI 44338301228: success en el commit exacto.
- La rama de trabajo no tiene runs de Actions ni estados de commit asociados a su HEAD. Los dos CI anteriores son individuales; no validan la integración conjunta.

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

Estado W-019: EN CURSO. La inspección documental y el inventario de PR están avanzados; la integración aislada, la corrección de 150700, el CI conjunto y la auditoría independiente siguen pendientes.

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

- En frontend/js/operation-center.js, logoutBackend limpia la sesión local y lanza la revocación remota con fetch(...).catch(...) sin esperar ni comprobar la respuesta. La corrección de logout de operation-center-private.js no cubre esta segunda ruta. W-017 permanece abierto; corregir la confirmación remota y añadir prueba automatizada antes de considerar resuelto el cierre de sesión de ambos centros.
- core/recovery/operation-backup.mjs calcula SHA-256 sin clave sobre el propio contenido del backup. Detecta corrupción accidental si el digest se conserva aparte, pero no autentica el origen ni impide que alguien modifique contenido y recalcule el digest. No presentarlo como backup autenticado, cifrado o restauración probada.
- PR #194 añade document-requirements.mjs como selector puro de requisitos, con permiso/validación/persistencia explícitamente falsos. No añade un test dedicado para ese módulo en su diff; añadir cobertura antes de integrarlo.

### Resultado de esta fase

- Contratos de identidad/permisos y separación de estados quedan definidos sin inventar equivalencias ni crear tablas duplicadas.
- Siguen pendientes la corrección de logout en la segunda ruta, el test de requisitos documentales, el BEGIN/COMMIT de 150700, la integración de las dos PR, el CI conjunto y la auditoría independiente.
- W-019 permanece EN CURSO. Ningún cambio de producción, merge o escritura en Supabase remoto está autorizado por esta tarea.
