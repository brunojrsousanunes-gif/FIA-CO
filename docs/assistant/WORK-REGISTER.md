# FIA&CO — registro de trabajo

**Actualizado:** 05-12-2026.  
Este registro es la cola operativa compartida. Verificar cada estado contra GitHub, CI, código y entorno antes de actuar.

> **Prioridad actual:** W-019 mantiene la consolidación de seguridad y base técnica; W-031 dirige la integración funcional de alta empresarial y expediente tripartito. W-001 a W-018 se conservan como tareas históricas o especializadas; sus estados deben revalidarse antes de ejecutarlas. No se descarta ninguna por el hecho de no ser prioritaria hoy.

## Estados permitidos

- **PENDIENTE:** todavía no iniciado.
- **EN REVISIÓN:** recopilando evidencia, sin cambios destructivos.
- **EN CURSO:** trabajo autorizado en ejecución.
- **BLOQUEADO:** falta una decisión, acceso o requisito imprescindible.
- **VERIFICADO:** resultado comprobado con evidencia identificada.
- **APLAZADO:** decisión consciente de no priorizar ahora.
- **CERRADO:** trabajo terminado y verificado; incluir evidencia.

No marcar como VERIFICADO por haber editado un archivo o creado un commit.

## Prioridad vigente

| ID | Prioridad | Trabajo | Estado | Condición para cerrar |
|---|---|---|---|---|
| W-019 | Crítica | Consolidar las bases del proyecto: estado, inventario de PR, contratos, migraciones y plan de integración aislada | EN CURSO | Estado actualizado; diffs clasificados; SDD en `SDD-FOUNDATION-CONSOLIDATION.md` refinada con evidencia; integración aislada; pruebas completas y auditoría independiente. No requiere merge ni cambios remotos. |
| W-031 | Alta | Alta empresarial y expediente tripartito integrado | EN CURSO | Integración inicial en rama aislada; CI #996 / run 47459762878 success en PostgreSQL 16 y 17.6. Pendientes: creación real de empresa, autoridad, conexión del expediente y trazabilidad unificada. Sin merge ni cambios remotos. |

## Cola histórica y tareas especializadas conservadas

Las tareas se mantienen para no perder contexto. Sus estados históricos no sustituyen una comprobación actual.

