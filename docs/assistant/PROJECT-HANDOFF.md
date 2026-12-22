# FIA&CO — actualización de continuidad y organización

## Prioridad de producto y estado real — 2026-12-11

> Esta sección prevalece sobre las notas históricas. El objetivo principal es implementar y poner en funcionamiento la web; la organización documental solo sirve de apoyo.

### Objetivo operativo
Entregar una web que permita:
1. Crear cuenta e iniciar sesión.
2. Solicitar el alta de una empresa.
3. Esperar aprobación manual del CEO de FIA&CO.
4. Activar la empresa con participación básica, sin conceder administración automáticamente.
5. Crear un expediente entre vendedor, transportista y comprador.
6. Obtener aceptación independiente de las tres empresas.
7. Gestionar seguimiento, confirmaciones, entrega, incidencias y cierre con historial auditable.

### COMPROBADO en código y pruebas aisladas
- En la rama de integración `work/fia-co-business-access-tripartite-integration`, HEAD `e82b486c5909c4d55812d7fbd118ac31d7d9c4e8`, existe formulario de registro/login y alta empresarial en `frontend/operation-center-private.html`.
- `frontend/js/operation-center-private.js` llama a los RPC de solicitud y revisión de alta, consulta la cola CEO y crea operaciones empresariales mediante `create_operation_draft`.
- La migración `20261210120000_ceo_authority_manual_business_registration.sql` implementa solicitud, revisión manual CEO, creación de organización y participación básica. La misma migración incluye el modelo de autoridad de plataforma y los RPC de autorización de administrador.
- La migración `20261210130000_create_synthetic_three_party_operation_draft.sql` crea un expediente tripartito sintético separado de la creación de operaciones reales.
- Existe el ensayo SQL `tests/registration-to-closure-postgres-integration.sql`: recorre tres altas, aprobación CEO, nombramientos, expediente, aceptación por tres identidades, incidencia bloqueante, resolución, confirmaciones, entrega y cierre.
- La ejecución GitHub Actions #1271, run [48888487322](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/48888487322), terminó en **success** en PostgreSQL 16 y 17.6. El workflow aplica la cadena completa de migraciones y ejecuta explícitamente ese ensayo SQL, además de las pruebas de registro, inventario, tres empresas, colaboración y consistencia financiera.
- La prueba #1271 está asociada al HEAD documental de la PR #219, cuya base es el HEAD e82... de la rama de integración. La PR #219 es documental; su CI valida el código heredado de esa base, no un despliegue.

### COMPROBACIÓN REMOTA DE SUPABASE — SOLO LECTURA — 2026-12-11

Se consultaron los dos proyectos directamente, sin ejecutar escrituras:

| Proyecto | Nombre y estado | Usuarios / autoridad CEO | Empresas y operaciones |
|---|---|---|---|
| `etttredbkbcgqwciipls` | `FIA-CO`, `ACTIVE_HEALTHY`, PostgreSQL 17.6 | 1 usuario Auth, 1 autoridad de plataforma y 1 perfil admin | 0 organizaciones, 0 membresías activas, 0 solicitudes y 0 operaciones |
| `fsqekjbjmewzdozwvqgt` | `FIA-CO-TEST`, `ACTIVE_HEALTHY`, PostgreSQL 17.12 | 0 usuarios Auth, 0 autoridades CEO y 0 perfiles admin | 6 organizaciones sintéticas, 0 membresías activas, 0 solicitudes y 0 operaciones |

- Los dos proyectos registran las migraciones del núcleo, alta empresarial, autoridad CEO, operaciones tripartitas, inventario y colaboración. La tabla `business_registration_requests` existe en ambos.
- Todas las tablas del esquema público devueltas por el listado tienen RLS activado.
- En ambos proyectos existen los RPC de alta, revisión CEO, creación de operación, aceptación y transición. La consulta de privilegios confirmó ejecución para `authenticated` y no para `anon`.
- No aparece ninguna Edge Function desplegada en ninguno de los dos proyectos. Por tanto, la colaboración por enlace/PIN y sus cargas no están operativas todavía.
- El proyecto FIA-CO (ET...) ya tiene autoridad CEO registrada, pero todavía no tiene ninguna empresa. Es el candidato coherente para el alta real inicial.
- FIA-CO-TEST (FSQ...) contiene las seis empresas sintéticas, pero no tiene usuario ni autoridad CEO. Debe mantenerse como entorno de prueba.
- **Hallazgo de conexión:** el Centro privado tiene CSP fija para FSQ, mientras que la página de colaboración tiene CSP fija para ET. Ambas páginas importan la configuración Supabase generada por entorno. El build generaba la URL correcta, pero no alineaba la CSP.
- PR #220 prepara una corrección para generar ambas CSP con el origen exacto del proyecto elegido en cada compilación. No está fusionada ni desplegada.

