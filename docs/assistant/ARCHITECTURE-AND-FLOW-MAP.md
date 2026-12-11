# FIA&CO — mapa de arquitectura y flujo empresarial

**Corte:** 2026-12-11  
**Fuente:** código y documentación de la rama `work/fia-co-business-access-tripartite-integration`, HEAD `e82b486c5909c4d55812d7fbd118ac31d7d9c4e8`.  
**Estado:** mapa parcial; no certifica el funcionamiento de producción.

## 1. Flujo principal que debe existir

```text
Registro / acceso de usuario
          |
          v
Solicitud de alta de empresa
          |
          v
Revisión manual y autorización del CEO
          |
          v
Empresa activa + miembros y permisos
          |
          v
Creación del expediente por empresa titular
          |
          +--> Vendedor
          +--> Transportista
          +--> Comprador
          |
          v
Aceptación / participación autorizada
          |
          v
Seguimiento y confirmaciones
          |
          +--> Entrega y evidencias
          +--> Incidencias y resolución
          |
          v
Auditoría y cierre
```

La secuencia anterior es el objetivo de producto. Cada transición debe comprobarse contra el código, RPC, políticas y pruebas; no asumir que todos los pasos ya funcionan de extremo a extremo.

## 2. Responsabilidades por capa

| Capa | Responsabilidad | Regla |
|---|---|---|
| `frontend/` | Pantallas, formularios y experiencia | La interfaz no es autoridad de permisos. |
| `core/` | Contratos y lógica de dominio | Verificar consumidores; no duplicar reglas con SQL/JS. |
| `supabase/migrations/` | Esquema, RLS, RPC, funciones y restricciones | Una migración escrita no significa que esté aplicada remotamente. |
| `supabase/functions/` | Operaciones de servidor/Edge | Requiere secretos solo en servidor, validación de usuario y permisos. |
| `config/` | Límites y políticas declarativas | Comprobar qué código consume cada configuración. |
| `tests/` y CI | Evidencia automatizada | Registrar SHA, entorno y alcance exacto. |
| `docs/` y `skills/` | Requisitos, decisiones y continuidad | Una propuesta no es implementación. |

## 3. Estado de implementación: código y pruebas frente a web operativa

### COMPROBADO en la rama de integración
- Alta de cuenta e inicio de sesión: formulario y llamadas Supabase Auth en el Centro privado.
- Alta empresarial: formulario y RPC `request_business_registration`.
- Revisión CEO: cola privada y RPC `list_pending_business_registration_requests` / `review_business_registration`.
- Concesión de administración: autorización separada y guardas de base de datos; aprobar una empresa solo concede participación básica.
- Expediente tripartito: RPC `create_operation_draft` para empresas y RPC separado `create_synthetic_operation_draft` para ensayos sintéticos.
- Participación, confirmaciones, incidencias, resolución, entrega y cierre: procedimientos y políticas de base de datos cubiertos por el ensayo SQL de registro a cierre.
- Evidencia automatizada: GitHub Actions #1271, run [48888487322](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/48888487322), success en PostgreSQL 16 y 17.6. El workflow aplica todas las migraciones y ejecuta `tests/registration-to-closure-postgres-integration.sql`.

### Comprobación remota de los dos proyectos — 2026-12-11, solo lectura

| Proyecto | Estado y uso observado | Estado de datos |
|---|---|---|
| `etttredbkbcgqwciipls` — FIA-CO | ACTIVE_HEALTHY; migraciones del núcleo aplicadas; RPC de alta, CEO y operaciones presentes | 1 usuario Auth, 1 autoridad CEO, 1 perfil admin; 0 organizaciones, membresías, solicitudes u operaciones |
| `fsqekjbjmewzdozwvqgt` — FIA-CO-TEST | ACTIVE_HEALTHY; migraciones del núcleo aplicadas; RPC de alta, CEO y operaciones presentes | 0 usuarios Auth y autoridad CEO; 6 organizaciones sintéticas; 0 membresías, solicitudes u operaciones |