| ID | Prioridad | Trabajo | Estado histórico | Condición / nota |
|---|---|---|---|---|
| W-001 | Alta | Comparar PR #184 con #185 y detectar contenido exclusivo útil | PENDIENTE | Comparación de commits y archivos; clasificar antes de cerrar o retirar nada. Revalidar si sigue siendo relevante. |
| W-002 | Alta | Verificar CI de cambios de seguridad y aislamiento multiempresa integrados en #185 | VERIFICADO en corte anterior | Run 43602202278 pasó en PostgreSQL 16 y 17.6 para SHA histórico; no representa HEAD actual. |
| W-003 | Alta | Probar flujo con tres identidades y organizaciones separadas | PENDIENTE | Pruebas aisladas, datos sintéticos, permisos permitidos y denegaciones. |
| W-004 | Media | Revisar PR #127 y protección de búsquedas/memoria sensibles | PENDIENTE | Inspeccionar diff, dependencias, pruebas y valor exclusivo; conservar lo útil. |
| W-005 | Media | Auditar documentos legales, contratos y activos comerciales | PENDIENTE | Inventario con estado y referencias; ninguna eliminación por defecto. |
| W-006 | Media | Reconciliar matriz histórica de consolidación con #185 | PENDIENTE | Actualización trazable; no asumir que #185 sigue siendo la línea vigente. |
| W-007 | Alta antes de piloto real | Revisar Supabase remoto en modo lectura y planificar migraciones | EN REVISIÓN en corte 18-11 | Comprobado el 05-12: ACTIVE_HEALTHY, 22 migraciones aplicadas y 0 Edge Functions desplegadas. Solo lectura; no aplicar cambios sin autorización específica. |
| W-008 | Media | Verificar arquitectura de recuperación y distinguir módulos demo de capacidades integradas | EN REVISIÓN | El backup local usa SHA-256 sin clave: checksum contra corrupción accidental, no autenticación ni cifrado. Restauración real no probada; no usar como backup de producción. |
| W-009 | Media | Crear navegación maestra y comprobar enlaces de continuidad documental | VERIFICADO en corte anterior | El resultado histórico no valida los enlaces añadidos después. |
| W-010 | Alta | Reconciliar espacios empresariales, departamentos, roles y permisos configurables con la estructura existente | EN REVISIÓN en PR #194 | Inventario de tablas, RLS, funciones, consumidores y pruebas; reutilizar organizaciones y pertenencias existentes; no crear duplicidades. |
| W-011 | Alta | Diseñar el circuito humano obligatorio entre asistentes FIA&CO y la IA Maestra | PENDIENTE | Probar que no existe canal IA-a-IA; envío iniciado por personal FIA&CO autenticado, con selección mínima, autorización y auditoría. Dirección de arquitectura documentada en PR #194. |
| W-012 | Alta | Diseñar y reconciliar acceso Premium de responsables desde dispositivos seguros | EN REVISIÓN en PR #194 | Auditar Auth, sesiones, permisos, derecho Premium, registro/revocación de dispositivos, cifrado y pasarela humana. Centro de Alta y Seguridad de Dispositivos aplazado hasta estructurar seguridad de IA Maestra; no implementarlo ahora. |
| W-013 | Alta | Diseñar propuesta Premium basada en seguridad demostrable, automatización y ROI | EN REVISIÓN en PR #194 | Definir panel de confianza, catálogo/límites de automatización, línea base, fórmulas ROI y costes; validar sin promesas ni precios inventados. |
| W-014 | Crítica antes de piloto con datos reales | Reconciliar migraciones de seguridad de PR #192 con Supabase remoto y cerrar brechas de autorización/privilegios | EN REVISIÓN en W-019 | Las diez migraciones se integraron en PR #195 y la cadena completa pasó en PostgreSQL 16/17.6 efímero. 150700 se envolvió en BEGIN/COMMIT. Reconciliación del historial remoto pendiente: Supabase INACTIVE, sin acceso al historial actual. No ejecutar db push/repair ni SQL remoto. |
| W-015 | Alta antes de futuras pruebas integradas | Mantener identidades y escenarios sintéticos versionados fuera de Supabase remoto | EN REVISIÓN en PR #195 | Fixture JSON y catálogo documental integrados; synthetic-fixture-contract pasó en CI #793. No se han creado cuentas Auth ni sembrado Supabase remoto. |
| W-016 | Alta | Retirada segura de registros sintéticos heredados en Supabase | VERIFICADO según evidencia histórica 18-11 | Se documentó la eliminación de 6 organizaciones y 3 operaciones sintéticas y la retirada autorizada de una cuenta secundaria, conservando otra cuenta. No se ha probado restauración de backup; no inferir estado remoto actual. |
| W-017 | Media-baja | Corregir cierre de sesión y confirmar revocación remota desde Centro de Operaciones | EN REVISIÓN en PR #195 | Ambas rutas de logout limpian sesión local; la ruta backend ahora espera revocación remota, aplica timeout e informa si no se confirma. Test de contrato pasó en CI #793. Prueba runtime Auth pendiente mientras Supabase esté INACTIVE. |
| W-018 | Baja / defensa en profundidad | Activar RLS en el registro interno private.synthetic_cleanup_runs sin abrir acceso cliente | EN REVISIÓN en PR #195 | Script y prueba de contrato integrados; CI #793 pasó. No se ejecutó el script de limpieza ni se modificó Supabase remoto. La decisión de activar RLS remoto sigue separada. |

## Reglas de ejecución

1. Resolver primero tareas críticas y dependencias.
2. Antes de cada tarea, comprobar que no se haya completado ya por otro commit o PR.
3. Identificar qué se conserva, qué se modifica y qué no se toca.
4. No abrir tareas de pago si existe una alternativa segura sin coste.
5. No hacer varias acciones de riesgo en una sola autorización ambigua.
6. Para cambios destructivos, presentar antes el identificador de PR/archivo y un resumen; esperar autorización individual.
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

## Historial

- **28-11-2026:** se establece W-019 como prioridad activa de consolidación. Se recuperan y conservan W-010 a W-018 a partir de la documentación de PR #194; no se consideran completadas ni se descartan.

### Evidencia de continuación W-019 — 28-11-2026