### Verificación de la publicación actual — 2026-12-11

- **COMPROBADO:** el recurso público servido por Cloudflare `https://fia-co.pages.dev/js/supabase-public-config.js` declara el proyecto `etttredbkbcgqwciipls` (FIA-CO), no el proyecto de pruebas FSQ. La clave servida tiene prefijo `sb_publishable_`; es una clave pública de cliente, no una clave secreta.
- **COMPROBADO:** `main` contiene la misma URL ET en `frontend/js/supabase-public-config.js` y la CSP del archivo fuente `frontend/operation-center-private.html` permite ET.
- **COMPROBADO:** la ruta pública del Centro privado responde y su JavaScript servido usa el flujo antiguo `pilot_access_requests / request_pilot_access`. El JavaScript de `main` también contiene ese flujo antiguo y no contiene `request_business_registration`.
- **COMPROBADO:** la rama de integración e82... contiene el cliente nuevo de alta empresarial (`request_business_registration`, revisión CEO y cola de solicitudes). El proyecto ET ya tiene esos RPC y tablas aplicados, pero la interfaz publicada todavía no los consume.
- **COMPROBADO:** ET tiene 1 usuario Auth, 1 autoridad CEO y 1 perfil admin; 0 organizaciones, 0 membresías activas, 0 solicitudes piloto, 0 solicitudes de alta empresarial y 0 operaciones. No hay empresas u operaciones reales creadas.
- **COMPROBADO:** los RPC de alta empresarial, revisión CEO y creación de operaciones existen en ET y permiten ejecución a `authenticated`, no a `anon`.
- **PENDIENTE:** confirmar la CSP exacta del HTML recibido por el navegador. El archivo fuente de `main` permite ET, pero no se obtuvo la cabecera/meta del HTML publicado de forma independiente.
- **PENDIENTE:** consultar las variables y el comando/directorio de compilación de Cloudflare. No hay acceso disponible a la configuración privada. El recurso público demuestra el destino efectivo ET, pero no revela cómo se configuró.
- **DISCREPANCIA:** la ruta del Centro privado existe en la publicación actual, pero `operation-center-private.html` no aparece en la allowlist del constructor público de `main` ni de integración. La publicación real no coincide completamente con lo que ese constructor produciría. No cambiar el allowlist ni el build hasta aclarar el método de publicación.
- **PENDIENTE:** la URL pública `guest-collaboration.html` no devolvió la página de colaboración en la comprobación; devolvió contenido de portada. La rama de integración sí la incluye en su allowlist.
- **PENDIENTE:** no se listó ninguna Edge Function desplegada en ET ni FSQ; la colaboración externa por enlace/PIN no está operativa.
- **NO HACER:** no cambiar la URL ni la clave de producción ET. No copiar FSQ a producción ni desplegar la rama de integración sin superar pruebas y revisión.

### PENDIENTE para poder decir que la web funciona
- Probar Auth, alta real de empresa, aprobación CEO y expediente desde la web publicada, usando un plan de prueba controlado y sin crear datos en producción sin autorización.
- Verificar la CSP efectiva del HTML servido y el destino del preview de integración.
- Actualizar la interfaz de producción desde la rama validada para que use el alta empresarial y las funciones nuevas; hoy la interfaz publicada sigue siendo anterior.
- Desplegar y validar la Edge Function y Storage cuando se habilite colaboración por invitación; antivirus y saneado de metadatos siguen pendientes.
- No presentar el ensayo PostgreSQL como piloto real ni como prueba de funcionamiento conectado.

