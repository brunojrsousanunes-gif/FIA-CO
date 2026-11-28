# Revisión técnica inicial de seguridad — 2026-11-18

## Resultado de la revisión

**Dictamen: UNRESOLVED para piloto con datos reales o producción.**

Se han encontrado controles positivos en el código y en la base remota, pero también una divergencia importante: la base Supabase remota no contiene todavía varias migraciones de endurecimiento presentes en la PR #192. Una de las diferencias mantiene un acceso residual de creadores cuya pertenencia empresarial ya no está activa.

Este documento registra una revisión estática y de solo lectura. No es una prueba de penetración, certificación ni auditoría completa.

## Alcance y versiones fijadas

- Repositorio: `brunojrsousanunes-gif/FIA-CO`.
- PR #192, rama `feat/operation-center-supabase-three-party-pilot`, HEAD `d58e72e5142fec2256e2675fe5066ccffe5884cc`.
- PR #194, rama `feature/progressive-participant-onboarding`, HEAD `7f4b6abe2fb003ca830e743d5b75c3805d31e844`.
- Base de ambas PR: `cff58ae24fdd5faa1449fac29bdc0f6e32a646b8`.
- Supabase remoto FIA-CO: proyecto activo, PostgreSQL 17.6.
- Última migración remota listada: `20261114240000_create_three_party_operation_draft`.

## CI comprobado

- PR #192: GitHub Actions #727, éxito en PostgreSQL 16 y 17.6.
- PR #194: GitHub Actions #743, éxito en PostgreSQL 16 y 17.6.
- Los trabajos muestran comprobación de sintaxis JavaScript, contrato de publicación Pages, batería MVP, aplicación de la cadena completa de baseline y migraciones en PostgreSQL efímero, pruebas SQL de inventario/tres empresas/consistencia financiera y prueba de concurrencia.

**Límite:** CI valida el commit probado y el entorno efímero del pipeline. No demuestra que esas migraciones estén aplicadas en Supabase remoto ni valida la configuración real de Auth o la interfaz con cuentas reales.

## Hallazgos

### F-01 — Pertenencia revocada no corta todo el acceso del creador

- **Severidad:** Alta.
- **Confianza:** Alta; comprobado mediante definición SQL remota.
- **Estado:** Abierto en Supabase remoto; corrección presente en PR #192, todavía no aplicada.
- **Evidencia:** en la base remota, `private.can_access_operation` concede acceso al creador histórico sin exigir que conserve una pertenencia activa a la organización titular. `private.can_manage_operation` comprueba creador y estado de operación, pero no comprueba pertenencia activa.
- **Impacto:** una persona retirada de la organización puede conservar acceso a operaciones que creó y capacidad de gestión en funciones que dependen de `can_manage_operation`.
- **Corrección localizada:** la migración `20261115000000_owner_membership_access_hardening.sql` de PR #192 exige pertenencia activa para el creador y endurece la política de actualización de borradores. La batería PostgreSQL contiene pruebas negativas para revocación del creador.
- **Acción:** revisar la cadena completa, validar con datos preservados en entorno aislado y preparar un plan reversible. No aplicar al remoto sin autorización expresa.

### F-02 — Protección frente a contraseñas filtradas desactivada

- **Severidad:** Media.
- **Confianza:** Alta; aviso del asesor de seguridad de Supabase observado el 2026-11-18.
- **Estado:** APLAZADO por decisión expresa del usuario hasta la auditoría oficial/preparación para datos sensibles. No modificar en esta fase y no tratar como bloqueo actual.
- **Impacto:** Auth no comprueba actualmente, mediante la protección integrada, si una contraseña elegida está comprometida.
- **Acción:** valorar activación y probar el registro/cambio de contraseña antes de habilitarlo. No se modificó la configuración.

### F-03 — Permisos internos aún demasiado ligados al creador y sin reconciliación completa de roles

- **Severidad:** Media como brecha de diseño; no se declara explotación confirmada.
- **Confianza:** Alta sobre la diferencia observada.
- **Evidencia:** la lógica de aplicación `core/identity/access-control.mjs` usa OWNER/ADMIN/OPERATOR/VIEWER; la base utiliza `member`, `manager`, `admin`, `ceo`. La función SQL de gestión de operaciones es principalmente creador + pertenencia activa, no un sistema configurable por departamento, recurso, acción y vigencia.
- **Impacto:** todavía no está implementado el modelo de permisos configurables previsto para los espacios empresariales y la gestión móvil.
- **Acción:** definir un mapeo único y autoritativo en servidor antes de habilitar administración empresarial amplia. No crear tablas duplicadas antes de inventariar consumidores y relaciones actuales.

### F-04 — Revocación de sesión desde la interfaz no confirma el resultado remoto