- Rama de trabajo comprobada: HEAD da5c46c217f59663949be7acef944c6114b237c5; 15 commits por delante y 0 por detrás de main. Los cambios actuales son documentales.
- PR #192 y #194 siguen abiertas y sin fusionar. PR #195 permanece en borrador. CI conjunto #793 y #794 pasó en PostgreSQL 16 y 17.6.
- Diff comparado: 39 archivos en #192, 19 en #194; el script scripts/run-mvp-tests.sh es el único archivo común. Deben conservarse las seis pruebas nuevas, tres de cada PR.
- El workflow usa psql -f sin transacción automática por archivo. La migración 150700 necesita BEGIN/COMMIT explícitos antes de integrarse; 150100 es una sola sentencia DDL.
- Los módulos de alta progresiva y requisitos documentales son políticas puras, no conectadas a Auth, formularios, invitaciones o persistencia.
- Supabase remoto continúa INACTIVE; no se ha escrito ni reactivado.

Siguiente paso: revisión de seguridad independiente del diff integrado; después, cuando exista un entorno aislado autorizado, probar revocación Auth runtime y reconciliar el historial remoto. Mantener sin cambios main, producción y Supabase remoto.

### Evidencia final W-019 — 28-11-2026

- Commit de código validado: 434320f1ec57e5f9adb98f05bc8e4b53d97db030; checkpoints documentales/auditoría 7201f623f76bb04c4dcf2a674804477cff4579d4 y a5789645c5ded7064b10549077b90162cbcbc2fb. CI #793, #794 y #795 pasaron. En el último checkpoint: 23 commits ahead, 0 behind main; 64 archivos en el diff.
- PR #195 abierta en borrador, sin merge; #192 y #194 permanecen abiertas y sin merge. #187 sigue abierta pero se excluye por CSS obsoleto y rama dirty.
- CI #793 y #794 pasaron en PostgreSQL 16 y 17.6: batería MVP y cadena completa de migraciones. Se verificaron también los tres tests adicionales y los seis tests heredados de las dos PR.
- Correcciones: transacción explícita de 150700 y logout backend con revocación remota esperada y resultado informado.
- Supabase remoto INACTIVE y sin modificaciones. W-019 continúa EN CURSO hasta revisión de seguridad independiente.

### Revisión PR #187 — 28-11-2026

- Único cambio: frontend/css/home-production.css (+100/-0). Su rama está 1 ahead/2 behind y mergeable=false/dirty.
- main tiene un commit posterior que ya integra el expediente demo y un bloque de estilos diferente. No se copió la variante de #187 para evitar sobrescribir el diseño actual.


### Continuación W-019 — revisión frontend y CI #797 (28-11-2026)

- HEAD de la rama tras el addendum de auditoría: `eb8fefe03013b6dce887463f7566edcc44988cd4`.
- CI #797 (run `46088362929`) completó con `success` los jobs PostgreSQL 16 y 17.6; todos los pasos finalizaron correctamente.
- Revisión de `operation-center.html`, `operation-center-private.html`, `operation-center.js`, `operation-center-private.js`, `supabase-browser-client.js`, allowlist Pages y test de frontera público/privado.
- Hallazgo MEDIO: la página pública presenta una cabecera general de demo sintética, pero incluye un panel autenticado que lee datos reales y crea borradores persistentes. El panel sí advierte que persiste y no es demo; no se ha observado bypass de Auth/RLS. Antes de piloto, distinguir modos visual y operativamente junto a las acciones persistentes.
- Hallazgo MEDIO: existen dos implementaciones de Auth/REST frontend; una directa en `operation-center.js` y otra común utilizada por el centro privado. Evaluar reutilizar adaptador sin mezclar entornos ni permisos.
- Frontera Pages comprobada: el centro privado y sus recursos quedan excluidos del artefacto público por allowlist y test.
- Supabase remoto continúa INACTIVE; no se han realizado cambios remotos.

W-019 sigue EN CURSO. Siguiente paso: especificar y corregir la separación de modos de la página pública en la rama aislada, revisar si el cliente común puede reutilizarse sin regresiones, y mantener auditoría independiente/entorno Auth como gates. No merge ni despliegue.


### W-019 — corrección de frontera visual y CI #803 (28-11-2026)

- Commit verificado: `55933452c3ea210aabc1aece3c8b78d1d710fdde`.
- `frontend/operation-center.html` distingue ahora la demo local del backend real, identifica la escritura persistente y prohíbe expresamente introducir datos empresariales reales antes de habilitar el piloto.
- `tests/pages-public-private-boundary.test.mjs` comprueba la presencia de las advertencias.
- CI #803, run `46089244801`: success en PostgreSQL 16 y 17.6; ambos jobs y todos los pasos completados.
- No se alteró lógica de negocio, permisos, RLS, migraciones ni Supabase remoto.
- Sigue pendiente evaluar una capa Auth/REST común entre superficies, revisión de seguridad independiente y prueba runtime Auth en entorno aislado.


