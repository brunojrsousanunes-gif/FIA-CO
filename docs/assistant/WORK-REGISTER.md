# FIA&CO — registro de trabajo

**Corte inicial:** 2026-11-14.  
Este registro es la cola de trabajo compartida. Verificar cada estado contra GitHub, CI, código y entorno antes de actuar.

## Estados permitidos

- **PENDIENTE:** todavía no iniciado.
- **EN REVISIÓN:** recopilando evidencia, sin cambios destructivos.
- **EN CURSO:** trabajo autorizado en ejecución.
- **BLOQUEADO:** falta una decisión, acceso o requisito imprescindible.
- **VERIFICADO:** resultado comprobado con evidencia identificada.
- **APLAZADO:** decisión consciente de no priorizar ahora.
- **CERRADO:** trabajo terminado y verificado; incluir evidencia.

No marcar como VERIFICADO por haber editado un archivo o creado un commit.

## Cola de trabajo

| ID | Prioridad | Trabajo | Estado al corte | Condición para cerrar |
|---|---|---|---|---|
| W-001 | Alta | Comparar PR #184 con #185 y detectar contenido exclusivo útil | PENDIENTE | Comparación de commits y archivos; clasificación y decisión presentada antes de cerrar/retirar nada |
| W-002 | Alta | Verificar CI de los cambios de seguridad y aislamiento multiempresa integrados en #185 | VERIFICADO | Run 43602202278 completado con éxito en PostgreSQL 16 y 17.6 para el commit 7a923d713a1f2d8cf6f4ae54fd5deae8910573d3; incluye la batería automática y la cadena completa de migraciones/prueba de inventario en CI; no ejecutó migraciones en Supabase remoto |
| W-003 | Alta | Probar el flujo con tres identidades y organizaciones separadas | PENDIENTE | Evidencia de pruebas aisladas, datos sintéticos, permisos permitidos y denegaciones |
| W-004 | Media | Revisar PR #127 y protección de búsquedas/memoria sensibles | PENDIENTE | Inspección de diff, dependencias, pruebas y valor exclusivo; conservar lo útil |
| W-005 | Media | Auditar documentos legales, contratos y activos comerciales para catalogarlos | PENDIENTE | Inventario con estado y referencias; ninguna eliminación por defecto |
| W-006 | Media | Reconciliar la matriz de consolidación histórica con #185 | PENDIENTE | Actualización trazable que preserve el historial de #184 y refleje el estado actual |
| W-007 | Alta antes de piloto real | Revisar Supabase remoto en modo lectura y planificar cualquier migración por separado | PENDIENTE | Comparación de esquema y migraciones; plan reversible; autorización específica antes de escribir |
| W-008 | Media | Verificar la arquitectura de recuperación y distinguir módulos demo de capacidades integradas | PENDIENTE | Mapa de imports, llamadas reales, pruebas y límites de producto documentados |
| W-009 | Media | Crear navegación maestra y comprobar enlaces de continuidad documental | VERIFICADO | README, mapa maestro, catálogo, traspaso y registros revisados; 98 documentos Markdown de docs y 135 enlaces del mapa comprobados contra el árbol; cero documentos sin clasificar y cero enlaces rotos |