### Riesgo de consolidación detectado
- La rama de integración e82... y la rama `work/fia-co-foundation-2026-11-28` están divergidas: la comparación devuelve 446 commits exclusivos de integración y 129 exclusivos de foundation.
- PR #195 está abierta como borrador, apunta a `main` y GitHub la marca `mergeable=false / dirty`.
- PR #200 está apilada sobre la rama foundation y su migración de expediente sintético es byte a byte idéntica a la migración ya presente en integración, aunque usa otro nombre de archivo/versión.
- PR #212 está apilada sobre #200 y propone otra implementación de autoridad CEO/guardas de administrador. Integración ya contiene ese ámbito mediante las migraciones `20261210120000_ceo_authority_manual_business_registration.sql` y `20261210150000_guard_admin_role_assignments.sql`, con un modelo distinto.
- Por tanto, no fusionar ni copiar #195, #200 o #212 directamente sobre integración. Primero comparar cambios funcionales exclusivos y resolver divergencias sin duplicar RPC, políticas, triggers ni migraciones.

### Siguiente ejecución
1. Confirmar cuál de los dos proyectos Supabase es el destino autorizado del Centro privado y qué variables usa Cloudflare, en modo lectura.
2. Comparar el esquema remoto con todas las migraciones de la rama, sin aplicar cambios.
3. Preparar una validación de despliegue reversible y una prueba HTTP/browser del alta, aprobación CEO y expediente.
4. Resolver los bloqueos encontrados en una rama de desarrollo basada en la rama correcta.
5. No tocar producción ni aplicar migraciones remotas sin autorización expresa y específica.

---

## Corte vigente — 2026-12-11
## Corte vigente — 2026-12-11

> Esta sección prevalece sobre las notas históricas que siguen debajo. No elimina el historial; indica el estado de la revisión actual.

### Referencia Git comprobada
- Rama de integración inspeccionada: `work/fia-co-business-access-tripartite-integration`.
- HEAD: `e82b486c5909c4d55812d7fbd118ac31d7d9c4e8`.
- Comparación con `main`: 446 commits por delante y 3 por detrás.
- Los 446 commits exclusivos no equivalen a 446 funcionalidades. Incluyen tests, fixes, seguridad, documentación, interfaz e infraestructura.
- Rama documental de esta actualización: `docs/fia-co-repository-governance`, creada desde el HEAD anterior. Cambios documentales aislados; no modifica el código de producto.

### Documentación maestra añadida
- [Inventario del repositorio](REPOSITORY-INVENTORY-2026-12-11.md).
- [Mapa de arquitectura y flujo empresarial](ARCHITECTURE-AND-FLOW-MAP.md).
- [Registro de candidatos de limpieza](CLEANUP-CANDIDATES.md).
- [Mapa maestro actualizado](PROJECT-MAP.md).

### Decisiones de arquitectura que deben respetarse
- La primera alta de empresa requiere revisión manual y aprobación del CEO.
- Los permisos de administrador solo se conceden con autorización expresa del CEO.
- Las invitaciones externas permanecen separadas; son para expansión posterior y no sustituyen el alta fundacional.
- Los proyectos Supabase observados en el código no se deben unificar por comodidad. Primero debe definirse y probarse el contrato de intercambio mínimo, autenticado, autorizado, revocable y auditable.
- El núcleo prioritario es el flujo completo alta → aprobación → participación → expediente tripartito → seguimiento → entrega → incidencias → cierre.
- IA, marketplace, verticales y automatizaciones ampliadas no deben bloquear la primera versión operativa.

### Límites del corte
- No se ha modificado `main`, producción, datos remotos ni configuración privada de Cloudflare.
- No se han aplicado migraciones ni desplegado Edge Functions.
- No se han borrado archivos, ramas, commits o PR.
- El inventario es parcial: quedan por recorrer dependencias de todo el repositorio, documentos legales/comerciales uno por uno, todas las PR y la configuración real de despliegue.

### Próximo paso
Continuar la auditoría por fases descritas en el inventario. Registrar cada hallazgo en la matriz de limpieza y el registro de trabajo. Ningún candidato pasa a retirada sin evidencia y autorización expresa.

---


## Actualización de seguridad y continuidad — 2026-12-05

> Este es el corte operativo vigente. Las notas fechadas más abajo se conservan como historial y no deben prevalecer sobre esta actualización.

### Estado comprobado de GitHub