- **Severidad:** Media-baja.
- **Confianza:** Alta; el defecto original y su corrección se verificaron en código y CI.
- **Estado:** CORREGIDO EN CÓDIGO EN PR #192; pendiente de despliegue y prueba runtime contra Auth.
- **Evidencia:** la versión original borraba el estado local y lanzaba `/auth/v1/logout` sin esperar su resultado. La corrección centraliza la llamada en `supabase.signOut()`, inicia la revocación con el token activo, limpia la sesión local inmediatamente, espera el resultado remoto y comunica éxito o falta de confirmación. La solicitud tiene un límite de 10 segundos mediante `AbortController`.
- **Validación:** CI #780 pasó en PostgreSQL 16 y 17.6 para el HEAD `0962ba6102ce341ef323d3c7a886d8ef82cbe000`; la batería automatizada comprueba el endpoint, token, no-cache, credenciales omitidas, señal de aborto y contrato de interfaz. No es prueba de runtime real contra Auth.
- **Impacto residual:** si la red falla o expira el plazo, la sesión local queda cerrada y se informa de que la revocación remota no pudo confirmarse. No se declara revocación del servidor en ese caso.
- **Acción pendiente:** probar en entorno aislado con cuenta sintética y verificar la revocación de refresh token/JWT. No usar la cuenta personal ni desplegar sin autorización.

### F-05 — Cabeceras de transporte

- **Severidad:** Baja / pendiente de verificación de despliegue.
- **Confianza:** Alta sobre el archivo, no sobre el servidor desplegado.
- **Evidencia:** `frontend/_headers` contiene CSP, Referrer-Policy, nosniff, protección anti-frame, Permissions-Policy, COOP y CORP; no contiene HSTS.
- **Acción:** comprobar primero las cabeceras efectivas del dominio HTTPS y después decidir si procede añadir HSTS. No asumir que el archivo refleja por sí solo la respuesta del despliegue.

### F-06 — El Centro de Operaciones privado sigue siendo un entorno sintético

- **Severidad:** Informativo / brecha funcional.
- **Confianza:** Alta; comprobado en HTML y JavaScript.
- **Evidencia:** la pantalla se identifica como entorno privado de pruebas y filtra operaciones, pertenencias y solicitudes a organizaciones sintéticas. La función SQL `create_operation_draft` está disponible en el backend, pero el JavaScript de esta pantalla no la invoca.
- **Impacto:** no debe presentarse esta interfaz como gestión de operaciones reales de clientes ni como flujo productivo de creación de operaciones.
- **Acción:** diseñar la conexión real solo después de cerrar la reconciliación de permisos y seguridad.

### F-07 — Endurecimientos de idempotencia y concurrencia aún ausentes del remoto

- **Severidad:** Media.
- **Confianza:** Alta sobre la diferencia de versiones; impacto potencial no explotado en esta revisión.
- **Estado:** Las versiones endurecidas están en PR #192, pero las migraciones correspondientes no figuran en el historial remoto.
- **Evidencia:** las definiciones remotas de `create_operation_draft`, `accept_operation_invitation`, `transition_operation`, `revoke_organization_l3_authorization` y `release_inventory_reservation` son anteriores a las versiones de PR #192. Las migraciones `20261115010000`, `20261115020000` y `20261115040000` añaden vinculación de claves de petición al payload/actor/versión, serialización y comprobaciones de autorización tras esperas de bloqueo. La batería de tres empresas contiene pruebas negativas específicas para reutilización de claves, aceptación por identidad incorrecta, revocación y carreras de concurrencia.
- **Impacto posible:** reintentos concurrentes o claves reutilizadas podrían producir respuestas inconsistentes, aceptar una repetición no equivalente o mantener una autorización que cambió mientras la operación esperaba un bloqueo.
- **Acción:** incorporar estas migraciones a la reconciliación F-01 y validar la cadena completa con una copia/entorno aislado antes de cualquier cambio remoto.

## Controles positivos comprobados

1. Las tablas públicas examinadas tienen RLS habilitado.
2. Las nueve funciones `SECURITY DEFINER` del esquema `public` consultadas no permiten ejecución a `anon` y sí a `authenticated`. En una revisión posterior se identificaron nueve helpers `SECURITY DEFINER` privados con `search_path` no vacío; se documentan en el addendum y están incluidos en el endurecimiento de PR #192.
3. Las vistas `inventory_stock` y `operation_audit_timeline` tienen `security_invoker=true`; la segunda también usa `security_barrier=true`.
4. Las tablas del esquema `private` examinadas no conceden acceso directo a `anon` ni a `authenticated`. RLS sin políticas en esas tablas produce denegación por defecto; no se interpreta como exposición.
5. La clave del navegador es publishable, no una service-role key. El cliente rechaza patrones de claves secretas, fuerza `cache: no-store` y `credentials: omit`, y evita que cabeceras aportadas por el llamador sustituyan la clave o el JWT.
6. En la pantalla privada, access token y refresh token permanecen en memoria; no se encontró `localStorage`. `sessionStorage` se usa para claves de idempotencia, no para guardar credenciales ni el payload completo.
7. No se encontraron `innerHTML`, `document.write`, `eval` ni construcción dinámica de funciones en los archivos frontend seleccionados.
8. La batería SQL de PR #192 incluye denegaciones para identidades/roles incorrectos, revocación, acceso financiero cruzado, confirmaciones, transición de estados, claves de idempotencia y carreras de concurrencia.