### Incidencia y cierre de CI de documentación — 28-11-2026

- CI #802 falló en ambos jobs por `SyntaxError: Invalid regular expression flags` en la nueva aserción del test Pages. Causa: escape incorrecto de la barra de cierre de una expresión regular.
- Corrección: se reemplazó por `String.includes` literal. CI #803 pasó en PostgreSQL 16 y 17.6 con el código corregido.
- CI #804 pasó en ambos motores para el checkpoint documental `975a43ec0f75ac7974092c99fcf58f59478c6516`.
- No se ocultó ni se dio por válido el run #802; su fallo y corrección quedan trazados.


### W-019 — cliente Supabase compartido y CI #816 (28-11-2026)

- Commit funcional comprobado: `c9a9c42b822c66474ec28ecde05b155431795738`.
- Los centros público y privado comparten `supabase-browser-client.js` para Auth/REST; se eliminaron las llamadas directas a `fetch` de ambos módulos. Se mantiene la separación entre demo local, backend real y piloto sintético.
- Refresh común no adjunta el access token caducado; logout común espera revocación con timeout de 10 s. Las pruebas verifican ambos contratos.
- Configuración pública y cliente común añadidos a la allowlist Pages; prueba valida que solo se publica clave `sb_publishable_`, nunca `sb_secret_`/service_role.
- CI #816, run `46090336032`: success en PostgreSQL 16 y 17.6, con batería automatizada y cadena completa de migraciones.
- Fallos intermedios #807–#815 fueron causados por tests desactualizados frente a la centralización, un regex mal escapado y versiones antiguas de caché; causas confirmadas en logs y tests actualizados. No se ocultaron.
- No se cambió RLS/RPC ni Supabase remoto. Auth runtime y auditoría independiente siguen pendientes.


### W-019 — generador de configuración pública endurecido y CI #819 (28-11-2026)

- `render-supabase-public-config.mjs` decodifica JWT legacy y solo permite `role: anon`; `service_role` se rechaza antes de escribir. `sb_publishable_` sigue permitido.
- Test temporal ejecutable verifica rechazo de service_role sin crear salida y aceptación de anon sin alterar el config real.
- CI #818 y #819 pasaron en PostgreSQL 16 y 17.6; #819 valida HEAD `7e013b394c2efc9244558d211eb47814eba544f7`.
- No se han cambiado credenciales del proyecto ni se ha tocado Supabase remoto.


### W-019 — CI #820 verificada (28-11-2026)

- HEAD de código/documentación: `35a495b1ab9a4ef31e7e01ffcfc5e44f8c03831c`.
- CI #820, run `46090817810`: success en PostgreSQL 16 y 17.6; batería completa y migraciones superadas.
- Incluye prueba temporal del generador de configuración pública: JWT service_role rechazado antes de escritura; JWT anon aceptado.
- Supabase remoto no se ha activado ni modificado.
### W-019 — revisión adversarial de estado de organización — 28-11-2026

- Estado: CORRECCIÓN IMPLEMENTADA EN RAMA AISLADA; CI VERDE.
- Hallazgo: el estado de organización `suspended/closed` no se aplicaba uniformemente a acceso/gestión de operaciones, aceptación de invitaciones, roles operativos y lectura financiera.
- Migración: `supabase/migrations/20261115110000_enforce_active_organization_operation_access.sql`.
- Funciones corregidas: `private.can_access_operation`, `private.can_manage_operation`, `private.has_operation_role`, `private.is_org_finance_manager`, `public.accept_operation_invitation`.
- Se conservaron los controles de rol aceptado, `accepted_by`, L3 y la revocación de EXECUTE del helper interno.
- Pruebas: `tests/three-company-postgres-integration.sql` y `tests/company-inventory-mvp.test.mjs`.
- CI #829 / run `46093843119`, commit `aabd80e33d121cca290087e931230758a2579db7`: success en PostgreSQL 16 y 17.6.
- Fallos intermedios #822–#828 investigados y corregidos; no se contabilizan como éxitos.
- Sin cambios en main, producción o Supabase remoto. PR #195 sigue draft y sin merge.
- Riesgo residual: falta probar Auth/GoTrue real, estado remoto, storage, notificaciones, revocaciones runtime y auditoría independiente.
- Próximo: seguir la matriz adversarial de acceso multiempresa; no abrir una nueva funcionalidad ni cerrar W-019 todavía.

