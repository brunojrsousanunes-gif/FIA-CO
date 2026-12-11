# FIA&CO — inventario del repositorio

**Fecha de corte:** 2026-12-11  
**Rama inspeccionada:** `work/fia-co-business-access-tripartite-integration`  
**HEAD inspeccionado:** `e82b486c5909c4d55812d7fbd118ac31d7d9c4e8`  
**Base comparada:** `main`  
**Tipo de revisión:** lectura de GitHub, archivos, historial y PR. No se modificó código de producto, producción ni Supabase remoto.

> Este inventario es una primera línea base comprobada. No es todavía una auditoría exhaustiva de cada archivo, endpoint, migración, permiso o documento. Las clasificaciones pueden cambiar cuando se inspeccionen dependencias y pruebas concretas.

## 1. Estado de ramas

- La rama inspeccionada está **446 commits por delante** y **3 por detrás** de `main`.
- La API de comparación permitió identificar 446 commits exclusivos de la rama hasta su ancestro común. No son 446 funcionalidades: incluyen pruebas, correcciones, documentación, cambios de interfaz, seguridad e infraestructura.
- Los títulos de esos 446 commits contienen 442 textos distintos; cuatro títulos aparecen dos veces. La repetición de un título **no demuestra** que el cambio de código sea duplicado.
- En los títulos se identificaron estos prefijos convencionales: 93 `test`, 28 `fix`, 9 `security`, 8 `chore`, 6 `feat`, 5 `docs`, 2 `ci`, 1 `style` y 1 `merge`. El resto no usa esos prefijos. Estas cifras describen mensajes, no el tamaño ni el valor del código.
- La rama contiene trabajo concentrado entre el 14 de noviembre y el 11 de diciembre de 2026. Hay secuencias de correcciones y pruebas que deben leerse como evolución, no como módulos separados.

## 2. Mapa funcional observado

| Área | Ubicación principal observada | Clasificación inicial | Observación |
|---|---|---|---|
| Portada y experiencia web | `frontend/index.html`, `frontend/app-beta.html`, `frontend/css/`, `frontend/assets/` | CONSERVAR | Revisar variantes y consumidores antes de retirar una versión. |
| Centro de Operaciones básico | `frontend/operation-center.html`, `frontend/js/operation-center.js` | REVISAR / CONSERVAR | El código consultado apunta al proyecto Supabase `etttredbkbcgqwciipls`. |
| Centro privado empresarial | `frontend/operation-center-private.html`, `frontend/js/operation-center-private.js` | CONSERVAR | Incluye alta empresarial, autorizaciones, operaciones reales, incidencias, logística e inventario; su conexión observada apunta a la configuración pública `fsqekjbjmewzdozwvqgt`. |
| Identidad y alta | `core/identity/`, `core/trust/`, migraciones y RPC empresariales | CONSERVAR | Primera alta empresarial con revisión manual; no conceder administración automáticamente. |
| Operaciones tripartitas | `core/operations/`, `frontend/js/operation-center-private.js`, `supabase/migrations/` | PRIORIDAD NÚCLEO | Debe consolidarse un único recorrido comprobable vendedor → transportista → comprador → entrega → incidencias → cierre. |
| Invitaciones y colaboración externa | `frontend/js/guest-collaboration.js`, `supabase/functions/guest-collaboration/`, migración de invitados | CONSERVAR AISLADO | No fusionar bases por comodidad. La frontera y el intercambio mínimo autorizado deben documentarse y probarse. No activar expansión antes de cerrar el núcleo. |
| CEO y permisos | RPC y políticas de organización; PR de autorización CEO | PRIORIDAD DE SEGURIDAD | La concesión de permisos de administrador exige autorización expresa del CEO. |
| Evidencias y archivos | Edge Function, Storage y tablas de evidencia | CONSERVAR / PENDIENTE | No habilitar descargas hasta disponer de análisis antivirus y saneado de metadatos comprobados. |
| Simulaciones y pruebas | `tests/`, `scripts/`, fixtures sintéticos | CONSERVAR | Distinguir pruebas PostgreSQL/CI de ejecución HTTP real y de piloto con empresas reales. |
| Finanzas, costes y márgenes | `core/finance/`, `core/economics/`, tablas/RPC | CONSERVAR CON LÍMITES | FIA&CO coordina operaciones; no es financiación, custodio ni garante de dinero. |
| Legal y contratos | `docs/legal/`, `core/legal/`, `core/compliance/` | CONSERVAR | No descartar por estar fuera del MVP. |
| Comercial e inversión | `docs/COMMERCIAL-*.md`, `docs/INVESTOR-*.md`, modelos financieros | FUTURO / CONSERVAR | Mantener separados los materiales comerciales de la capacidad técnica demostrada. |
| FIA Recover, marketplace, IA y verticales | `core/recover/`, `core/marketplace/`, `core/ai/`, `docs/transport/` | FUTURO / REVISAR | No bloquear el primer flujo operativo; comprobar integración real antes de describirlos como activos. |