## Diferencias entre GitHub y Supabase remoto

La base remota no incluye todavía las migraciones posteriores a `20261114240000_create_three_party_operation_draft` presentes en PR #192, entre ellas:

- `20261115000000_owner_membership_access_hardening.sql`
- `20261115010000_make_l3_authorization_retry_idempotent.sql`
- `20261115020000_harden_operation_rpc_idempotency.sql`
- `20261115040000_harden_l3_revocation_and_reservation_retries.sql`
- endurecimientos posteriores de logística, inventario y visibilidad de columnas financieras.

La base remota contiene datos y no está vacía. No se debe ejecutar una cadena de migraciones sin reconciliar primero historial, esquema, datos, dependencias, orden y plan de recuperación.

## Autenticación, dispositivos y Premium

- La pantalla utiliza autenticación por contraseña y mantiene la sesión en memoria.
- No se ha demostrado MFA obligatorio para responsables, registro de dispositivos, passkeys, panel de sesiones/dispositivos, entitlement Premium validado en servidor ni revocación de credenciales por dispositivo.
- La alta y configuración presencial del dispositivo del cliente queda **aplazada** hasta la fase de estructuración de seguridad de la IA Maestra, según decisión del propietario. No implementar ahora ni conceder control general del sistema operativo.
- El estado Premium, sus automatizaciones y su ROI productivo siguen sin demostración de runtime en esta revisión.

## Límites de esta revisión

- No se ejecutaron escrituras SQL ni cambios de configuración remota.
- No se aplicaron migraciones, no se desplegó, no se fusionó ninguna PR y no se modificó `main`.
- No se hizo una prueba de penetración ni una auditoría exhaustiva de todo el historial Git, todos los secretos, todos los workflows o la configuración completa de Auth.
- No se inspeccionaron contenidos de operaciones, usuarios ni documentos; solo metadatos, definiciones y recuentos agregados necesarios para comprobar que la base no está vacía.
- La revisión de código es estática y parcial. El dictamen permanece **UNRESOLVED** para datos reales hasta cerrar F-01 y validar el resto de controles en un entorno aislado.

## Próximos pasos

1. Reconciliar la cadena de migraciones PR #192 con el esquema remoto y preparar una validación reversible sin escribir en producción.
2. Revisar individualmente todas las RPC privilegiadas y las políticas RLS de cada tabla/columna afectada.
3. Unificar roles y permisos de servidor con el modelo de organización, departamento, recurso y acción.
4. Cerrar el comportamiento de logout, MFA y sesiones privilegiadas.
5. Verificar las cabeceras HTTPS efectivas.
6. Mantener la alta de dispositivos y su integración con IA Maestra aplazadas hasta esa fase de arquitectura.


## Addendum — revisión posterior y limpieza verificada (18-11-2026)

Este addendum actualiza los hechos que cambiaron después de la revisión inicial. Las secciones anteriores conservan el contexto histórico de la primera inspección; cuando haya diferencias, prevalece este addendum para el estado actual.

### Estado actual de repositorio y CI

- PR #192 sigue abierta y sin fusionar, HEAD `0962ba6102ce341ef323d3c7a886d8ef82cbe000`.
- CI #727 de PR #192 terminó `success` en PostgreSQL 16 y 17.6 efímero para la versión anterior del trabajo.
- CI #780 de PR #192 terminó `success` en PostgreSQL 16 y 17.6 para el HEAD actual, incluyendo la batería automatizada, la cadena de migraciones y las pruebas de inventario. No se ejecutó contra Supabase remoto.
- PR #194 sigue abierta, en borrador y sin fusionar. CI #786 terminó `success` en PostgreSQL 16 y 17.6 para el commit `fd53a13a25c5b5b90a230415161f2ca31609db41`; CI #785 también había pasado para el HEAD anterior. Este cambio posterior solo registra el resultado de CI, sin modificar código.

### Estado de datos después de la limpieza

- Se eliminaron y verificaron las 6 organizaciones sintéticas, 3 operaciones y sus dependencias asociadas.
- La cuenta secundaria identificada como Pepitogrillo se eliminó después, con autorización expresa y comprobación de dependencias. Verificación posterior: cuenta Auth 0, identidad 0, sesiones 0 y refresh tokens 0.
- Queda una única cuenta Auth preservada. No se modificó. No se afirma aquí su titularidad a partir del mero recuento.
- No se verificó backup restaurable ni PITR. No se ha creado branch de Supabase.
- El proyecto no tiene organizaciones ni operaciones sintéticas restantes; conserva el registro privado de la limpieza y una cuenta Auth.

### Hallazgos remotos adicionales confirmados

**F-08 — Columnas financieras heredadas y escrituras directas de empresa/membresía**