### W-019 — ampliación de revisión adversarial — 28-11-2026

- Se extendió el gate de organización activa al helper central `private.organization_has_trust_level`, para cubrir también rutas indirectas como `private.can_submit_operation_confirmation` y los gates de confianza compartida.
- Se preservó el último evento L3 autorizado, la autoridad vigente y la revocación posterior; el endurecimiento no puede borrar esos controles previos.
- Nuevas pruebas: confirmación permitida con empresa activa y L3 válido; confirmación denegada tras suspender la empresa; invitación revocada no legible ni aceptable.
- CI #839 / run `46094523062`: success en PostgreSQL 16 y 17.6, cadena completa y pruebas SQL.
- CI #833–#838 fueron fallos intermedios investigados en logs y corregidos; no se cuentan como éxitos.
- Supabase remoto permanece INACTIVE; PR #195 sigue draft, sin merge. W-019 continúa abierto.

### W-019 — evidencia por rol y pendientes de ciclo de vida — 28-11-2026

- La validación `private.validate_evidence_role` ahora exige organización activa para fotos de seller/carrier/buyer. El tipo `document` mantiene el flujo compartido, protegido por RLS y acceso al expediente.
- Prueba adversarial: usuario multiempresa accede al expediente por su empresa activa, pero no puede cargar evidencia como la empresa suspendida. Prueba positiva de carga con empresa activa incluida.
- CI #843 / run `46094844880`: success en PostgreSQL 16 y 17.6.
- PENDIENTE: definir si una empresa suspendida conserva lectura/gestión de inventario. `is_inventory_manager` y lectura por membresía no aplican hoy el estado de organización; no se modifican sin una regla funcional expresa.
- PENDIENTE: no se encontró configuración de buckets/policies Storage en las migraciones revisadas; carga física y acceso a objetos requieren comprobación separada en entorno activo.
- Sin cambios en main ni Supabase remoto; PR #195 draft. W-019 sigue abierto.

### W-019 — identidad humana única para los tres roles — 28-11-2026

- Se detectó que el test ya exigía tres accepted_by distintos, pero la RPC no impedía que una persona miembro de varias empresas aceptase dos papeles.
- Se añadió guard en `accept_operation_invitation` tras bloquear la operación: una identidad no puede aceptar otro papel si ya aceptó uno distinto. Las llamadas concurrentes quedan serializadas por el bloqueo existente. Reintento del mismo papel conserva idempotencia.
- Prueba multiempresa: misma persona acepta seller y se deniega buyer; la segunda participación sigue invitada.
- CI #847 / run `46095113083`: success en PostgreSQL 16 y 17.6.
- Pendiente: regla de inventario para organizaciones suspendidas y políticas Storage reales; Supabase remoto INACTIVE. W-019 continúa abierto.

### W-019 — prueba concurrente de separación de roles — 28-11-2026

- Se añadió carrera real con dos sesiones que intentan aceptar seller/buyer con la misma identidad multiempresa mientras la fila de operación está bloqueada.
- Verificado: ambas sesiones esperan; al liberar el bloqueo, una acepta y la otra recibe `IDENTITY_ALREADY_BOUND_TO_ANOTHER_ROLE`; queda un único papel aceptado por identidad.
- CI #852 / run `46095599459`: success en PostgreSQL 16 y 17.6. Siguen pasando las carreras de reserva de inventario y revocación de membresía ya existentes.
- Fallos #849–#851 fueron de fixture del ensayo, investigados y corregidos.
- Pendiente: Storage real, semántica de inventario en empresas suspendidas y Auth/GoTrue remoto. W-019 abierto.


### W-019 — aislamiento de notificaciones por organización suspendida — 28-11-2026

