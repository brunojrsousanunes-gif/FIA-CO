# FIA&CO — traspaso operativo entre asistentes

**Actualizado:** 28-11-2026.  
**Repositorio:** `brunojrsousanunes-gif/FIA-CO`.  
**Rama de trabajo vigente:** `work/fia-co-foundation-2026-11-28`.  
**Commit base observado de `main`:** `cff58ae24fdd5faa1449fac29bdc0f6e32a646b8`.

> ## Empieza siempre por el estado actual
>
> Lee primero [ESTADO_ACTUAL_DEL_PROYECTO.md](ESTADO_ACTUAL_DEL_PROYECTO.md). Es la referencia operativa principal para el estado, los riesgos, las prioridades y el siguiente paso.
>
> Antes de cualquier respuesta o actuación sobre FIA&CO, vuelve a comprobar GitHub: HEAD de `main` y de la rama de trabajo, PR abiertas, diffs, workflows/CI y estado de Supabase cuando corresponda. Este documento y cualquier SHA aquí citado son referencias fechadas, no sustituyen la comprobación en vivo.

## 1. Orden de lectura

1. [Estado actual del proyecto](ESTADO_ACTUAL_DEL_PROYECTO.md) — fuente principal del estado operativo.
2. [Mapa maestro](PROJECT-MAP.md) — localización de módulos y relaciones.
3. [Catálogo documental](DOCUMENTATION-CATALOG.md) — fuentes y jerarquía documental.
4. [Registro de trabajo](WORK-REGISTER.md) — tareas, dependencias y evidencias.
5. [Registro de decisiones](DECISION-LOG.md) — límites duraderos.
6. [README](../../README.md) — entrada general.
7. [Skill principal](../../skills/fia-co-project/SKILL.md) y [reglas operativas](../../skills/fia-co-project/references/operating-rules.md).
8. [Skill de seguridad](../../skills/fia-co-security-review/SKILL.md) si afecta seguridad, permisos, privacidad, secretos o integraciones.

## 2. Objetivo del producto y límites

FIA&CO es una plataforma B2B para coordinar operaciones entre vendedor, transportista y comprador: acuerdo → preparación → seguimiento → entrega → incidencia/revisión si procede → cierre.

FIA&CO coordina operaciones, estados, evidencias, responsabilidades, costes y trazabilidad. No es prestamista, entidad financiera, custodio ni garante; no recibe, custodia ni mueve fondos. Pagos reales y proveedores regulados solo se consideran disponibles cuando existan integración, controles, contrato y revisión legal verificables.

## 3. Estado anterior y advertencia histórica

El contenido que sigue en este archivo después de esta sección conserva contexto de continuidad anterior, pero varias de sus referencias a la PR #185, ramas, SHAs y prioridades corresponden al corte del 14-11-2026 y están **obsoletas como estado actual**. No las uses para decidir qué rama integrar ni qué tarea ejecutar. Para ello manda el documento de estado actual y la comprobación viva de GitHub.

La documentación antigua se conserva deliberadamente como contexto histórico; no se elimina por estar desactualizada.

## 4. Límites operativos

- No fusionar a `main`, desplegar producción, cambiar datos o configuración remota, reactivar Supabase ni aplicar migraciones remotas sin autorización expresa y específica.
- No borrar ramas, PR, documentos legales, contratos, modelos comerciales ni funciones con posible valor futuro sin comparar y justificar.
- No confundir demo, simulación, CI efímero y funcionamiento real.
- No usar datos empresariales reales en pruebas hasta superar los gates de seguridad, privacidad y recuperación.
- No afirmar que una capacidad está terminada solo porque exista un archivo, interfaz o test aislado.

## 5. Método de continuación

1. Verificar el estado vivo.
2. Interpretar la intención y el alcance autorizado.
3. Revisar código, configuración, datos, documentación y dependencias reales.
4. Especificar requisitos, reglas de negocio, contratos, riesgos, criterios de aceptación, pruebas y reversión.
5. Trabajar en rama aislada.
6. Ejecutar pruebas pertinentes y auditoría independiente.
7. Registrar commit, pruebas, resultados y riesgos residuales.
8. Actualizar estado, registro y traspaso.
9. Detenerse ante un bloqueo real o una autorización necesaria.

