# FIA&CO — registro de trabajo

**Actualizado:** 28-11-2026.  
Este registro es la cola operativa compartida. Verificar cada estado contra GitHub, CI, código y entorno antes de actuar.

> **Prioridad actual:** W-010 es la tarea activa y manda sobre la cola histórica W-001 a W-009. Las tareas antiguas se conservan para no perder contexto, pero no deben ejecutarse automáticamente: sus estados y dependencias se tienen que reconciliar con el estado actual del proyecto.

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
| W-010 | Crítica | Consolidar las bases del proyecto: estado, inventario de PR, contratos, migraciones y plan de integración aislada | EN CURSO | Estado actualizado; diffs clasificados; SDD aprobadas internamente; integración aislada; pruebas completas y auditoría independiente. No requiere merge ni cambios remotos. |

## Cola histórica pendiente de reconciliación

Los siguientes elementos proceden del registro anterior (corte 14-11-2026). Se mantienen para conservar contexto, pero no se deben tomar como prioridades actuales hasta revisar el documento [ESTADO_ACTUAL_DEL_PROYECTO.md](ESTADO_ACTUAL_DEL_PROYECTO.md).

| ID | Prioridad histórica | Trabajo | Estado histórico | Nota |
|---|---|---|---|---|
| W-001 | Alta | Comparar PR #184 con #185 y detectar contenido exclusivo útil | PENDIENTE | Revalidar PR/ramas y utilidad actual. |
| W-002 | Alta | Verificar CI de cambios de seguridad y aislamiento multiempresa integrados en #185 | VERIFICADO en corte anterior | Run 43602202278 sobre SHA histórico; no representa HEAD actual. |
| W-003 | Alta | Verificar flujo con tres identidades y organizaciones separadas | PENDIENTE | Sigue siendo un gate para piloto. |
| W-004 | Media | Revisar PR #127 y protección de búsquedas/memoria sensibles | PENDIENTE | Revalidar estado y contenido. |
| W-005 | Media | Auditar documentos legales, contratos y activos comerciales | PENDIENTE | Conservar; no eliminar por defecto. |
| W-006 | Media | Reconciliar matriz histórica de consolidación con #185 | PENDIENTE | Revalidar contra línea actual. |
| W-007 | Alta antes de piloto | Revisar Supabase remoto en modo lectura y planificar migraciones | PENDIENTE | Proyecto observado INACTIVE el 28-11-2026; historial remoto no consultado. |
| W-008 | Media | Verificar arquitectura de recuperación y separar demo de capacidades integradas | PENDIENTE | Mantener distinción recover / recovery. |
| W-009 | Media | Comprobar navegación y enlaces documentales | VERIFICADO en corte anterior | Resultado histórico; revisar solo si cambian rutas/documentos. |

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

- **28-11-2026:** se establece W-010 como prioridad activa de consolidación. Se conserva W-001 a W-009 como cola histórica hasta reconciliación.
