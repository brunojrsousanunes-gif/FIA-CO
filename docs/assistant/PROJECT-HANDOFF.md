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