| W-010 | Alta | Implementar colaboración solo-first sin cuenta, evidencias privadas y panel de propietario | EN CURSO | PR #196; último commit funcional accef703; CI 47453436242 verde en PostgreSQL 16/17.6 y run documental 47453654966 verde. Falta sincronizar con #192, Deno check/lockfile, Supabase CLI y E2E local autorizado |
| W-019 | Alta | Diseñar límites de abuso globales para los endpoints de invitados | PENDIENTE | Revisar limitación por sesión/invitación/endpoint con PostgreSQL; no introducir Redis/Upstash ni confiar en cabeceras IP sin verificar |
| W-020 | Media | Definir cuota total y retención de evidencias por operación | PENDIENTE | Requiere política de negocio; no fijar límites ni borrar evidencias completas sin decisión y trazabilidad |
| W-016 | Alta | Limpiar reservas de cargas de invitado abandonadas sin borrar evidencias completas | VERIFICADO | PR #196; TTL 1 h, bloqueo/lease de 5 min, limpieza Storage antes del registro; pruebas SQL/contrato y CI 47453436242 verde en PostgreSQL 16/17.6 |
| W-017 | Media | Añadir limpieza periódica para operaciones sin actividad posterior | PENDIENTE | Diseñar un disparador sin servicio de pago; hoy la limpieza es oportunista al consultar o subir con una sesión válida |
| W-018 | Alta | Cerrar carrera de autorización al crear borradores tripartitos durante revocación de membresía | VERIFICADO | PR #192 HEAD 1323b722; revalidación y bloqueo de empresas/membresía después del bloqueo idempotente; prueba concurrente y CI 47453033994 verde en PostgreSQL 16/17.6 |
| W-011 | Alta | Validar la Edge Function y el flujo de invitados en entorno Supabase local | PENDIENTE | Deno check, deno.lock, pruebas de redención/reanudación/revocación/carga y permisos; sin tocar el proyecto remoto |
| W-012 | Alta antes de piloto | Probar el flujo con tres identidades y organizaciones independientes | PENDIENTE | Evidencia de permisos permitidos/denegados, invitaciones, confirmaciones, evidencias y revocación |
| W-013 | Media | Completar avisos inteligentes configurables por empresa/usuario | PENDIENTE | Inspeccionar módulos existentes antes de ampliar; reglas deterministas, avisos informativos y no intrusivos |
| W-014 | Media | Integrar búsqueda federada de empresas, proveedores y productos públicos | PENDIENTE | Búsqueda pública separada de solicitudes comerciales autorizadas; conectores y límites de coste documentados |
| W-015 | Media | Implementar la IA secundaria como escudo entre IA local e Internet | PENDIENTE | Política determinista, permisos, filtrado de datos y trazabilidad; no conectar servicios externos sin autorización |

### W-010 — Implementación solo-first y colaboración temporal

- Prioridad: Alta.
- Estado: EN CURSO.
- Objetivo: permitir que una empresa cree una operación y colabore con terceros sin exigirles una cuenta FIA&CO.
- Alcance incorporado en la PR #196:
  - RPC y migración para borradores solo-first, invitaciones, sesiones, eventos y evidencias de invitados.
  - Edge Function `guest-collaboration`.
  - Bucket privado de evidencias, carga mediada por servidor, límites por archivo/sesión, validación de firma y SHA-256.
  - Página pública de invitado y panel privado del propietario.
  - Reanudación de sesión con enlace original + PIN, rotando el token anterior; token solo en memoria del navegador.
- Archivos principales:
  - `supabase/migrations/20261203120000_solo_first_guest_collaboration.sql`
  - `supabase/functions/guest-collaboration/index.ts`
  - `supabase/functions/guest-collaboration/README.md`
  - `frontend/guest-collaboration.html`, `frontend/js/guest-collaboration.js`, `frontend/css/guest-collaboration.css`
  - `frontend/operation-center-private.html`, `frontend/js/operation-center-private.js`, `frontend/css/operation-center-private.css`
  - `tests/guest-collaboration-edge-contract.test.mjs`
  - `tests/guest-collaboration-page.test.mjs`
  - `tests/solo-first-owner-ui.test.mjs`