- Todas las tablas públicas listadas en ambos proyectos tienen RLS activado.
- Los RPC consultados permiten ejecución a `authenticated` y no a `anon`.
- No se listó ninguna Edge Function desplegada en ninguno de los dos proyectos.
- El proyecto FIA-CO está preparado en esquema y tiene la autoridad CEO registrada, pero aún no tiene empresas.
- El proyecto FIA-CO-TEST tiene datos sintéticos, pero no tiene identidad CEO. No usarlo para altas reales.

### Publicación y destino efectivo — comprobación 2026-12-11

- El recurso servido `https://fia-co.pages.dev/js/supabase-public-config.js` apunta a ET (`etttredbkbcgqwciipls`), no a FSQ. La clave tiene prefijo `sb_publishable_`, apropiado para un cliente web; no es una clave secreta.
- `main` tiene la misma URL ET y la CSP fuente del Centro privado permite ET. No cambiar la URL ni la clave de producción.
- El Centro privado responde en la web publicada, pero su JS servido utiliza el flujo antiguo `pilot_access_requests / request_pilot_access`. El JS de main contiene ese flujo antiguo; la rama de integración contiene el flujo nuevo `business_registration_requests / request_business_registration`.
- ET ya tiene los RPC nuevos de alta y revisión CEO, pero la interfaz publicada aún no los consume.
- ET tiene 1 usuario Auth, 1 autoridad CEO y 1 perfil admin; 0 organizaciones, membresías, solicitudes y operaciones.
- El Centro privado no aparece en la allowlist del constructor público de main ni de integración, pese a responder en la URL publicada. La configuración de Cloudflare (build command, root/output y variables) no es accesible desde las herramientas; no asumir que el constructor allowlist sea el que genera la publicación actual.
- La ruta pública de colaboración devolvió contenido de portada en la comprobación; no está demostrada su publicación.
- No se listó ninguna Edge Function desplegada en ET ni FSQ.

### PENDIENTE para declarar la web utilizable
- Confirmar la CSP exacta del HTML servido y el destino del preview.
- Resolver la discrepancia entre la ruta privada servida y la allowlist del repositorio.
- Publicar la interfaz de integración en preview y validar el flujo con FSQ y datos sintéticos antes de pasar a producción.
- Probar Auth, RPC y REST desde navegador, no solo PostgreSQL aislado.
- Desplegar y validar Edge Function y Storage cuando se habilite colaboración; antivirus y saneado de metadatos siguen pendientes.

### Lectura correcta
El ensayo automatizado PostgreSQL valida la cadena SQL bajo ese ensayo; **no demuestra que la interfaz publicada consuma los RPC nuevos ni que se pueda operar con empresas reales**. La URL efectiva de producción sí se ha identificado como ET; el problema principal es la versión antigua de la interfaz y la discrepancia de publicación.

## 4. Dos superficies y separación de datos observada

### Superficie A — Centro de Operaciones básico

- Página: `frontend/operation-center.html`.
- Script: `frontend/js/operation-center.js`.
- Proyecto codificado en ese script: `etttredbkbcgqwciipls`.
- Función observada: acceso autenticado y operaciones de lectura/creación del flujo básico.

### Superficie B — Centro privado empresarial

- Página: `frontend/operation-center-private.html`.
- Script: `frontend/js/operation-center-private.js`.
- Configuración importada: `frontend/js/supabase-public-config.js`.
- Valor versionado en la rama de integración: `fsqekjbjmewzdozwvqgt` (FSQ, pruebas). En `main` y en el recurso JS actualmente servido por Cloudflare, el destino es `etttredbkbcgqwciipls` (ET, producción). No inferir el destino de producción a partir de la configuración versionada de otra rama.
- Incluye rutas de alta/revisión empresarial, candidatos de autoridad, operaciones, participantes, cotizaciones, confirmaciones, incidencias, auditoría e inventario.
- También invoca la Edge Function `guest-collaboration` del proyecto definido por esa misma configuración.

### Sistema de invitaciones / colaboración externa

- Cliente: `frontend/js/guest-collaboration.js`.
- Función: `supabase/functions/guest-collaboration/index.ts`.
- Migración de referencia: migración Solo-First / Guest Collaboration en `supabase/migrations/`.
- La migración crea tablas separadas para invitaciones, sesiones, eventos y evidencias y las vincula a `public.operations` del proyecto donde se ejecute.
- La función usa variables de entorno de servidor, incluida una clave de servicio; nunca debe trasladarse al navegador.