- `authenticated` conserva SELECT sobre `public.operations.amount_cents` y `public.operations.currency`.
- `authenticated` conserva INSERT y UPDATE sobre `public.organization_members` y `public.organizations`.
- Las políticas RLS están activadas en las tablas base públicas comprobadas y no se observaron grants de lectura/escritura a `anon`. Sin embargo, estos privilegios de `authenticated` deben limitarse según el flujo autorizado.
- Los privilegios por defecto de `postgres` en `public` también están abiertos para objetos futuros: nuevas funciones heredan EXECUTE para `anon`/`authenticated`; nuevas tablas heredan INSERT/SELECT/UPDATE para `authenticated`; nuevas secuencias heredan USAGE/SELECT/UPDATE. La migración 150000 de PR #192 revoca estos defaults. Los defaults de `storage` son propios de Supabase y quedan fuera del cambio.
- La migración `20261115000000_owner_membership_access_hardening.sql` de PR #192 revoca las columnas financieras heredadas y las escrituras directas sobre organizaciones/pertenencias.
- **Severidad:** Alta antes de datos reales. No hay evidencia de explotación o extracción en esta revisión.

**F-09 — Helpers SECURITY DEFINER privados con search_path no vacío**

- Se identificaron nueve funciones privadas con `search_path` no vacío: `after_confirmation_insert`, `after_incident_change`, `after_participant_acceptance`, `append_operation_audit`, `can_access_operation`, `can_manage_operation`, `enqueue_operation_notice`, `is_org_member` y `validate_evidence_role`.
- Las funciones `can_access_operation` y `can_manage_operation` son especialmente relevantes porque sus autorizaciones presentan la brecha F-01.
- La migración 150000 de PR #192 fija `search_path` vacío en estos helpers y otros helpers financieros. Las nueve RPC `SECURITY DEFINER` del esquema `public` consultadas sí tenían `search_path` vacío; no confundir ambos conjuntos.
- **Severidad:** Media como hardening; revisar dependencias y objetos cualificados antes de aplicar.

**F-10 — Correspondencia de historial de migraciones precisada**

- Se compararon los 32 archivos locales de `supabase/migrations` con las 22 entradas remotas.
- Las 22 entradas remotas encuentran un archivo local por nombre. Doce coinciden también en el prefijo de versión; diez conservan el nombre de archivo pero tienen otra versión remota (`20261114183219` a `20261114184756`).
- Los diez archivos de endurecimiento de PR #192 (`20261115000000` a `20261115100000`, sin archivo 15030000) son los diez archivos locales no presentes en el historial remoto.
- La correspondencia nominal está resuelta; no está demostrada la equivalencia íntegra de todos los efectos SQL locales con el esquema remoto. No ejecutar `db push` ni `migration repair` por esta sola correspondencia.

### Decisión de Auth filtrada

La protección integrada contra contraseñas filtradas permanece desactivada por decisión expresa del usuario para la fase actual sin datos sensibles. Se aplaza hasta la auditoría oficial/preparación para datos reales. No cambiarla ahora; incluir su activación y prueba en el checklist de salida a producción.

### Dictamen actualizado

**UNRESOLVED para datos reales.** F-01, F-08 y F-09 siguen presentes en el esquema remoto. Las correcciones relevantes están en PR #192 y la cadena ha pasado CI efímero, pero no se han aplicado al proyecto Supabase remoto. La correspondencia nominal de migraciones ya está mapeada; falta comparar efectos, verificar backup/restauración y ejecutar pruebas aisladas. No se ha aplicado ninguna migración ni cambiado Auth/RLS/grants en remoto durante esta revisión posterior.


**F-11 — Tabla interna de mantenimiento con RLS desactivado**

- **Severidad:** Baja como exposición actual; hardening pendiente.
- **Evidencia:** `private.synthetic_cleanup_runs` tiene RLS desactivado. El inventario general de Supabase generó un aviso crítico genérico. La comprobación directa posterior confirmó `USAGE` de esquema denegado a `anon`, `USAGE` concedido a `authenticated`, y SELECT/INSERT/UPDATE/DELETE denegados a `anon`, `authenticated` y `service_role`. El script de creación también revoca privilegios a `PUBLIC`, `anon`, `authenticated` y `service_role`.
- **Impacto actual:** no hay acceso directo desde roles cliente con los privilegios actuales; por tanto, el aviso no demuestra exposición de filas. El RLS desactivado elimina una capa de defensa y puede generar riesgo si en el futuro se conceden privilegios accidentalmente.
- **Corrección preparada:** PR #194 modifica `scripts/maintenance/cleanup-synthetic-supabase.sql` para activar RLS sin crear políticas y añade una aserción estática. El usuario postgres ejecuta el mantenimiento y puede seguir insertando; los roles cliente permanecen sin acceso.
- **Estado remoto:** NO MODIFICADO. La tabla existente continúa con RLS desactivado hasta autorización específica.
- **SQL propuesto, no ejecutado:** `ALTER TABLE private.synthetic_cleanup_runs ENABLE ROW LEVEL SECURITY;` No crear políticas ni grants para clientes.

## Addendum — consolidación W-019 y CI conjunto (28-11-2026)