**Última actualización de este índice:** 28-11-2026.


## 6. Contexto histórico conservado — corte 14-11-2026

### Repositorio y PR anteriores
- La rama de integración de aquel corte era `integration/fia-co-verified-snapshot-2026-11-14`.
- La PR #185 estaba abierta como borrador; no estaba fusionada.
- La PR #171 se cerró sin fusionar después de incorporar selectivamente mejoras de seguridad a #185. Su rama se conservó en la última comprobación; no borrarla sin autorización.
- La PR #184 requería comparación con #185. No cerrarla hasta inspeccionar contenido exclusivo y presentar resultado.
- La rama `main` se observó entonces en SHA `63ec6df05fb5a24fa12a83de5989b617bae3a22d`; ese SHA es histórico y no debe usarse como HEAD vigente.

### CI y vistas previas anteriores
- Workflow histórico: [43602202278](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/43602202278), completado con éxito en PostgreSQL 16 y 17.6 para el commit `7a923d713a1f2d8cf6f4ae54fd5deae8910573d3`.
- Otros runs históricos: [43601816440](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/43601816440) y [43601293253](https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/43601293253).
- Aquellas pruebas no deben presentarse como CI del SHA actual.
- La integración Cloudflare generó una vista previa de rama para #185: [integration-fia-co-verified.fia-co.pages.dev](https://integration-fia-co-verified.fia-co.pages.dev). Era una vista previa, no una fusión a `main` ni una publicación deliberada de producción. No se pudo certificar el coste exacto desde facturación.
- El workflow de GitHub Pages consultado en el corte actual solo se activa por push a `main` o ejecución manual; no por push ordinario a la rama de trabajo.

### Cambios de seguridad integrados selectivamente en la línea #185
- El estado heredado de demo en `frontend/js/unified-app.js` pasó a `sessionStorage`, con clave de sesión, en vez de persistencia `localStorage`.
- Se añadieron pruebas para almacenamiento y contrato de seguridad.
- `config/security-prepilot.json` distingue política de prepiloto y runtime no verificado.
- Se documentó que el log en memoria es demo/test, no auditoría productiva persistente.
- `tests/security-skill-alignment.test.mjs` se incluyó en `scripts/run-mvp-tests.sh`.
- Revisión histórica: [security-review-2026-11-14.md](../security-review-2026-11-14.md).

### Límites duraderos ya documentados
- No fusionar ninguna rama de integración a `main` sin autorización expresa.
- No aplicar migraciones ni cambiar datos de Supabase remoto sin autorización específica.
- No borrar contratos de compraventa, documentos legales, modelos comerciales, estrategias o funciones con valor futuro.
- No borrar ramas o cerrar PRs que puedan contener mejoras exclusivas sin comparar antes.
- No confundir demo, simulación, pruebas CI y funcionamiento real.
- No afirmar que el piloto con tres empresas reales está validado: esa prueba seguía pendiente en el corte histórico.
- La separación financiera documentada en #185 era por organización titular de la operación; no describirla como tres contabilidades independientes.

### Mapa de áreas utilizado en el corte anterior
- Producto y requisitos: documentos especializados de `docs/`.
- Interfaz: `frontend/`.
- Lógica de negocio: `core/`.
- Configuración: `config/`.
- Persistencia y seguridad de datos: `supabase/`.
- Verificación: `tests/` y `.github/workflows/`.
- Reglas de trabajo: `skills/`.
- El [mapa maestro](PROJECT-MAP.md) contiene rutas y enlaces detallados. No deducir que una función está activa solo porque exista una pantalla, archivo de configuración o documento.

