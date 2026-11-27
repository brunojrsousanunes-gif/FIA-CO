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
- Riesgo: vocabulario de roles de aplicación (`OWNER/ADMIN/OPERATOR/VIEWER`) distinto del modelo SQL (`member/manager/admin/ceo`).
- Decisión pendiente: matriz canónica de roles/capacidades y ubicación de la autoridad. No crear tablas nuevas antes de mapear tablas, funciones, políticas y consumidores existentes.

### B. Operaciones y estados
- Código #192: `core/operations/operation-engine.mjs`, Centro de Operaciones frontend y RPC SQL.
- Estados JS observados: `DRAFT`, `AWAITING_ACCEPTANCE`, `CONDITIONED`, `IN_PROGRESS`, `DELIVERED`, `ACCEPTED`, `READY_FOR_RELEASE`, `RELEASE_REQUESTED`, `DISPUTED`, `CLOSED`, `CANCELLED`.
- Estados SQL observados en funciones: `draft`, `invited`, `accepted`, `in_transit`, `delivered`, `completed`, `disputed`, `cancelled`.
- Decisión pendiente: contrato canónico y mapeo de transición por actor/rol, incluyendo estados sin equivalente directo. No asumir equivalencia nominal.

### C. Auditoría, idempotencia y concurrencia
- Código SQL: `operation_audit_events`, funciones `append_operation_audit` y RPC de creación/aceptación/transición/reserva/ofertas.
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
- ¿Cómo mapear los estados JS ampliados a los estados SQL más reducidos sin perder pasos de confirmación, liberación y disputa?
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