- PR #195 integra en rama aislada los cambios de #192 y #194. Permanece en borrador, abierta y sin fusionar.
- CI #793 pasó en el commit de código 434320f1ec57e5f9adb98f05bc8e4b53d97db030; CI #794 pasó en el checkpoint documental 7201f623f76bb04c4dcf2a674804477cff4579d4. Ambos jobs PostgreSQL 16 y 17.6 finalizaron success.
- La cadena completa de baselines y migraciones se aplicó en PostgreSQL efímero 16 y 17.6. Se ejecutaron las pruebas SQL de inventario, tres empresas, finanzas y concurrencia. No se aplicó ninguna migración a Supabase remoto.
- La migración 150700 se envolvió en BEGIN/COMMIT porque el workflow usa psql -f sin transacción automática por archivo.
- La segunda ruta de logout del Centro de Operaciones ahora espera la revocación remota, usa timeout y comunica el resultado. La prueba de contrato pasó; no equivale a una prueba runtime contra Auth.
- El selector document-requirements.mjs dispone ahora de test dedicado; progressive-intake y fixture sintético también pasaron en CI.
- Revisión estática de las diez migraciones de hardening: 16 funciones SECURITY DEFINER con SET search_path explícito y seguro; no se encontraron search_path = public, SQL dinámico EXECUTE FORMAT ni GRANT ALL.
- Persisten F-01, F-07, F-08, F-09 y F-10 en el entorno remoto: sus correcciones están probadas en PostgreSQL efímero, pero Supabase FIA-CO sigue INACTIVE y no se ha podido comprobar el historial remoto ni aplicar las migraciones. F-11 continúa sin ejecutar en remoto.
- F-02 (protección de contraseñas filtradas) permanece aplazado por decisión previa. F-03 (permisos configurables por departamentos/recursos) aún no está implementado. F-05 (HSTS/cabeceras efectivas) requiere comprobar un despliegue; no se ha desplegado.
- El digest SHA-256 del módulo de backup no autentica el origen ni acredita restauración. La cadena SHA-256 de auditoría tampoco es firma digital frente a un administrador privilegiado.
- Dictamen para datos reales: UNRESOLVED. No se ha realizado pentest ni revisión independiente; no se ha reactivado Supabase, cambiado Auth/RLS/grants ni escrito datos remotos.

## Addendum — revisión estática interna W-019 (28-11-2026)

**Objeto y límite:** revisión estática adicional del código integrado en la rama `work/fia-co-foundation-2026-11-28`, HEAD `723750c4eb57166314bc83e4ada592dbc93e971a`. No es una revisión independiente por un tercero, no es pentest y no certifica seguridad. Se revisaron las diez migraciones de hardening, migraciones de autoridad L3 e inventario relacionadas, los módulos de acceso/logout del Centro de Operaciones, el cliente Supabase del navegador, el service worker, las cabeceras, el workflow y pruebas SQL de inventario y tres empresas.

### Controles positivos observados

- Las funciones `SECURITY DEFINER` examinadas declaran un `search_path` explícito vacío y usan referencias cualificadas. La revisión previa de las diez migraciones contabilizó 16 funciones de este tipo; no se observaron `search_path = public`, SQL dinámico `EXECUTE FORMAT` ni `GRANT ALL` en ese conjunto.
- Las funciones públicas sensibles examinadas revocan ejecución a `PUBLIC`/`anon` y conceden ejecución a `authenticated` de forma explícita. La función L3 reemplazada en la migración 150100 conserva los privilegios de la función preexistente por tratarse de `CREATE OR REPLACE`; la migración original 141500 contiene el `REVOKE` y `GRANT` correspondientes.
- Las políticas y pruebas SQL cubren pertenencia activa, revocación del creador, separación vendedor/comprador/transportista, identidad concreta que aceptó el rol de transportista, privacidad financiera por empresa, idempotencia, borrado de ofertas, reservas y carreras de concurrencia.
- La resolución de incidencias está protegida por trigger: identidad y origen inmutables, transición única `open → resolved`, resolución por el usuario autenticado y marca temporal asignada por la base de datos.
- El cliente del navegador utiliza una clave publicable, rechaza patrones de claves secretas y no persiste access/refresh tokens en `localStorage` ni `sessionStorage`. En el Centro privado los tokens permanecen en memoria; `sessionStorage` se usa para claves de reintento y solicitud piloto pendiente.
- El service worker no intercepta métodos distintos de GET, orígenes externos ni peticiones API dinámicas; su caché se limita a navegación/shell y recursos estáticos. No se observó caché de respuestas REST de Supabase.
- Los módulos de interfaz revisados construyen contenido con nodos y `textContent`; no se detectaron usos de `innerHTML`/ `outerHTML` en los fragmentos inspeccionados.
- El workflow fija las acciones de GitHub por SHA, usa `persist-credentials: false` y `permissions: contents: read`. La ejecución CI #796 del HEAD revisado terminó en `success` para PostgreSQL 16 y 17.6.

### Hallazgos y límites pendientes