### Próximos trabajos que figuraban en el corte de 14-11-2026
Estos puntos se conservan únicamente como historial y deben reconciliarse con el estado actual:
1. Comparar #184 frente a #185 y preservar contenido exclusivo útil.
2. Verificar el flujo con tres identidades y organizaciones independientes en entorno de prueba.
3. Revisar PR #127 y su protección de búsquedas/memoria sensibles.
4. Catalogar documentos legales y activos comerciales sin eliminarlos.
5. Reconciliar la matriz histórica de consolidación con el estado real de #185.
6. Revisar Supabase remoto en modo lectura antes de proponer cualquier migración.

### Método de continuación histórico
1. Consultar el HEAD real de la rama y el estado de la PR correspondiente.
2. Leer mapa y reglas de la Skill.
3. Inspeccionar código, configuración, pruebas y referencias de la tarea.
4. Identificar dependencias, duplicidades, riesgos, costes y alcance autorizado.
5. Hacer el cambio mínimo y reversible.
6. Ejecutar pruebas en el commit resultante y revisar los checks exactos.
7. Actualizar traspaso y registro solo con resultados comprobados.
8. Informar qué se cambió y qué no.

Este bloque conserva el contexto previo para evitar pérdida de información. Sus estados, prioridades y referencias temporales no prevalecen sobre el documento de estado actual.

## Traspaso vigente — 28-11-2026