- **PR #192:** abierta, sin fusionar. Rama `feat/operation-center-supabase-three-party-pilot`, HEAD `1323b7224938a67c48bcb2852b456aae856d342f`.
- **CI PR #192:** run [47453033994](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/47453033994), correcto en PostgreSQL 16 y 17.6.
- **PR #196:** abierta como borrador, sin fusionar. Rama `feat/solo-first-collaboration-foundation`, último commit funcional `accef7038b9bb31e8a95495b794ce87ec94ae0dc`; después hubo solo actualizaciones documentales. Verificar el HEAD vigente en GitHub antes de actuar. Base `feat/operation-center-supabase-three-party-pilot`.
- **CI PR #196:** run [47453436242](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/47453436242), correcto en PostgreSQL 16 y 17.6 para los cambios funcionales; run [47453654966](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/47453654966), correcto en ambos motores tras las actualizaciones documentales.
- **Sincronización pendiente:** #196 está 4 commits por detrás del HEAD actual de #192; su CI verde corresponde a su HEAD anterior a esa sincronización. No afirmar que ambas ramas están alineadas ni fusionarlas.

### Correcciones recientes

- **Creación de operaciones:** `create_operation_draft` vuelve a comprobar, después del bloqueo de idempotencia, que las tres empresas siguen activas y que el creador conserva su membresía activa en la empresa propietaria. La prueba concurrente revoca esa membresía mientras la creación espera y comprueba que la operación se rechaza.
- **Cargas abandonadas de invitados:** reservas `uploading` con más de una hora pueden reclamarse bajo bloqueo y limpiarse mediante Storage; el registro se elimina después de confirmar que el objeto ya no existe. Las reclamaciones tienen una espera de cinco minutos para permitir reintentos.
- La limpieza se activa de forma oportunista en consultas válidas de invitado y antes de nuevas cargas, limitada a la operación de esa sesión. **No existe todavía un proceso periódico**: una operación sin más actividad puede conservar una reserva abandonada hasta la siguiente visita.
- Las pruebas de ambas correcciones pasan en PostgreSQL 16 y 17.6. No equivalen a una prueba HTTP real de Edge Function.

### Supabase remoto y límites

- Proyecto `etttredbkbcgqwciipls`: última comprobación documentada `ACTIVE_HEALTHY`; las migraciones de #192 y #196 siguen pendientes.
- No se ha desplegado la Edge Function, creado el bucket remoto ni escrito datos de producción.
- El entorno de trabajo no tiene Supabase CLI ni Deno. Siguen pendientes la verificación oficial de migraciones con Supabase CLI, `deno.lock`, `deno check` y la integración local real de la Edge Function.
- Siguen pendientes: limpieza periódica de operaciones inactivas, cuota total y retención, rate limiting global, antivirus y saneado de metadatos. Las descargas de evidencias continúan bloqueadas hasta que exista análisis y saneado reales.

### Límites de actuación

No fusionar PR, no aplicar migraciones remotas, no desplegar funciones, no crear buckets ni configurar secretos sin autorización expresa.

---

## Actualización de seguridad — 2026-12-04

- HEAD de #196: `a393fdccf34c4b2450f7486ba5642731e9a3a906`; PR abierta como borrador, base `feat/operation-center-supabase-three-party-pilot`; no fusionada.
- Corrección incorporada: `list_guest_evidence` solo emite enlace de descarga cuando `scan_status=clean` y `metadata_status=stripped`. La interfaz también aplica esa condición. Mientras no exista el análisis y saneado reales, los archivos no reciben enlaces de descarga.
- Helper y pruebas añadidos: `supabase/functions/guest-collaboration/evidence-access.mjs` y `tests/guest-evidence-access.test.mjs`; incluidos en `scripts/run-mvp-tests.sh`.
- CI del HEAD: [run 47338653237](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/47338653237), completado con éxito en PostgreSQL 16 y 17.6.
- Auditoría remota de solo lectura: Supabase `etttredbkbcgqwciipls` está `ACTIVE_HEALTHY`, pero aún no contiene las tablas de invitados, el bucket `operation-guest-evidence` ni la Edge Function. La migración de colaboración no está aplicada ni desplegada.
- Pendientes de seguridad: análisis antivirus aislado, saneado de imágenes/PDF, cuota global y reserva atómica de cargas, límites de abuso/rate limiting, limpieza/retención, pruebas de integración Deno/Supabase y verificación de permisos extremo a extremo.
- No se ha modificado Supabase remoto, no se ha desplegado, no se ha fusionado #196 ni se han activado servicios de pago.

---

## Actualización de continuidad — 2026-12-03