1. **ALTO — validación runtime de autorización multiempresa no disponible.** La evidencia actual es CI sobre PostgreSQL efímero y revisión estática. Supabase FIA-CO sigue `INACTIVE`; no se puede comprobar Auth real, RLS/grants efectivos, revocación de sesiones ni correspondencia del historial remoto. No usar datos empresariales reales ni declarar piloto listo.
2. **ALTO — revisión externa independiente pendiente.** Esta comprobación la realiza el mismo proceso que ha preparado la integración. No satisface el requisito de revisión independiente ni sustituye pentest. Requiere revisión por una persona/equipo distinto con acceso al diff fijado y evidencia reproducible.
3. **MEDIO — HSTS no declarado en `frontend/_headers`.** Las cabeceras revisadas incluyen CSP, Referrer-Policy, nosniff, X-Frame-Options, Permissions-Policy, COOP y CORP, pero no `Strict-Transport-Security`. Antes de configurarlo hay que confirmar dominio definitivo, subdominios y comportamiento de previews; no se ha cambiado.
4. **MEDIO — recuperación no autenticada criptográficamente.** El backup de operaciones calcula SHA-256 sin clave: ayuda a detectar corrupción accidental si el digest se conserva aparte, pero no autentica el origen, no cifra y no demuestra una restauración. Se mantiene como limitación conocida.
5. **PENDIENTE — permisos granulares por departamento/recurso.** La base actual separa identidad, pertenencia, participación y autorización L3, pero no implementa todavía la matriz configurable por persona, organización, área, recurso, acción, finalidad y vigencia. No crear equivalencias ficticias entre cargos.
6. **PENDIENTE — controles de plataforma no verificables desde el diff.** No se han podido verificar permisos efectivos de Cloudflare, variables de entorno de producción/preview, protección de ramas ni configuración completa del proyecto Supabase. La lectura de protección de ramas ya devolvió 403 por permisos de integración.

### Dictamen de esta revisión

**UNRESOLVED para uso con datos reales.** La revisión estática y CI aportan evidencia positiva, pero los puntos 1 y 2 son gates obligatorios. HSTS, recuperación autenticada y permisos granulares siguen como tareas de hardening/diseño, sin cambios aplicados en esta revisión.

### Condiciones exactas para avanzar

- Obtener una revisión de seguridad independiente del commit `723750c4eb57166314bc83e4ada592dbc93e971a` o del HEAD actualizado tras corregir hallazgos.
- Disponer de un entorno aislado con Auth y datos sintéticos, sin reactivar ni modificar el proyecto remoto de producción como atajo; cualquier recurso con coste requiere autorización previa.
- Probar tres identidades y tres organizaciones, lecturas/escrituras permitidas y denegadas, revocación de pertenencia/sesión, reintentos, concurrencia, incidencias, auditoría y restauración.
- Reconciliar el historial de migraciones remoto y verificar backup/restauración antes de cualquier migración remota.
- Mantener PR #195 en borrador y sin merge hasta autorización expresa.


### Revisión complementaria de superficies frontend y CI — 28-11-2026

- **CI #797 verificada:** run `46088362929`, commit `eb8fefe03013b6dce887463f7566edcc44988cd4`, resultado `success` en los dos jobs PostgreSQL 16 y 17.6. Se completaron sintaxis JS, contrato Pages, batería automatizada y cadena completa de migraciones/pruebas SQL.
- **MEDIO — separación visual insuficiente entre demo y backend real:** `frontend/operation-center.html` presenta el encabezado `DEMO SINTÉTICA`, pero la misma página incluye un panel autenticado que consulta operaciones reales y permite crear borradores persistentes en Supabase. El propio panel explica que no es una demo y que la acción persiste; no se ha observado una omisión de autenticación/RLS en la ruta revisada. El riesgo es de comprensión y uso accidental: la página mezcla dos modos con efectos distintos. Antes de piloto debe separarlos visual y operativamente, y advertir junto al formulario que crea datos persistentes. No se ha modificado la interfaz en esta revisión.
- **MEDIO — dos adaptadores de Auth/REST:** `frontend/js/operation-center.js` implementa directamente login, refresh, consultas, escrituras y logout; `frontend/js/operation-center-private.js` utiliza `supabase-browser-client.js`. Son superficies distintas (conexión de operaciones reales frente a piloto sintético), pero mantienen lógica duplicada de sesión y peticiones. No se ha demostrado una vulnerabilidad por ello; sí existe riesgo de divergencia de controles y mantenimiento. Evaluar una capa compartida sin mezclar los permisos ni los modos de datos.
- **COMPROBADO — frontera Pages:** el test `pages-public-private-boundary.test.mjs` exige que `operation-center-private.html` y sus recursos no entren en el artefacto público; el centro privado de pruebas no está en la allowlist pública. La página pública `operation-center.html` sí forma parte del artefacto.

Estos dos hallazgos de interfaz/adaptadores se añaden a los gates de W-019. No cambian el dictamen **UNRESOLVED para datos reales** ni autorizan la activación del proyecto remoto.


### Verificación de la corrección de interfaz — 28-11-2026