- Continuar en work/fia-co-foundation-2026-11-28. Código integrado validado en 434320f1ec57e5f9adb98f05bc8e4b53d97db030; checkpoint documental 7201f623f76bb04c4dcf2a674804477cff4579d4.
- PR de integración/CI: [#195](https://github.com/brunojrsousanunes-gif/FIA-CO/pull/195), sigue en borrador y no debe fusionarse.
- CI #793 y #794 pasaron en PostgreSQL 16 y 17.6. El primer fallo #792 fue una aserción heredada obsoleta y quedó corregida.
- PR #192 y #194 se mantienen abiertas; no se fusionaron.
- Supabase FIA-CO sigue INACTIVE. No reactivar, reparar, aplicar migraciones ni escribir datos sin autorización específica.
- Siguiente tarea: revisión de seguridad independiente del diff integrado; después, cuando exista un entorno aislado autorizado, probar revocación Auth runtime y reconciliar historial remoto.

### PR #187 revisada

- No integrar en W-019: cambia solo CSS, su rama está dirty y atrasada, y main contiene un ajuste visual posterior del mismo expediente. Mantenerla abierta para rebase/revisión visual independiente.


## Traspaso actualizado — 28-11-2026 (CI #797)

- Rama: `work/fia-co-foundation-2026-11-28`; último commit comprobado: `eb8fefe03013b6dce887463f7566edcc44988cd4`.
- CI #797: success en PostgreSQL 16 y 17.6. Run: https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/46088362929
- Revisión estática frontend: Pages excluye el centro privado; el centro público mezcla simulación local y panel autenticado con escrituras persistentes. Riesgo MEDIO de confusión, sin bypass Auth/RLS observado. Corregir la distinción visual/operativa antes del piloto.
- Dos adaptadores frontend Auth/REST duplican parte del comportamiento; evaluar centralización prudente sin unir modos sintético/real.
- La auditoría interna ampliada está en `docs/SECURITY-AUDIT-SUPABASE-2026-11-18.md`; no equivale a auditoría independiente.
- Supabase sigue INACTIVE. No reactivar ni modificar remoto, no aplicar migraciones, no crear cuentas ni usar datos reales.
- Siguiente paso: corregir en rama aislada la ambigüedad de la página pública y evaluar el cliente común; repetir CI. Mantener PR #195 en borrador, sin merge. Revisión independiente y prueba runtime Auth siguen siendo gates.


## Continuación posterior a CI #803 — 28-11-2026

- HEAD de trabajo validado: `55933452c3ea210aabc1aece3c8b78d1d710fdde`.
- CI #803: success en PostgreSQL 16 y 17.6. https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/46089244801
- La página pública distingue la demo local del panel Supabase real; el formulario y el botón advierten de la escritura persistente y del bloqueo de uso de datos empresariales reales antes del piloto. El test Pages exige los avisos.
- Esta es una barrera informativa, no técnica. No se modificaron RLS/RPC ni se desactivaron escrituras; no utilizar el backend real hasta completar gates y autorización.
- Próximo trabajo: evaluar cliente Auth/REST común, mantener los límites de datos, conseguir revisión independiente y preparar entorno Auth aislado. Supabase sigue INACTIVE; no reactivar ni modificar remoto.


### Nota de CI — 28-11-2026

- #802 falló por una regex inválida en el nuevo test de interfaz; logs confirmaron `SyntaxError: Invalid regular expression flags` en ambos motores.
- El test se corrigió mediante comparación literal. #803 pasó sobre código corregido y #804 sobre documentación posterior, PostgreSQL 16 y 17.6.
- No tomar #802 como éxito ni omitir esta incidencia en futuras revisiones.


## Traspaso — cliente común y CI #816 (28-11-2026)

- HEAD de código verificado: `c9a9c42b822c66474ec28ecde05b155431795738`.
- CI #816: success en PostgreSQL 16 y 17.6. https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/46090336032
- Ambos centros comparten `supabase-browser-client.js`; no mantienen llamadas directas de Auth/REST. El refresh no usa bearer caducado; logout común tiene timeout de 10 segundos.
- La allowlist Pages incluye el cliente común y la configuración publishable; los tests impiden claves secret/service_role.
- Los fallos #807–#815 fueron localizados y corregidos en tests heredados, regex y versiones de caché. No ocultar esos fallos al resumir.
- Supabase sigue INACTIVE; Auth real no probado. No activar ni modificar remoto. PR #195 sigue borrador y sin merge.
- Siguiente paso: revisión estática final del diff tras refactor, auditoría independiente y entorno aislado para Auth runtime. No usar datos empresariales reales.


## Nota de seguridad adicional — 28-11-2026

- El generador de configuración pública ya valida el rol JWT legacy: únicamente `anon`; rechaza `service_role` y no escribe salida. Se añadió test en directorio temporal para ambos casos.
- CI #818 y #819: success en PostgreSQL 16 y 17.6; HEAD #819: `7e013b394c2efc9244558d211eb47814eba544f7`.
- No se modificó configuración remota ni credenciales de FIA-CO.


### Última verificación — CI #820 (28-11-2026)

- HEAD `35a495b1ab9a4ef31e7e01ffcfc5e44f8c03831c`; CI #820 success en PostgreSQL 16 y 17.6.
- Batería completa, Pages contract, migraciones y prueba de generador JWT pasaron. Run: https://github.com/brunojrsousanunes-gif/FIA-CO/actions/runs/46090817810
- No reactivar ni modificar Supabase remoto. Auditoría independiente y Auth runtime siguen pendientes.
## Continuación verificada — 28-11-2026

- Revisión adversarial detectó una aplicación incompleta del ciclo de vida de organización: usuarios con membresía activa podían mantener rutas operativas cuando su organización estaba suspendida/cerrada.
- Corrección aditiva en `20261115110000_enforce_active_organization_operation_access.sql`, con pruebas negativas de lectura, aceptación de invitación, gestión y acceso financiero.
- Se preservaron accepted_by, L3 y la frontera de EXECUTE del helper interno.
- CI #829 (run `46093843119`) success en PostgreSQL 16 y 17.6, HEAD `aabd80e33d121cca290087e931230758a2579db7`.
- Fallos #822–#828 fueron investigados, corregidos y no se presentan como éxitos.
- Supabase remoto continúa INACTIVE; no se reactivó, no se aplicó SQL ni se escribieron datos. PR #195 continúa draft y sin merge; main y producción intactas.

Siguiente revisión: invitaciones revocadas, membresías múltiples, inventario y aislamiento por empresa, storage, notificaciones, revocaciones y concurrencia. Mantener sin datos reales y no cerrar W-019 hasta completar revisión independiente y gates pendientes.

### Continuación verificada — 28-11-2026

La comprobación del ciclo de vida se amplió a `private.organization_has_trust_level`, porque las confirmaciones y la confianza compartida dependen de ese helper. Se preservó la lógica de autorización L3 y revocación; una empresa suspendida no puede mantener capacidad de confirmación por el mero hecho de conservar una membresía activa. Pruebas adicionales cubren confirmación activa/L3, suspensión posterior e invitación revocada. CI #839 pasó en PostgreSQL 16 y 17.6. Supabase remoto sigue INACTIVE, sin SQL aplicado ni Auth real; PR #195 sigue en borrador y sin merge.

### Continuación verificada — evidencia y pendientes — 28-11-2026

La carga de evidencia fotográfica por rol ahora requiere que la organización de ese rol esté activa. Se probó que una cuenta con acceso al expediente por otra empresa activa no puede cargar una foto en nombre de la empresa suspendida. CI #843 pasó en PostgreSQL 16 y 17.6. Quedan sin modificar dos asuntos que requieren definición/verificación: permisos de inventario para empresas suspendidas y políticas Storage reales (no encontradas en las migraciones revisadas; remoto INACTIVE).

### Continuación verificada — separación de identidades — 28-11-2026

La aceptación de papeles queda vinculada a identidades humanas distintas: una cuenta miembro de varias empresas no puede aceptar dos papeles en la misma operación. El control se ejecuta tras el bloqueo de la operación para serializar intentos concurrentes y mantiene la idempotencia del mismo papel. Prueba y CI #847 pasaron en PostgreSQL 16 y 17.6. Pendientes: política de inventario para empresas suspendidas, Storage real, Auth/GoTrue y auditoría independiente.

### Continuación verificada — carreras multi-sesión — 28-11-2026

La batería de concurrencia incluye ahora aceptación simultánea de dos papeles por la misma identidad: una única aceptación queda confirmada. También siguen pasando la carrera de reservas de inventario y la revocación de membresía durante una transición. CI #852 pasó en PostgreSQL 16 y 17.6. Siguen pendientes Storage real, política de inventario suspendido y Auth/GoTrue.


### Continuación verificada — aislamiento de notificaciones por organización — 28-11-2026

- Hallazgo: la política de lectura de notificaciones comprobaba membresía activa del destinatario, pero no el estado de la organización destinataria. En cuentas con varias membresías podía existir visibilidad de avisos de una empresa suspendida mediante el acceso al expediente obtenido por otra empresa activa.
- Corrección en rama aislada: `notifications_recipient_select` ahora exige membresía activa y organización destinataria activa; los avisos generales con destinatario NULL siguen visibles para participantes con acceso válido.
- Prueba SQL positiva/negativa añadida al ensayo de tres empresas.
- CI #854 / run `46099542759`: **success** en PostgreSQL 16 y 17.6. Commit de código: `7b4418baa9086821af722bd9912f2d613b987e52`.
- No se ha tocado main, producción ni Supabase remoto. PR #195 sigue abierta en borrador y sin merge.
- Siguiente: continuar el aislamiento de otras superficies y revisar Storage; mantener sin cambios la regla de inventario suspendido hasta disponer de decisión funcional. Auth real y auditoría independiente siguen siendo gates.


### Revisión de Storage y evidencia — 28-11-2026

No hay flujo de subida/descarga ni URL firmada en los módulos frontend revisados. `operation_evidence` es actualmente metadato; `storage_path` no se expone al cliente y las fotografías tienen validación de rol/organización, pero no se ha localizado bucket ni política `storage.objects`. No afirmar que la evidencia física está integrada. Supabase sigue INACTIVE y no se ha modificado. Mantener Storage como gate previo al piloto: bucket privado, policies por empresa/expediente, ruta validada por servidor y pruebas de aislamiento/revocación. No crear ni activar recursos sin autorización.


### Límite pendiente — consumo de notificaciones

Los triggers backend insertan avisos en `operation_notifications`, pero los módulos de Centro de Operaciones revisados no los consultan ni muestran. No se encontró policy RLS UPDATE para `read_at`; el grant de columna por sí solo no habilita la actualización bajo RLS. La lectura por destinatario activo está corregida y CI #854 la valida. Mantener la bandeja y el marcado como pendiente funcional; no abrir permisos ni construir UI sin especificación.


### Continuación verificada — inventario entre empresas — 28-11-2026

La prueba de inventario ahora comprueba que un manager de otra empresa no puede llamar a `record_inventory_movement` ni `reserve_inventory_item` contra un artículo ajeno; ambas RPC SECURITY DEFINER deben devolver `INVENTORY_FORBIDDEN`. CI #868 pasó en PostgreSQL 16 y 17.6 (run `46100336630`), con marcador explícito de denegación. La función de autorización ya incluye `ceo` desde la migración `20261114170000`; no se modificó. No resolver por inferencia la política de inventario de empresas suspendidas.


### Verificación adicional — vista de existencias

La prueba de aislamiento de inventario incluye ahora `public.inventory_stock`: un manager de otra empresa no ve filas a través de la vista, además de no poder leer tablas base ni ejecutar movimientos/reservas cruzados. CI #873 pasó en PostgreSQL 16 y 17.6 (run `46100500960`). Mantener pendiente únicamente la semántica de inventario para empresas suspendidas.


### Verificación completa de las RPC de inventario

La batería ya comprueba denegación entre empresas para movimiento, reserva y liberación de reserva. La prueba usa una reserva fixture estable y la libera después como propietario para no alterar el balance de stock. La vista `inventory_stock` también queda cubierta frente a lectura cruzada. CI #879 pasó en PostgreSQL 16 y 17.6 (run `46100697588`). La política de inventario para empresas suspendidas sigue sin definición y no se modifica.


## Traspaso operativo — 09-12-2026

### Estado vivo consultado

- PR #192 abierta; HEAD `1323b7224938a67c48bcb2852b456aae856d342f`; CI run #985 SUCCESS en PostgreSQL 16 y 17.6.
- PR #194 abierta en draft; HEAD `a68f2778f9844d1c20ccb008c993d8e07ab66318`; CI run #791 SUCCESS en PostgreSQL 16 y 17.6.
- PR #195 abierta en draft; rama `work/fia-co-foundation-2026-11-28`; HEAD de código anterior al nuevo commit documental `765539a84ede45c12f1f78942320427ff492e08d`; CI run #883 SUCCESS en PostgreSQL 16 y 17.6.
- Commit documental añadido el 09-12: `2c3bd7770a6c0dd61ebc421cf72f632ce284e76e`. SDD nuevo verificado desde GitHub. No se encontró CI para ese commit.
- Supabase FIA-CO está `ACTIVE_HEALTHY`, PostgreSQL 17.6. Historial remoto: 22 migraciones.

### Hallazgos que condicionan el trabajo

- Nueve funciones públicas SECURITY DEFINER son ejecutables por authenticated; revisar cada cuerpo, validación de actor, alcance y permisos. No revocar EXECUTE de forma masiva: son RPC de aplicación y la autorización debe evaluarse función por función.
- `private.synthetic_cleanup_runs` tiene RLS desactivado, pero no concede permisos directos a anon/authenticated. Endurecimiento pendiente, sin evidencia de exposición por permisos de cliente.
- Tres tablas privadas tienen RLS activado sin policies y sin grants de cliente; mantenerlas cerradas.
- 48 índices aparecen sin uso registrado; no eliminarlos sin análisis.
- No se modificó el ajuste de protección frente a contraseñas filtradas por decisión del propietario.
- El registro y el Centro de Operaciones siguen centrados en organizaciones/operaciones sintéticas. La RPC de borrador tripartito existe, pero la interfaz no la utiliza. No hay invitación empresarial independiente localizada.

### Próximo paso técnico

1. Continuar W-019 con comparación exacta de las 22 migraciones remotas frente a la cadena de la rama y revisión de los cuerpos/grants de las nueve RPC SECURITY DEFINER.
2. Mantener el SDD nuevo como especificación, no como función implementada.
3. Iniciar W-020 en la rama aislada: alta empresarial, invitación revocable de un solo uso y conexión de expediente real, con pruebas negativas y datos sintéticos.
4. Mantener bloqueados merge, despliegue, SQL/migraciones remotas, cambios Auth/Storage/RLS remotos y uso con datos reales.