- Hallazgo: la política `notifications_recipient_select` comprobaba `private.is_org_member(recipient_organization_id)`, que valida la membresía activa pero no el estado de la organización destinataria. Una identidad con varias membresías podía seguir viendo avisos dirigidos a una organización suspendida si mantenía acceso al expediente por otra organización activa.
- Corrección aislada en `supabase/migrations/20261115110000_enforce_active_organization_operation_access.sql`: la política ahora exige simultáneamente membresía activa y organización destinataria con `status='active'`. Los avisos generales con destinatario NULL conservan el acceso de participantes autorizados.
- Prueba negativa/positiva añadida a `tests/three-company-postgres-integration.sql`: la misma identidad no ve el aviso de su organización suspendida y sí ve el aviso de su otra organización activa.
- CI #854, run `46099542759`, commit `7b4418baa9086821af722bd9912f2d613b987e52`: **success** en PostgreSQL 16 y 17.6; batería, contrato Pages y cadena completa de migraciones/pruebas SQL.
- Alcance: corrección de la política en rama aislada. No se ha aplicado a Supabase remoto ni desplegado. PR #195 sigue draft y sin merge; main permanece intacta.
- Pendientes: decisión funcional sobre inventario de empresas suspendidas, políticas Storage reales, Auth/GoTrue aislado y auditoría independiente.


### W-019 — delimitación de Storage y evidencia física — 28-11-2026

- Revisión de `frontend/js/operation-center-private.js`, `frontend/js/operation-center.js` y `frontend/operation-center-private.html`: no se encontró flujo de subida, descarga ni generación de URL firmada para archivos.
- En las migraciones y documentación revisadas no se localizó definición de bucket ni políticas `storage.objects`. La tabla `operation_evidence` es un registro de metadatos; su columna `storage_path` no es legible por el rol cliente.
- El trigger de evidencia valida las fotos por rol/organización activa; el tipo genérico `document` conserva la inserción compartida de metadatos bajo acceso al expediente. Esto no demuestra que exista un objeto almacenado ni que su ruta esté protegida por Storage.
- Dictamen: Storage físico **NO IMPLEMENTADO / NO VERIFICABLE EN REMOTO**. No crear buckets ni políticas ni reactivar Supabase como parte de esta revisión.
- Antes de habilitar cargas reales: definir bucket privado, políticas de lectura/escritura/borrado por organización y expediente, vinculación servidor del path a la evidencia y pruebas de acceso cruzado, URL firmada y revocación.


### W-019 — estado real de la capa de notificaciones — 28-11-2026

- COMPROBADO: triggers SQL generan filas en `operation_notifications` para eventos operativos (confirmaciones, aceptación, incidencias y selección de logística).
- COMPROBADO: los dos módulos del Centro de Operaciones revisados no consultan esa tabla ni presentan una bandeja de avisos.
- COMPROBADO: hay permiso de columna para actualizar `read_at`, pero no se ha localizado una policy RLS de UPDATE para notificaciones; por tanto, no afirmar que el marcado de lectura esté operativo.
- ESTADO: generación backend existente; consumo visual y ciclo de lectura pendientes. No ampliar permisos ni crear UI sin especificación funcional. La política de lectura por organización activa sí queda endurecida y probada en CI #854.


### W-019 — pruebas de escritura de inventario entre empresas — 28-11-2026

- Se añadieron pruebas negativas con un usuario `manager` de la empresa compradora que intenta operar sobre un artículo de la empresa vendedora.
- Las RPC SECURITY DEFINER `record_inventory_movement` y `reserve_inventory_item` deben responder `INVENTORY_FORBIDDEN`; la prueba comprueba que la seguridad no depende solo de RLS de las tablas.
- CI #867 ya pasó en PostgreSQL 16 y 17.6; CI #868, run `46100336630`, commit `bc3f7513788909db6d1daed4c3e1d9cf93bec380`: **success** en ambos motores. El log muestra `CROSS-ORGANIZATION INVENTORY RPC WRITES DENIED: PASS`.
- Revisión de roles: la migración `20261114170000_bind_ceo_membership_to_l3_authority.sql` ya incluye `ceo` en `private.is_inventory_manager`; no existía el desajuste que parecía mostrar la migración inicial y no se cambió esa función.
- La regla de inventario para empresas suspendidas sigue sin modificarse; requiere decisión funcional separada.


### W-019 — aislamiento runtime de la vista de stock — 28-11-2026

- Se amplió la prueba multiempresa para comprobar que un manager de otra organización obtiene cero filas también desde `public.inventory_stock`, no solo desde las tablas base.
- La aserción se ejecuta bajo `authenticated`; la vista mantiene `security_invoker=true` y debe respetar RLS de artículos/movimientos/reservas.
- CI #873, run `46100500960`, commit `d76d16b3d9553d5134c92ed960f90eae33bb3bb0`: **success** en PostgreSQL 16 y 17.6. El bloque completo de aislamiento, inserción directa y RPCs SECURITY DEFINER pasó.