- Se modificó únicamente el texto de `frontend/operation-center.html`: la cabecera ahora identifica `DEMO LOCAL · BACKEND REAL SEPARADO`; el panel explica que consulta datos reales protegidos por RLS; el formulario y su botón identifican expresamente la escritura persistente en Supabase y mantienen la advertencia de no usar datos empresariales reales antes de habilitar el piloto.
- Se amplió `tests/pages-public-private-boundary.test.mjs` para exigir esos avisos. CI #803, run `46089244801`, commit `55933452c3ea210aabc1aece3c8b78d1d710fdde`: success en PostgreSQL 16 y 17.6; ambos jobs completaron la batería, Pages contract y migraciones.
- Alcance: corrección de comunicación/prevención de error. No añade una barrera técnica server-side ni demuestra que el backend real esté disponible. Supabase permanece INACTIVE y el dictamen para datos reales sigue UNRESOLVED.


### Incidencia de CI y corrección — 28-11-2026

- CI #802 falló en ambos jobs durante `Check JavaScript syntax`, por una expresión regular mal escapada introducida en `tests/pages-public-private-boundary.test.mjs` al añadir la aserción de cabecera. Los logs identifican `SyntaxError: Invalid regular expression flags` en la línea 13.
- Se sustituyó esa expresión por una comprobación literal `String.includes`; no se cambió la aplicación ni se relajó el criterio del test. CI #803 pasó en PostgreSQL 16 y 17.6 sobre el código corregido.
- CI #804 pasó en PostgreSQL 16 y 17.6 sobre el checkpoint documental posterior. La ejecución #802 fallida queda registrada como fallo real y corregido, no como éxito.


### Unificación del cliente Supabase y validación — 28-11-2026

- Ambos centros usan ahora `createSupabaseBrowserClient` desde `frontend/js/supabase-browser-client.js`. El centro público importa configuración pública y cliente común; el centro privado también usa el mismo cliente para login, registro, refresh, REST y logout. Se retiraron las implementaciones directas de `fetch` para Auth/REST de ambos módulos.
- La renovación usa `refreshSession` del cliente común y no adjunta el access token anterior en `Authorization`; el refresh token se envía en el cuerpo de la petición. El logout común mantiene el token activo durante la construcción de la petición, aplica AbortController con 10 segundos y permite informar por separado el cierre local y la revocación remota.
- `supabase-browser-client.js` y `supabase-public-config.js` se incorporaron a la allowlist pública. La prueba comprueba que la configuración contiene clave `sb_publishable_` y no `sb_secret_` ni `service_role`. La clave publishable ya estaba expuesta en el JS del centro público antes de esta consolidación; no se ha introducido una clave secreta.
- CI #816, run `46090336032`, commit `c9a9c42b822c66474ec28ecde05b155431795738`: **success** en PostgreSQL 16 y 17.6; batería completa, contrato Pages y cadena completa de migraciones/pruebas SQL.
- Incidencias intermedias transparentadas: #807 y #809–#813 fallaron por contratos de test que todavía exigían la clave hardcoded o el adaptador directo anterior; #808 falló por una regex inválida introducida en un test; #814 exigía logout por fetch directo; #815 exigía versiones antiguas de caché. Se localizaron las causas en los logs y se actualizaron los tests para comprobar el cliente común. #816 es la primera ejecución completa posterior a esas correcciones y pasó.
- Límite: CI no ejecuta Supabase Auth/GoTrue real. La revocación de sesión real sigue sin verificarse mientras FIA-CO esté INACTIVE. Esta unificación no cambia RLS, RPC ni permisos.


### Endurecimiento del generador de configuración pública — 28-11-2026

- Se corrigió `scripts/render-supabase-public-config.mjs`: las claves JWT legacy ya no se aceptan solo por tener tres segmentos. El generador decodifica el payload base64url y exige `role === 'anon'`; rechaza `service_role` antes de escribir el archivo. Las claves nuevas `sb_publishable_` siguen admitidas.
- Se añadió una prueba ejecutable aislada que copia el generador a un directorio temporal, comprueba que un JWT `service_role` se rechaza sin crear archivo y que un JWT `anon` sí puede generar configuración. No modifica la configuración real del repositorio.
- CI #818 (generador) y #819 (prueba) terminaron en **success** en PostgreSQL 16 y 17.6; #819 validó el HEAD `7e013b394c2efc9244558d211eb47814eba544f7`.
- Esto cierra el hallazgo del generador, no autoriza el uso de credenciales privilegiadas en navegador ni sustituye la auditoría independiente.


### Verificación final del generador — CI #820 (28-11-2026)

- CI #820, run `46090817810`, commit `35a495b1ab9a4ef31e7e01ffcfc5e44f8c03831c`: **success** en PostgreSQL 16 y 17.6.
- La batería automatizada y la cadena completa de migraciones/pruebas SQL pasaron en ambos motores; incluye el test aislado del generador que rechaza JWT `service_role` y acepta JWT `anon` sin tocar la configuración real.
- Se mantiene el límite: esto no es una prueba de Auth/GoTrue real ni una revisión independiente.