> Esta actualización prevalece sobre el corte histórico de noviembre que se conserva más abajo. No borra el historial anterior.

### Estado actual de GitHub

- PR activa: [#196 — Solo-first collaboration foundation](https://github.com/brunojrsousanunes-gif/FIA-CO/pull/196).
- Estado: abierta, borrador, sin fusionar.
- Rama: `feat/solo-first-collaboration-foundation`.
- Rama base de la PR: `feat/operation-center-supabase-three-party-pilot`, SHA base `3d3ea423fa3fdceb19aad21fa40c2f45f076db27`; por tanto sigue apilada sobre #192 y no apunta a `main`.
- Último commit de código validado: `09dd5f160d7c7a2d18c3ffe00ddc0c2d5ac28a63`. Después se actualizaron únicamente los documentos de continuidad.
- `main` comprobado: `8ffcd32e836a85b12e35888660bdf4ab750f2555`.

### Colaboración solo-first incorporada en #196

- Creación de borrador con una empresa propietaria y roles externos pendientes.
- Invitaciones temporales con token y PIN HMAC, caducidad máxima de siete días, cinco intentos y control transaccional.
- Sesiones invitadas de 15 minutos, reanudación máxima de cinco veces mediante enlace original + PIN, rotación del token y token solo en memoria del navegador.
- Permisos por papel y separación respecto a tablas de confirmaciones/evidencias ligadas a usuarios de Supabase.
- Revocación por propietario, por cambio de autoridad/membresía y por suspensión de organización.
- Bucket privado y carga de JPEG/PNG/PDF mediada por Edge Function; 10 MB por archivo y cinco archivos por sesión; hash SHA-256 y comprobación de firma inicial.
- La evidencia permanece `pending_scan` y `not_processed`: no hay antivirus ni limpieza EXIF.
- Página pública de invitado y panel privado del propietario; el panel privado no se incorpora a la allowlist pública.
- La invitación no se envía automáticamente por correo o WhatsApp; el propietario copia el enlace y el PIN por separado.

### Verificación comprobada

- GitHub Actions [47092616808](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/47092616808): completado con éxito en PostgreSQL 16 y PostgreSQL 17.6.
- En ambos motores pasaron sintaxis JavaScript, contrato público de Pages, batería automatizada y aplicación de la cadena completa de migraciones/prueba de inventario.
- Cloudflare publicó automáticamente una vista previa de rama para el commit `09dd5f1`: [vista previa de rama](https://feat-solo-first-collaboratio.fia-co.pages.dev). Es una vista previa, no una fusión a `main`.
- La Edge Function no tiene todavía type-check de Deno ni prueba de integración contra un Supabase local.
- No se ha aplicado ninguna migración al proyecto Supabase remoto, no se ha desplegado allí la Edge Function y no se han configurado secretos.

### Pendientes técnicos y límites

- No están instalados Supabase CLI ni Deno en el entorno de trabajo. La migración se añadió como archivo versionado y la cadena se validó con PostgreSQL 16/17.6; falta verificarla con el flujo oficial de Supabase CLI.
- Falta generar `deno.lock` y ejecutar `deno check` con una versión de Deno disponible.
- La Edge Function usa las variables heredadas `SUPABASE_ANON_KEY` y `SUPABASE_SERVICE_ROLE_KEY`; la adaptación al modelo publishable/secret debe resolverse antes del fin de 2026.
- Faltan antivirus, eliminación EXIF, retención y cuota global, limpieza automática de invitaciones expiradas, notificaciones y prueba real con tres empresas.
- No declarar el flujo operativo en producción. La CI valida código/migraciones en PostgreSQL, no la integración desplegada.

### Incidencia de publicación en main — registrar y no repetir

- En una operación de creación de archivo se omitió accidentalmente el parámetro de rama y se creó `frontend/css/guest-collaboration.css` en `main` (commit `82b559`).
- El archivo se eliminó inmediatamente en `main`; el HEAD actual es `8ffcd32e836a85b12e35888660bdf4ab750f2555`, y el archivo ya no existe en esa rama.
- Los dos workflows automáticos de GitHub Pages asociados a esos commits finalizaron correctamente. Por tanto, **sí hubo despliegues automáticos**. El archivo CSS no estaba en `config/pages-public-allowlist.txt` de `main`, por lo que no se incorporó al sitio público; el artefacto solo avanzó su marcador de versión. No se modificó Supabase.
- Para evitar recurrencia: en toda escritura de GitHub indicar y verificar explícitamente `branch="feat/solo-first-collaboration-foundation"`; después comprobar el HEAD de `main` y de la rama de trabajo.

### Documentación requerida no localizada

- En el árbol de esta rama no aparecen `docs/assistant/ESTADO_ACTUAL_DEL_PROYECTO.md` ni `docs/assistant/SDD-FOUNDATION-CONSOLIDATION.md`. No se han sustituido por suposiciones.
- Sí se consultaron `PROJECT-MAP.md`, `DOCUMENTATION-CATALOG.md`, `PROJECT-HANDOFF.md`, `WORK-REGISTER.md`, `DECISION-LOG.md` y las skills de proyecto/seguridad disponibles.

### Siguiente secuencia

1. Confirmar CI del HEAD posterior a la actualización documental.
2. Preparar Deno/Supabase CLI en entorno local y verificar Edge Function, lockfile y migración sin tocar producción.
3. Ejecutar pruebas de integración locales de invitación, PIN, reanudación, revocación, carga y lectura de evidencias.
4. Después continuar con avisos inteligentes, búsqueda federada y escudo de IA secundaria, inspeccionando los módulos existentes para no duplicar.
5. Auditoría global única al finalizar los bloques de implementación.

---

 — traspaso operativo entre asistentes

**Corte:** 14-11-2026.  
**Repositorio:** `brunojrsousanunes-gif/FIA-CO`.  
**Rama de integración:** `integration/fia-co-verified-snapshot-2026-11-14`.  
**PR:** [#185](https://github.com/brunojrsousanunes-gif/FIA-CO/pull/185), abierta como borrador y con base `main`.  
**Importante:** al abrir este documento, consulta GitHub para obtener el HEAD actual. No uses un SHA histórico como si fuera el HEAD vigente.

## 1. Empieza aquí

1. [Mapa maestro](PROJECT-MAP.md): localización de documentación, módulos, base de datos, pruebas y relaciones.
2. [Catálogo documental](DOCUMENTATION-CATALOG.md): jerarquía de fuentes y cómo resolver discrepancias.
3. [README](../../README.md): entrada general del repositorio.
4. [Skill principal](../../skills/fia-co-project/SKILL.md) y [reglas operativas](../../skills/fia-co-project/references/operating-rules.md).
5. [Skill de seguridad](../../skills/fia-co-security-review/SKILL.md) si el cambio afecta seguridad, permisos, privacidad, secretos o integraciones.
6. [Registro de trabajo](WORK-REGISTER.md): tareas, dependencias y condiciones de cierre.

El [registro de decisiones](DECISION-LOG.md) es solo una referencia interna opcional del asistente para recordar límites duraderos. El usuario no tiene que mantenerlo ni consultarlo.

## 2. Objetivo del producto

FIA&CO es una plataforma B2B para coordinar y dejar evidencia de operaciones entre empresas: vendedor, transportista y comprador. Flujo de referencia: acuerdo → preparación → seguimiento → entrega → incidencia (si existe) → revisión → cierre.

El producto gestiona estados, confirmaciones, evidencias, responsabilidades, costes y trazabilidad. No describir FIA&CO como prestamista, entidad financiera, custodio o garante de dinero. Pagos reales y proveedores regulados solo se consideran disponibles cuando exista integración, controles y revisión legal verificables.

## 3. Estado técnico comprobado en el corte

### Repositorio
- La rama de integración corresponde a la PR #185.
- #185 sigue abierta como borrador; no está fusionada.
- `main` se comprobó en SHA `63ec6df05fb5a24fa12a83de5989b617bae3a22d`; verificarlo de nuevo antes de actuar.
- La PR #171 se cerró sin fusionar después de incorporar selectivamente mejoras de seguridad a #185. Su rama se conservó en la última comprobación; no borrarla sin autorización.
- La PR #184 todavía requiere comparación con #185. No cerrarla hasta inspeccionar contenido exclusivo y presentar resultado.

### CI de aplicación
- Workflow más reciente verificado: [43602202278](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/43602202278), completado con éxito en el commit `7a923d713a1f2d8cf6f4ae54fd5deae8910573d3`.
- Jobs PostgreSQL 16 y PostgreSQL 17.6: ambos success. Pasaron sintaxis JS, contrato público Pages, batería automatizada y cadena completa de migraciones/prueba de inventario en CI.
- Workflow anterior [43601816440](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/43601816440) también completó con éxito en ambos motores.
- Workflow anterior [43601293253](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/43601293253) también pasó en PostgreSQL 16 y 17.6 para la validación de seguridad de #185.
- No presentar esas pruebas como CI del último SHA si no se ha ejecutado sobre él. Consultar los checks de la PR y el commit actual.

### Vista previa Cloudflare
- La integración de Cloudflare generó automáticamente una vista previa de rama para #185 y devolvió check `Cloudflare Pages: success` en el commit `7a923d713a1f2d8cf6f4ae54fd5deae8910573d3`. La URL de vista previa de rama comunicada por el check fue [integration-fia-co-verified.fia-co.pages.dev](https://integration-fia-co-verified.fia-co.pages.dev).
- Esto es una vista previa de rama, no una fusión a `main` ni una publicación deliberada de producción.
- No se cambió el plan ni se contrató un servicio desde esta actuación. No hay acceso a facturación para certificar el coste exacto de la vista previa.

### Cambios de seguridad ya integrados selectivamente
- El estado heredado de demo en `frontend/js/unified-app.js` pasó a `sessionStorage`, con clave de sesión, en vez de persistencia `localStorage`.
- Se añadieron pruebas para almacenamiento y contrato de seguridad.
- `config/security-prepilot.json` distingue política de prepiloto y runtime no verificado.
- Se documentó que el log en memoria es demo/test, no auditoría productiva persistente.
- `tests/security-skill-alignment.test.mjs` se incluye en `scripts/run-mvp-tests.sh`.
- Revisión: [security-review-2026-11-14.md](../security-review-2026-11-14.md).

## 4. Límites confirmados

- No fusionar #185 a `main` sin autorización expresa.
- No aplicar migraciones ni cambiar datos de Supabase remoto sin autorización específica.
- No borrar contratos de compraventa, documentos legales, modelos comerciales, estrategias o funciones con valor futuro.
- No borrar ramas o cerrar PRs que puedan contener mejoras exclusivas sin comparar antes.
- No confundir demo, simulación, pruebas CI y funcionamiento real.
- No afirmar que el piloto con tres empresas reales está validado: esa prueba sigue pendiente.
- La separación financiera documentada en #185 es por organización titular de la operación; no describirla como tres contabilidades independientes.

## 5. Relación entre áreas

Para cualquier tarea, seguir el mapa:
- Producto y requisitos: documentos especializados de `docs/`.
- Interfaz: `frontend/`.
- Lógica de negocio: `core/`.
- Configuración: `config/`.
- Persistencia y seguridad de datos: `supabase/`.
- Verificación: `tests/` y `.github/workflows/`.
- Reglas de trabajo: `skills/`.

El [mapa maestro](PROJECT-MAP.md) contiene rutas y enlaces detallados. No deducir que una función está activa solo porque exista una pantalla, archivo de configuración o documento.

## 6. Próximos trabajos conocidos

Consultar siempre el [registro de trabajo](WORK-REGISTER.md), que es la cola operativa. En el corte actual destacan:
1. Comparar #184 frente a #185 y preservar cualquier contenido útil exclusivo.
2. Verificar el flujo con tres identidades y organizaciones independientes en entorno de prueba.
3. Revisar PR #127 y su protección de búsquedas/memoria sensibles.
4. Catalogar documentos legales y activos comerciales sin eliminarlos.
5. Reconciliar la matriz histórica de consolidación con el estado real de #185.
6. Revisar Supabase remoto en modo lectura antes de proponer cualquier migración.

## 7. Método de continuación

1. Consultar el HEAD real de la rama y el estado de #185.
2. Leer mapa y reglas de la Skill.
3. Inspeccionar código, configuración, pruebas y referencias de la tarea.
4. Identificar dependencias, duplicidades, riesgos, costes y alcance autorizado.
5. Hacer el cambio mínimo y reversible.
6. Ejecutar pruebas en el commit resultante y revisar los checks exactos.
7. Actualizar este traspaso y el registro de trabajo solo con resultados comprobados.
8. Informar claramente qué se cambió y qué no.

No se declara terminado un bloque solo porque exista un commit. Debe existir evidencia de la comprobación correspondiente.