### W-019 — tercera RPC de inventario y revocación de reserva — 28-11-2026

- Se completó la cobertura de las tres rutas de escritura SECURITY DEFINER: un manager de otra empresa no puede registrar movimientos, crear reservas ni liberar/cerrar reservas de inventario ajeno.
- Para probar `release_inventory_reservation` se creó una reserva fixture con ID estable; el intento cruzado debe devolver `INVENTORY_FORBIDDEN` y después el propietario la libera para no contaminar los balances del resto de pruebas.
- CI #879, run `46100697588`, commit `0fceefcf6dee3f5dd6fe92450bf51abd95028f6e`: **success** en PostgreSQL 16 y 17.6; marcador `CROSS-ORGANIZATION INVENTORY RPC WRITES DENIED: PASS`.
- El ensayo cubre también la vista `inventory_stock` y las tablas base. No se ha modificado la política pendiente de empresas suspendidas.


## Reconciliación de numeración y continuidad de tareas de PR #196

La PR #196 reutilizó identificadores W-010 a W-020 que ya tenían otros significados en el registro histórico de W-019. Para evitar colisiones, esta rama conserva íntegros W-001 a W-019 del registro consolidado y reasigna únicamente las tareas que llegaron desde #196:

| ID canónico | ID antiguo en #196 | Trabajo | Estado de partida |
|---|---|---|---|
| W-020 | W-010 | Base de colaboración solo-first sin cuenta, evidencias privadas y panel de propietario | EN CURSO |
| W-021 | W-019 | Límites globales de abuso para endpoints de invitados | PENDIENTE |
| W-022 | W-020 | Cuota total y retención de evidencias por operación | PENDIENTE |
| W-023 | W-016 | Limpieza segura de reservas de evidencias de invitado abandonadas | VERIFICADO en la rama #196; revalidar en esta integración |
| W-024 | W-017 | Limpieza periódica de operaciones sin actividad | PENDIENTE |
| W-025 | W-018 | Carrera de revocación al crear borradores tripartitos | VERIFICADO en PR #192, CI run 47453033994 |
| W-026 | W-011 | Validación Deno y flujo de invitados en Supabase local | PENDIENTE |
| W-027 | W-012 | Prueba con tres identidades y organizaciones independientes | PENDIENTE |
| W-028 | W-013 | Avisos inteligentes configurables | PENDIENTE |
| W-029 | W-014 | Búsqueda federada de empresas, proveedores y productos públicos | PENDIENTE |
| W-030 | W-015 | IA secundaria como escudo entre IA local e Internet | PENDIENTE |

Los identificadores antiguos se conservan aquí solo como referencia de procedencia. No se modifican las PR originales ni se reescribe su historial.

### W-031 — Alta empresarial y expediente tripartito integrado

- Prioridad: Alta.
- Estado: EN CURSO.
- Objetivo: conectar el alta de una cuenta con la creación/vinculación segura de una empresa y con un expediente compartido entre vendedor, transportista y comprador.
- Alcance de integración:
  - Mantener como base el HEAD de PR #192: `1323b7224938a67c48bcb2852b456aae856d342f`.
  - Incorporar el módulo de colaboración solo-first de PR #196, incluida la Edge Function, invitaciones con enlace + PIN, sesiones temporales, eventos y evidencias privadas.
  - Incorporar los selectores de incorporación progresiva de PR #194 como políticas puras, sin atribuirles autenticación, verificación ni persistencia.
  - Mantener la RPC existente `create_operation_draft` para expedientes con tres organizaciones reales y distintas.
- Evidencia inicial comprobada:
  - El registro actual de cuenta usa Supabase Auth y solicita acceso a una organización sintética; no crea una empresa real.
  - La RPC tripartita existe en la base de #192, pero el recorrido de alta empresarial no está conectado a ella.
  - La colaboración invitada de #196 requiere autoridad CEO/zone-manager verificada; no se debe conceder esa autoridad automáticamente al registrarse.
  - La rama #196 no tiene type-check Deno ni prueba E2E local acreditados en su HEAD actual.