- Commit / PR: último commit funcional `accef7038b9bb31e8a95495b794ce87ec94ae0dc` / [PR #196](https://github.com/brunojrsousanunes-gif/FIA-CO/pull/196), abierta y en borrador, apilada sobre #192; después hubo actualizaciones documentales. La rama está 4 commits detrás del HEAD actual de #192 y requiere sincronización antes de cerrar.
- Pruebas: GitHub Actions [47453436242](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/47453436242), success en PostgreSQL 16 y 17.6; incluye SQL de limpieza de reservas abandonadas y contrato de Edge. No ejecuta Deno check ni HTTP E2E.
- Riesgos y pendientes: no hay Deno CLI, Supabase CLI ni `deno.lock`; no se ha hecho type-check de Edge Function ni prueba de integración local; no se ha aplicado migración ni desplegado función en Supabase remoto; antivirus, eliminación EXIF, retención/cuota global y notificaciones quedan pendientes.
- Seguridad de evidencias: los archivos quedan `pending_scan` y `not_processed`; no afirmar que están limpios ni que se ha eliminado EXIF.
- Siguiente paso: preparar entorno Deno/Supabase local y verificar la Edge Function sin usar credenciales ni modificar el proyecto remoto.

## Reglas de ejecución

1. Resolver primero tareas de alta prioridad y dependencias.
2. Antes de cada tarea, comprobar que no se haya completado ya por otro commit o PR.
3. Identificar qué se conserva, qué se modifica y qué no se toca.
4. No abrir tareas de pago si existe una alternativa segura sin coste.
5. No hacer varias acciones de riesgo en una sola autorización ambigua.
6. Para cambios destructivos, presentar antes el identificador de PR/archivo y un resumen de una frase; esperar autorización individual.
7. Al cerrar una tarea, registrar commit SHA, PR, archivos, pruebas y resultado.
8. Si falla una prueba, investigar causa raíz y dejar constancia del fallo y su corrección.
9. Si la tarea se aplaza, conservar su contexto y motivo; no borrar su documentación.

## Plantilla de tarea

```markdown
### W-XXX — Título

- Prioridad:
- Estado:
- Objetivo:
- Alcance autorizado:
- No tocar:
- Dependencias:
- Evidencia inicial:
- Cambios realizados:
- Pruebas y resultado:
- Commit / PR:
- Riesgos residuales:
- Siguiente paso:
```


## Actualización — 2026-12-11: organización del repositorio

### W-021 — Inventario y mapa actualizado del repositorio
- Prioridad: Alta.
- Estado: EN CURSO.
- Objetivo: dejar dentro del repositorio un inventario verificable, un mapa del flujo empresarial y un registro de posibles limpiezas.
- Alcance: documentación en rama aislada; sin cambios de código funcional, producción ni bases remotas.
- Evidencia: comparación `main...work/fia-co-business-access-tripartite-integration` = 446 ahead / 3 behind; HEAD `e82b486c5909c4d55812d7fbd118ac31d7d9c4e8`.
- Archivos creados: `REPOSITORY-INVENTORY-2026-12-11.md`, `ARCHITECTURE-AND-FLOW-MAP.md`, `CLEANUP-CANDIDATES.md`.
- Siguiente paso: revisar el árbol completo, dependencias, pruebas, PR y despliegues; ampliar el inventario con evidencias.

### W-022 — Reconciliar arquitectura de las dos superficies Supabase
- Prioridad: Alta.
- Estado: EN REVISIÓN.
- Objetivo: documentar el papel de cada proyecto y el intercambio seguro sin fusionarlos.
- Evidencia inicial: el Centro básico usa en su código `etttredbkbcgqwciipls`; el Centro privado importa configuración versionada con `fsqekjbjmewzdozwvqgt` y llama a la Edge Function de invitados en ese proyecto.
- Pendiente: verificar variables privadas de Cloudflare, destino efectivo de cada despliegue y autoridad de cada dato.
- Prohibido: cambiar URLs, migrar datos o unificar proyectos sin decisión técnica y autorización específicas.

### W-023 — Consolidar el flujo alta a cierre
- Prioridad: Crítica.
- Estado: EN REVISIÓN.
- Objetivo: verificar el recorrido completo desde alta y aprobación CEO hasta expediente tripartito, entrega, incidencias y cierre.
- Criterio de cierre: pruebas integradas con identidades y organizaciones distintas, incluyendo permisos negativos, revocaciones, idempotencia y evidencia.
- No declarar operativo por CI PostgreSQL o simulación aislada.


 
## Actualización — 2026-12-11: prioridad de implementación funcional

### W-024 — Verificar destino real de la web y Supabase
- Prioridad: Crítica.
- Estado: VERIFICADO para producción; preview y configuración interna Cloudflare pendientes.
- Comprobado: el JS público servido por `fia-co.pages.dev` apunta a ET (`etttredbkbcgqwciipls`), y `main` contiene la misma URL y CSP ET en el archivo fuente del Centro privado. No cambiar URL ni clave de producción.
- Comprobado: el proyecto ET tiene 1 usuario Auth, autoridad CEO y perfil admin; cero organizaciones, membresías, solicitudes y operaciones. Tiene los RPC nuevos de alta, revisión CEO y operación.
- Pendiente: verificar destino público de preview y consultar el comando/directorio/variables de Cloudflare. No se dispone de acceso privado a esa configuración.
- Discrepancia: el Centro privado responde en la publicación, aunque no está en la allowlist del constructor público de main ni de integración. Determinar cómo se está construyendo/publicando antes de cambiar la allowlist.
- No tocar: variables, secretos, configuración de producción o datos remotos.

### W-025 — Reconciliar ramas funcionales sin duplicar implementaciones
- Prioridad: Alta.
- Estado: EN REVISIÓN.
- Evidencia: integración e82... y foundation 470... están divergidas (446 commits exclusivos de integración y 129 de foundation). PR #195 está dirty contra main. PR #200 está basada en foundation/e2e y su migración de creación sintética tiene el mismo SHA de contenido que la migración ya presente en integración, con otro nombre/versión. PR #212 propone un segundo modelo de autoridad CEO/guardas de administrador, mientras integración ya tiene ese ámbito en las migraciones 10120000 y 10150000.
- Criterio de cierre: matriz por archivo/función que identifique contenido exclusivo, equivalente, duplicado y conflicto; propuesta de consolidación sin fusiones automáticas.
- No fusionar, cherry-pick ni borrar ramas durante esta revisión.

### W-026 — Prueba conectada del recorrido empresarial
- Prioridad: Crítica.
- Estado: BLOQUEADO hasta confirmar entorno de destino y autorización de pruebas.
- Evidencia: el ensayo SQL `tests/registration-to-closure-postgres-integration.sql` se ejecutó en CI #1271 / run 48888487322 y pasó en PostgreSQL 16 y 17.6. El workflow aplica la cadena completa de migraciones y ejecuta explícitamente el ensayo.
- Pendiente: navegador contra la web publicada, Auth real de prueba, RPC/REST del proyecto Supabase correcto, aprobación CEO controlada, tres identidades de prueba, incidencias y cierre.
- Criterio de cierre: recorrido completo conectado con datos sintéticos, denegaciones comprobadas, limpieza de datos de prueba autorizada y evidencia reproducible.
- No usar cuentas ni datos reales de empresas sin aprobación.


### W-027 — Alinear CSP de la ruta pública de colaboración con el destino de compilación
- Prioridad: Alta.
- Estado: EN CURSO.
- Alcance corregido: solo `guest-collaboration.html`, que sí está en la allowlist de integración. No afirmar que esta PR corrige el Centro privado.
- Evidencia: la CSP de colaboración en integración está fija a ET, mientras que la configuración de prueba versionada es FSQ. La CSP debe coincidir con el destino que el build haya seleccionado.
- Cambio: PR #220, rama `fix/supabase-build-csp-target-alignment`. Se corrigió el test que inicialmente intentaba leer el Centro privado, ausente de la allowlist de ese constructor.
- CI: run #1275 / 48890598716 falló por un error del test al extraer el atributo CSP (el apóstrofo de `'self'` truncaba el valor); el parser se corrigió. Nueva ejecución #1277 / 48890819032 en curso.
- Límites: no cambia variables Cloudflare, secretos, Supabase remoto ni producción. PR draft, no fusionada.
- Criterio de cierre: CI success, revisión del diff y artefactos generados con CSP coincidente para ET y FSQ.

### W-028 — Llevar el nuevo flujo empresarial del branch de integración a la web publicada
- Prioridad: Crítica.
- Estado: PENDIENTE de validar publicación y resolver discrepancia de build.
- Evidencia: el JavaScript servido por la web utiliza `pilot_access_requests / request_pilot_access`; el JavaScript de main contiene ese flujo antiguo y no llama a `request_business_registration`. La rama de integración sí incorpora alta empresarial real, cola CEO y revisión manual; el proyecto ET ya tiene esos RPC.
- Objetivo: publicar la interfaz nueva en un preview aislado, probarla contra el proyecto de pruebas y solo después preparar el paso a producción.
- Dependencias: aclarar por qué la ruta privada existe en Cloudflare pero no está en la allowlist; confirmar destino FSQ en preview; corregir CSP; pruebas Auth/RPC/browser.
- No tocar: main, producción, variables de Cloudflare o Supabase remoto sin autorización específica.
- Criterio de cierre: preview con versión exacta identificada, conexión FSQ comprobada y recorrido alta → aprobación CEO → operación verificado con datos sintéticos.