**Decisión de arquitectura pendiente:** mantener separados los ámbitos de identidad/invitación y núcleo operativo cuando así se haya diseñado, y definir un intercambio mínimo, autenticado, autorizado, revocable y auditable. No copiar tablas ni unificar proyectos sin contrato aprobado.

### Diferencia entre producción y rama de integración

- La publicación actual apunta a ET; la clave expuesta tiene prefijo `sb_publishable_`, adecuada para el navegador.
- El cliente publicado conserva el flujo antiguo de acceso piloto. La rama de integración contiene el nuevo registro empresarial y revisión manual CEO; los RPC ya existen en ET, pero la interfaz publicada aún no los llama.
- El Centro privado responde en la URL pública, aunque no figura en la allowlist del constructor público de main ni de integración. La configuración real de Cloudflare debe inspeccionarse antes de cambiar allowlists o comandos de compilación.
- La CSP del archivo fuente de `main` permite ET. La CSP exacta recibida por el navegador no se ha leído independientemente.
- PR #220 queda limitada a la CSP de `guest-collaboration.html`; no arregla ni publica el Centro privado.

## 5. Contrato mínimo que debe cumplir cualquier puente entre sistemas

1. Identificador de operación externo no sensible y estable.
2. Identidad de la empresa y rol solicitante, verificados por el sistema que es autoridad de ese dato.
3. Permiso explícito para la acción solicitada, no solo posesión de un enlace.
4. Caducidad, uso único o idempotencia donde corresponda.
5. Revocación efectiva cuando cambia la membresía, autoridad o estado de la operación.
6. Lista blanca de campos transferidos; no enviar documentos o datos económicos si no son necesarios.
7. Firma/autenticación de servicio a servicio o mecanismo equivalente; nunca confiar en parámetros del navegador.
8. Registro de auditoría con origen, destino, actor, acción, resultado y correlación.
9. Rechazo seguro ante errores, discrepancias o indisponibilidad.
10. Pruebas positivas y negativas, incluyendo revocación y repetición de solicitudes.

Este contrato es una guía de requisitos; no afirma que el puente ya exista.

## 6. Reglas de alta y autoridad

- Las primeras empresas requieren revisión manual y aprobación del CEO.
- Las invitaciones son para expansión posterior; no deben sustituir la aprobación inicial de las empresas fundadoras.
- Ningún usuario recibe rol de administrador automáticamente.
- Toda concesión de administración requiere autorización expresa del CEO.
- Las acciones de una empresa no deben exponer datos de otra empresa fuera de los permisos y campos autorizados.

## 7. Orden de implementación recomendado

1. Registro y acceso empresarial.
2. Aprobación manual de la primera empresa y autoridad CEO.
3. Membresías, revocaciones y aislamiento entre empresas.
4. Creación de expediente tripartito.
5. Aceptación/participación de vendedor, transportista y comprador.
6. Seguimiento, confirmaciones y entrega.
7. Incidencias, resolución y cierre.
8. Evidencias con antivirus y saneado de metadatos.
9. Invitaciones externas y puente seguro, después de estabilizar el núcleo.
10. Automatizaciones, búsqueda ampliada e IA, cuando el flujo base esté validado.

## 8. Pruebas que deben cerrar el flujo

- Alta aprobada y rechazada.
- Usuario sin aprobación no obtiene acceso empresarial.
- CEO puede autorizar; usuarios ordinarios no pueden elevar privilegios.
- Revocación de membresía invalida accesos y operaciones pendientes según política.
- Tres empresas distintas ven solo sus datos autorizados.
- Participación, confirmación y transición de estado respetan el rol.
- Entrega con evidencia no saneada no se publica ni descarga.
- Incidencia bloqueante impide cierre; resolución deja rastro.
- Reintentos no duplican operaciones ni confirmaciones.
- La comunicación entre proyectos falla de forma segura ante token vencido, permiso revocado o identificador incorrecto.

**Criterio de finalización:** no marcar el flujo como operativo hasta que las pruebas de integración conectadas cubran el recorrido completo y se haya verificado el entorno destino autorizado.