- No tocar: `main`, web pública desplegada, PR #192/#194/#195/#196 y Supabase remoto.
- Cambios de esta primera integración: incorporar archivos de colaboración y pruebas de #196; añadir módulos de incorporación progresiva y sus pruebas; reconciliar este registro.
- Pendiente antes de considerar funcional el alta empresarial: diseñar y validar una migración nueva para creación de organización, membresía inicial de mínimo privilegio y estado de verificación pendiente; conectar UI/Auth; validar permisos y reintentos.
- Pendiente antes de considerar cerrado el expediente: recorrido completo con tres organizaciones e identidades independientes, o flujo invitado equivalente; pruebas de entrega, evidencias, incidencias, revocación y cierre.
- Limitación de herramienta: el entorno de trabajo no tiene Supabase CLI instalado. No se inventará una migración ni se aplicará DDL remoto; la migración de alta empresarial queda pendiente hasta poder generarla con el CLI en un entorno local.
- Commit / PR: se registrará tras la integración y CI. Sin PR nueva todavía.
- Riesgos residuales: Deno check, ejecución local de migraciones, Auth runtime, Storage real, verificación de autoridad, cuotas/retención y pruebas multiempresa.


### Evidencia de integración inicial W-031 — 05-12-2026

- Commit funcional: `8740dc7f105cc05497732f052d37b19a85c1b3c4`.
- Base exacta: HEAD de PR #192 `1323b7224938a67c48bcb2852b456aae856d342f`.
- Incorporación: 27 rutas de código/pruebas de PR #196 y 6 rutas de PR #194; los archivos compartidos se tomaron desde la diferencia de #196 respecto de #192, sin sobrescribir la base con la rama divergente #195.
- Reconciliación documental: se mantienen W-001 a W-019 de la línea #195; las tareas reutilizadas por #196 se mapean a W-020…W-030; esta integración queda como W-031.
- CI GitHub Actions #996 / run `47459762878`: **success** en PostgreSQL 16 y 17.6. SHA probado: `8740dc7f105cc05497732f052d37b19a85c1b3c4`.
- Pasos superados en ambos motores: sintaxis JavaScript, contrato de Pages público, batería automatizada, cadena completa de migraciones, integración de inventario, tres empresas, colaboración invitada (SQL), concurrencia de inventario/huéspedes y consistencia financiera.
- Revisión manual de configuración de invitaciones: `verify_jwt = false` es necesario para admitir sesiones de invitado; las acciones de propietario validan el JWT mediante Supabase Auth dentro de la Edge Function. La prueba contractual verifica ambas condiciones.
- Límites comprobados: la subida de evidencia queda en cuarentena (`pending_scan`, `not_processed`); no existe antivirus ni limpieza EXIF, y el propietario no recibe descarga hasta existir copia saneada y estados `clean/stripped`.
- Límite funcional comprobado: los eventos invitados se guardan en `operation_guest_events`; la RPC revisada no los incorpora a `operation_audit_events` ni ejecuta por sí sola las transiciones estándar de confirmación/estado. La colaboración está vinculada al mismo `operation_id`, pero aún no es una trazabilidad unificada.
- Alta empresarial pendiente: el registro actual de Auth sigue solicitando acceso a una empresa sintética. El espacio solo-first solo carga organizaciones reales ya activas y exige autoridad CEO/zone-manager verificada. No se ha implementado creación de organización ni asignación inicial de membresía en el alta.
- Supabase remoto comprobado en lectura: `ACTIVE_HEALTHY`, 22 migraciones aplicadas y 0 Edge Functions desplegadas. No se ejecutó SQL, migración, despliegue ni escritura remota.
- Las PR #192, #194, #195 y #196 siguen abiertas con sus HEAD originales; ninguna fue modificada. No se abrió una PR nueva.
- Limitaciones de validación: el CI no ejecuta Deno type-check ni una pila Supabase local completa. La CLI no está instalada en el entorno; el intento de invocarla mediante npx agotó el tiempo disponible. No se creó una migración nueva ni se inventó su nombre.
- Estado W-031: **EN CURSO**. El CI verde valida la integración inicial, no el recorrido empresarial completo.

Siguiente etapa W-031:
1. Preparar con Supabase CLI local la migración de registro empresarial: organización, perfil, primera membresía de mínimo privilegio, solicitud de verificación pendiente e idempotencia.
2. Conectar el alta de Auth y la interfaz sin convertir una declaración del usuario en autoridad CEO verificada.
3. Definir el descubrimiento/invitación segura de las otras dos empresas y conectar la RPC `create_operation_draft` al recorrido real.
4. Unificar los eventos invitados con la trazabilidad estándar y definir cómo afectan a confirmaciones y estados, con pruebas negativas de revocación.
5. Ejecutar Deno check y pruebas runtime en entorno local aislado antes de proponer una PR.