## 3. Hallazgos técnicos que condicionan la organización

### 3.1 Dos superficies de operaciones y dos proyectos Supabase

En el código fuente de la rama inspeccionada:

- `frontend/operation-center.html` y `frontend/js/operation-center.js` usan directamente `https://etttredbkbcgqwciipls.supabase.co`.
- `frontend/operation-center-private.html` importa `SUPABASE_URL` desde `frontend/js/supabase-public-config.js`, cuyo valor versionado es `https://fsqekjbjmewzdozwvqgt.supabase.co`.
- El módulo privado llama a la Edge Function `guest-collaboration` en el mismo proyecto definido por esa configuración.
- La migración de colaboración consultada crea tablas de invitaciones, sesiones, eventos y evidencias que referencian `public.operations` del proyecto donde se aplique.

**Interpretación segura:** el código muestra dos superficies/configuraciones y dos proyectos distintos. No demuestra por sí solo cuál es la topología final deseada ni que exista un puente seguro y probado entre ambos. No unificar bases, cambiar URLs ni copiar datos hasta documentar el contrato de comunicación, la autoridad de cada dato, las verificaciones de identidad/permisos, la revocación y la trazabilidad.

**Pendiente:** comprobar las variables privadas de Cloudflare y el destino efectivo de cada despliegue. El valor versionado de un archivo no prueba qué configuración se inyecta en la publicación.

### 3.2 Núcleo y motores alternativos

La documentación de arquitectura existente ya advierte que el motor JavaScript de referencia/local no equivale automáticamente al backend persistente Supabase y que sus máquinas de estados no son idénticas. Se conserva esa distinción: no duplicar ni conectar módulos por parecido de nombres.

### 3.3 Invitaciones

La Edge Function contiene acciones de creación de borrador, creación/revocación de invitaciones, vista de invitado, eventos y carga/listado de evidencias. La migración aplica RLS y restringe las tablas de invitaciones/sesiones/eventos/evidencias a `service_role`. Esto es evidencia de diseño en código, no prueba de despliegue ni de funcionamiento remoto.

## 4. Estado de verificación

| Nivel | Qué significa | Estado de este corte |
|---|---|---|
| Código localizado | El archivo o función existe en la rama indicada | COMPROBADO para las rutas citadas |
| Prueba automatizada | Test/CI pasó en un SHA concreto | Hay pruebas y commits de tests; verificar CI actual de cada SHA antes de usarlo como evidencia |
| Integración local real | Frontend, Auth, DB y Edge Function funcionan conectados | PENDIENTE de completar |
| Entorno remoto | Migraciones, funciones, buckets y secretos existen y coinciden | NO VERIFICABLE desde este inventario |
| Uso real con empresas | Tres empresas independientes completan el flujo | PENDIENTE |
| Producción | El usuario final puede operar con garantías | NO CERTIFICADO |

## 5. Reglas de conservación

1. No borrar archivos, ramas, PR, commits, migraciones, contratos ni material comercial en esta fase.
2. No fusionar ramas ni modificar `main`.
3. No cambiar configuración, datos o permisos de Supabase remoto.
4. No desplegar ni cambiar producción.
5. Antes de proponer retirar algo, localizar imports, referencias, enlaces, tests, workflows, migraciones y consumidores.
6. Si un elemento no se necesita ahora, clasificarlo como FUTURO o APLAZADO; no como obsoleto.
7. Todo cambio de clasificación debe indicar evidencia, impacto y alternativa.

## 6. Próximas fases del inventario

- **Fase A — estructura:** completar el mapa de carpetas, páginas, módulos, migraciones, workflows y documentos.
- **Fase B — dependencias:** imports, rutas, llamadas REST/RPC/Edge Function, tablas y políticas.
- **Fase C — duplicidades:** comparar implementaciones y documentos por contenido y consumidores, no por nombre.
- **Fase D — pruebas:** relacionar cada flujo con pruebas y señalar huecos.
- **Fase E — propuesta:** lista de conservar, futuro, revisar y candidatos a retirar, sin borrar.
- **Fase F — decisión CEO:** solo después de presentar evidencias se podrá autorizar una limpieza concreta.

**Última actualización:** 2026-12-11.