### Revisión adversarial — destinatario de notificaciones y organización suspendida — 28-11-2026

- **Hallazgo MEDIO:** `notifications_recipient_select` exigía acceso al expediente y `private.is_org_member(recipient_organization_id)`. El helper solo comprueba que la fila de membresía esté activa; no comprueba `organizations.status`. Una identidad con membresía activa en dos empresas podía conservar acceso al expediente por la empresa activa y leer también notificaciones dirigidas a la empresa suspendida.
- **Corrección preparada en rama W-019:** la política ahora exige que la organización destinataria esté activa y que la membresía del usuario en ella siga activa. Las notificaciones generales con `recipient_organization_id IS NULL` mantienen el acceso de participantes autorizado por `can_access_operation`.
- **Prueba:** con una identidad multiempresa y una organización suspendida, la notificación dirigida a esa organización queda invisible; la notificación dirigida a la otra organización activa sigue visible.
- **CI #854**, run `46099542759`, commit `7b4418baa9086821af722bd9912f2d613b987e52`: **success** en PostgreSQL 16 y 17.6, incluyendo la cadena completa de migraciones y la prueba SQL.
- **Límite:** corrección no desplegada ni aplicada al proyecto remoto, que sigue INACTIVE. Esta revisión es interna y estática más pruebas de integración efímeras; no es auditoría independiente ni pentest.


### Delimitación de Storage — evidencia física frente a metadatos — 28-11-2026

- **COMPROBADO en los archivos frontend revisados:** no existe flujo de subida/descarga de archivos ni generación de URLs firmadas en `operation-center-private.js`, `operation-center.js` o `operation-center-private.html`.
- **COMPROBADO en el esquema local revisado:** `operation_evidence` contiene metadatos; el acceso cliente a `storage_path` está revocado. El trigger valida fotografías vinculadas a seller/carrier/buyer y el estado de su organización. El tipo genérico `document` permite registrar metadatos compartidos bajo RLS y acceso al expediente.
- **NO VERIFICABLE EN REMOTO:** no se ha encontrado definición local de bucket ni policies `storage.objects` en las migraciones revisadas y Supabase FIA-CO permanece INACTIVE. No se puede afirmar que exista almacenamiento físico configurado o que los objetos estén protegidos.
- **Riesgo residual antes de piloto:** el registro de metadatos no demuestra que el objeto exista, corresponda al expediente o esté protegido por tenant. Antes de habilitar archivos hay que implementar bucket privado, autorización servidor, path no controlado libremente por cliente, políticas de objetos y pruebas de aislamiento y revocación.
- No se ha creado ni modificado ningún bucket, objeto, policy ni URL firmada. Dictamen para datos reales permanece **UNRESOLVED**.


### Prueba negativa de RPC SECURITY DEFINER de inventario — 28-11-2026

- **Control verificado en PostgreSQL efímero:** un usuario con rol manager en una organización distinta no puede llamar a `record_inventory_movement` ni `reserve_inventory_item` sobre un artículo de otra empresa. Ambas RPC deben rechazar con `INVENTORY_FORBIDDEN`.
- CI #868, run `46100336630`, commit `bc3f7513788909db6d1daed4c3e1d9cf93bec380`: success en PostgreSQL 16 y 17.6; el log confirma el marcador `CROSS-ORGANIZATION INVENTORY RPC WRITES DENIED: PASS`.
- Se contrastó el rol CEO: la migración `20261114170000_bind_ceo_membership_to_l3_authority.sql` ya lo incluye en `private.is_inventory_manager`; no se encontró un fallo vigente y no se cambió esa función.
- El comportamiento de inventario para empresas suspendidas permanece sin decidir y sin cambios. No confundir las pruebas efímeras con una verificación del proyecto Supabase remoto.


### Vista de stock — prueba runtime de aislamiento — 28-11-2026

La batería SQL ejecutada como `authenticated` exige que un manager de otra organización obtenga cero filas desde `public.inventory_stock`. La vista conserva `security_invoker=true`, por lo que el resultado debe respetar RLS de las tablas base. CI #873, run `46100500960`, commit `d76d16b3d9553d5134c92ed960f90eae33bb3bb0`: success en PostgreSQL 16 y 17.6. La prueba es efímera y no sustituye la verificación remota.


### Cobertura de todas las RPC SECURITY DEFINER de inventario — 28-11-2026

La prueba de aislamiento entre empresas se amplió a `release_inventory_reservation`, completando el conjunto junto a `record_inventory_movement` y `reserve_inventory_item`. Un manager de otra empresa debe recibir `INVENTORY_FORBIDDEN` al intentar liberar una reserva ajena. Se usa una reserva fixture estable y se restaura con el propietario. La vista `inventory_stock` también devuelve cero filas para la empresa ajena. CI #879, run `46100697588`, commit `0fceefcf6dee3f5dd6fe92450bf51abd95028f6e`: success en PostgreSQL 16 y 17.6. Sin cambios remotos; la semántica de inventario suspendido sigue pendiente.
