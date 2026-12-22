# FIA&CO — START HERE (entrada obligatoria para asistentes y colaboradores)

> **Lee este archivo primero.** Es el punto único de entrada para orientarte en el repositorio. Después sigue el orden indicado; no empieces por una rama, un PR o un archivo elegido al azar.

**Última revisión:** 2026-12-11  
**Repositorio:** `brunojrsousanunes-gif/FIA-CO`  
**PR documental de organización:** [#219](https://github.com/brunojrsousanunes-gif/FIA-CO/pull/219)  
**Rama documental:** `docs/fia-co-repository-governance`  
**Rama de integración tomada como referencia:** `work/fia-co-business-access-tripartite-integration`  
**HEAD de referencia:** `e82b486c5909c4d55812d7fbd118ac31d7d9c4e8`

## 1. Qué es FIA&CO

Plataforma B2B para coordinar y dejar constancia de operaciones entre tres partes: vendedor, transportista y comprador. No es una entidad financiera ni debe describirse como financiadora, custodio o garante de dinero.

El flujo de producto prioritario es:

`alta de usuario → solicitud de empresa → aprobación manual del CEO → empresa y miembros autorizados → expediente tripartito → seguimiento → entrega → incidencias → cierre y auditoría`.

Ese es el objetivo que debe verificarse. No presupongas que está terminado porque exista una pantalla, una función o una prueba aislada.

**Objetivo principal no negociable:** conseguir una web desplegada y utilizable y un flujo empresarial implementado de extremo a extremo. La documentación, inventarios y auditorías son herramientas para llegar ahí; no son el producto ni deben convertirse en el trabajo principal.

### Prioridad de ejecución
1. Hacer funcionar en el entorno previsto el registro, el inicio de sesión y la solicitud de alta empresarial.
2. Verificar que la aprobación manual del CEO crea la empresa y solo concede participación básica.
3. Completar la operación real tripartita con vendedor, transportista y comprador, cada uno con su identidad y permisos.
4. Completar seguimiento, confirmaciones, entrega, incidencias, resolución y cierre.
5. Validar evidencias y seguridad antes de permitir su descarga o uso real.
6. Solo después, abordar invitaciones de expansión, automatizaciones, marketplace e IA.

**Regla de avance:** cada fase debe terminar con una prueba conectada al entorno de destino autorizado y con la web funcionando. CI aislado es necesario, pero no sustituye la comprobación de la web y de Supabase reales.

## 2. Lee los documentos en este orden

1. **Este archivo:** reglas de orientación y contexto mínimo.
2. [PROJECT-HANDOFF.md](PROJECT-HANDOFF.md): estado, decisiones, restricciones y continuidad más reciente.
3. [PROJECT-MAP.md](PROJECT-MAP.md): índice de carpetas, módulos y documentos.
4. [REPOSITORY-INVENTORY-2026-12-11.md](REPOSITORY-INVENTORY-2026-12-11.md): inventario de lo inspeccionado y límites de la revisión.
5. [ARCHITECTURE-AND-FLOW-MAP.md](ARCHITECTURE-AND-FLOW-MAP.md): cómo se conectan las piezas y cuál es el flujo esperado.
6. [WORK-REGISTER.md](WORK-REGISTER.md): tareas, prioridad, estado y criterio de cierre.
7. [CLEANUP-CANDIDATES.md](CLEANUP-CANDIDATES.md): elementos por revisar antes de proponer retirada.
8. [DOCUMENTATION-CATALOG.md](DOCUMENTATION-CATALOG.md): búsqueda por materia.

Después, lee el [skill de proyecto](../../skills/fia-co-project/SKILL.md) y sus [reglas operativas](../../skills/fia-co-project/references/operating-rules.md). Para seguridad, lee también el [skill de revisión de seguridad](../../skills/fia-co-security-review/SKILL.md).

## 3. Identifica el estado con estas etiquetas

Usa siempre una etiqueta clara al describir funciones, tareas y hallazgos:

- **COMPROBADO:** observado directamente en el código, configuración o resultado de una prueba concreta. Indica rama, SHA, ruta o ejecución.
- **PROBABLE:** interpretación razonable, pero falta una prueba que la confirme.
- **PENDIENTE:** trabajo necesario que aún no se ha completado.
- **NO VERIFICABLE:** no hay acceso o evidencia suficiente para comprobarlo.
- **EN PRUEBAS:** existe implementación y se está validando; no equivale a operativo.
- **FUTURO:** idea o capacidad aplazada, no necesaria para el primer flujo.
- **REVISAR:** posible duplicidad, contradicción o implementación cuyo uso no está claro.
- **CANDIDATO A RETIRAR:** solo tras comprobar que está sustituido, sin consumidores y sin valor legal/histórico, y con autorización expresa.

No uses “terminado”, “integrado”, “seguro” u “operativo” sin indicar qué se ha probado y dónde.

## 4. Jerarquía para resolver dudas

No todas las fuentes demuestran lo mismo:

1. Para saber qué ocurre en producción: inspección actual del despliegue y servicios reales.
2. Para saber si una prueba pasó: resultado de CI vinculado al SHA exacto y alcance de esa prueba.
3. Para saber qué código existe: archivo leído en una rama y SHA concretos.
4. Para saber qué se pretende construir: especificación vigente y decisiones aprobadas.
5. Para entender por qué se tomó una decisión: documentos históricos, que no demuestran el estado actual.
6. Para ideas futuras: propuestas y notas de producto.

Si dos fuentes discrepan, registra la discrepancia. No elijas una silenciosamente ni conviertas una intención en un hecho.

## 5. Decisiones y límites que no se deben romper

- El propietario del proyecto es el CEO. La concesión de permisos de administrador requiere su autorización expresa.
- Las primeras empresas requieren aprobación manual del CEO. Las invitaciones son para expansión posterior.
- El sistema de invitaciones está deliberadamente separado del núcleo. **No unifiques los proyectos Supabase ni sus bases de datos por comodidad.** Primero define y prueba el intercambio mínimo, autenticado, autorizado, revocable y auditable.
- No copies datos sensibles entre sistemas si no son necesarios y no existe autorización.
- No coloques claves de servicio ni secretos en el navegador, repositorio, capturas o documentación.
- No borres archivos, ramas, commits, PR, migraciones ni documentos por antigüedad o por parecido de nombres.
- No fusiones ramas, despliegues, cambies producción, apliques migraciones remotas ni alteres permisos/datos remotos sin autorización expresa y específica.
- No generes costes ni contrates servicios.
- Usa datos sintéticos en pruebas y demostraciones.
- Conserva documentos legales, contratos, decisiones y evidencia histórica aunque queden fuera del MVP.

## 6. Cómo investigar una función antes de clasificarla

Sigue la cadena completa, no te quedes en el nombre del archivo:

`pantalla → script/cliente → llamada HTTP/RPC/Edge Function → autorización → tabla/política/migración → prueba → despliegue`.

Para cada función registra:
- nombre y propósito;
- archivos y rutas;
- datos que crea/lee/modifica;
- sistema y proyecto al que pertenece;
- quién puede usarla y cómo se valida;
- dependencias y consumidores;
- pruebas existentes y resultado;
- estado real (código, test, integración, producción);
- duplicidades o riesgos;
- decisión propuesta y evidencia.

Un test unitario, SQL o sintético no demuestra por sí solo que el recorrido funcione conectado. Una migración escrita no demuestra que esté aplicada. Un archivo de configuración no demuestra qué valores usa el despliegue.

## 7. Cómo mantener este sistema de documentación

- Este archivo es la entrada principal; no dupliques aquí inventarios completos.
- `PROJECT-HANDOFF.md` guarda el corte actual y las decisiones de continuidad.
- `WORK-REGISTER.md` es la cola de trabajo. Cada tarea tiene ID, prioridad, estado, evidencia y criterio de cierre.
- `PROJECT-MAP.md` es el índice de rutas y materias.
- `REPOSITORY-INVENTORY-*.md` guarda cortes de inventario fechados; no reescribas un corte histórico para aparentar que siempre fue actual.
- `ARCHITECTURE-AND-FLOW-MAP.md` describe las relaciones y contratos.
- `CLEANUP-CANDIDATES.md` registra propuestas de retirada; nunca ejecuta eliminaciones.
- `DOCUMENTATION-CATALOG.md` facilita encontrar documentos.
- Al cambiar una decisión, actualiza el registro de decisiones o el handoff y enlaza la evidencia.
- Al cerrar una tarea, registra el SHA, prueba, entorno y resultado. Si no se verificó, déjala abierta.
- Mantén los enlaces relativos y comprueba que apuntan a archivos existentes.

## 8. Primera tarea al retomar el proyecto

1. Comprueba el estado actual de la PR #219 y sus pruebas.
2. Lee el HEAD actual de la rama de integración; no asumas que sigue en el SHA de referencia.
3. Continúa el inventario de ramas, PR, archivos, dependencias y pruebas por lotes.
4. Prioriza el flujo alta → aprobación CEO → participación → expediente tripartito → entrega → incidencias → cierre.
5. Investiga el puente entre los dos sistemas sin unificarlos.
6. Presenta cada candidato a retirada con evidencia y espera autorización antes de eliminar.

**Regla final:** antes de actuar, di qué has comprobado, qué no puedes comprobar y qué archivo/entorno vas a tocar. Después verifica el resultado real y actualiza este sistema de continuidad.

 
## Comprobación de publicación y entornos — 2026-12-11

- La configuración JS servida por `https://fia-co.pages.dev/js/supabase-public-config.js` apunta al proyecto ET (`etttredbkbcgqwciipls`). La clave es `sb_publishable_`, no una clave secreta. **No cambiar el destino de producción.**
- La rama de integración tiene FSQ como configuración versionada de pruebas; no usar ese valor para producción.
- El cliente actualmente publicado conserva el flujo antiguo de acceso piloto. El nuevo alta empresarial y la cola CEO están en la rama de integración; el backend ET ya tiene sus RPC, pero la interfaz publicada aún no los consume.
- El Centro privado responde en Cloudflare, aunque no aparece en la allowlist de los constructores revisados. Resolver esa discrepancia antes de modificar build o allowlist.
- PR #220 está en borrador y corrige únicamente CSP de la ruta pública de colaboración; no fusionar hasta CI success.
