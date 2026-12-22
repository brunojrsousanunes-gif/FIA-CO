# FIA&CO — registro de revisión y posibles limpiezas

**Fecha de corte:** 2026-12-11  
**Regla:** este documento NO autoriza eliminaciones. Todo elemento empieza como candidato y requiere prueba de no uso, análisis de dependencias y aprobación del CEO antes de retirarlo.

## Estados

- **CONSERVAR:** necesario para el núcleo o con valor estratégico/legal.
- **FUTURO:** válido, pero fuera de la primera versión operativa.
- **REVISAR:** posible duplicidad, implementación alternativa o estado incierto.
- **CANDIDATO A RETIRAR:** solo tras demostrar que está sustituido y no tiene consumidores ni valor histórico/legal.
- **NO TOCAR:** producción, secretos, datos remotos, historial Git o activos protegidos.

## Registro inicial

| ID | Elemento / conjunto | Clasificación | Motivo y comprobación necesaria | Acción permitida ahora |
|---|---|---|---|---|
| CL-001 | `frontend/operation-center.html` + `frontend/js/operation-center.js` frente a `operation-center-private.html` + `operation-center-private.js` | REVISAR | Dos superficies y proyectos Supabase distintos. Definir si ambas tienen función actual o si una es legado/demo. Revisar rutas, publicación, usuarios y dependencias. | Documentar; no borrar. |
| CL-002 | Motor JS `core/operations/` frente a operaciones persistentes Supabase | REVISAR | La documentación de arquitectura indica diferencias de máquina de estados y persistencia. Determinar qué módulos son contratos de dominio, demos o consumidores activos. | Mapear imports y tests. |
| CL-003 | Sistema de invitaciones aislado y núcleo de operaciones | CONSERVAR SEPARADOS | La separación es intencionada. Hace falta definir un puente mínimo seguro; no fusionar proyectos por comodidad. | Diseñar contrato y pruebas. |
| CL-004 | Variantes `app-beta.html`, `beta-mobile.html`, páginas demo y portada | REVISAR | Puede haber solapamiento visual/funcional. Comprobar tráfico, enlaces, allowlist, tests y referencias antes de decidir. | Inventariar consumidores. |
| CL-005 | Documentos de simulación, informes sintéticos y playbooks | CONSERVAR / FUTURO | Aportan escenarios, preparación y evidencia histórica; no equivalen a producto real. | Catalogar por uso y vigencia. |
| CL-006 | Documentos de arquitectura, seguridad y matrices de consolidación con referencias históricas | REVISAR | Algunos documentos declaran cortes antiguos y PR ya superadas. Conservar historia y marcar el estado actual por separado. | Reconciliar; no sobrescribir historia sin nota. |
| CL-007 | Documentación legal, contratos y plantillas de compraventa | CONSERVAR | Valor legal y comercial aunque no se use en MVP. | Mantener. |
| CL-008 | FIA Recover, marketplace, IA, inventario ampliado y verticales | FUTURO / REVISAR | No deben bloquear el flujo base. Verificar qué está implementado y conectado antes de clasificarlo como activo. | Aplazar activación, no eliminar. |
| CL-009 | Invitaciones por email/WhatsApp y avisos automáticos | FUTURO | No se debe asumir que el envío automático existe; requiere integración, consentimiento, seguridad y coste revisados. | Mantener como propuesta. |
| CL-010 | Ramas y PR abiertas | NO TOCAR | Pueden contener cambios exclusivos, correcciones o evidencia. Comparar contenido y dependencias antes de cerrar o borrar. | Inventariar y clasificar. |

## Proceso obligatorio para elevar un candidato a retirada

1. Identificar archivo, función, documento, rama o PR exactos.
2. Buscar todos los imports, referencias, enlaces, rutas, workflows, tests, migraciones y consumidores.
3. Comparar con el supuesto reemplazo y probar que cubre el mismo contrato.
4. Comprobar si conserva valor legal, comercial, histórico, de auditoría o de recuperación.
5. Evaluar impacto de seguridad, datos, despliegue y costes.
6. Proponer acción reversible y plan de recuperación.
7. Presentar al CEO la evidencia y el impacto.
8. Esperar autorización expresa para eliminar, cerrar, renombrar o fusionar.
9. Después de autorización, ejecutar en rama aislada, probar y verificar el diff.

## Prohibiciones permanentes durante la revisión

- No borrar commits, ramas, PR, migraciones, contratos ni archivos por antigüedad.
- No usar el número de commits como medida del número de funcionalidades.
- No fusionar los dos proyectos Supabase sin decisión arquitectónica documentada.
- No activar invitaciones de expansión antes de estabilizar el alta y el expediente tripartito.
- No mover archivos en bloque ni renombrar carpetas sin revisar todas sus referencias.
- No presentar una simulación o CI SQL como prueba de uso real.

**Última actualización:** 2026-12-11.

 
| CL-008 | PR #200 y migración sintética duplicada | REVISAR / NO COPIAR DIRECTAMENTE | La migración `20261210120000_create_synthetic_three_party_operation_draft.sql` de #200 tiene el mismo SHA de contenido que `20261210130000_create_synthetic_three_party_operation_draft.sql` ya existente en la rama de integración. Comprobar el resto de cambios exclusivos antes de cualquier consolidación. | No fusionar ni copiar la migración duplicada. |
| CL-009 | PR #212 y guardas de administración CEO | REVISAR / NO COPIAR DIRECTAMENTE | #212 define otro modelo de autoridad y otro trigger. La rama de integración ya contiene autoridad CEO, RPC de concesión y guardas en las migraciones `20261210120000_ceo_authority_manual_business_registration.sql` y `20261210150000_guard_admin_role_assignments.sql`. Comparar garantías y pruebas antes de decidir si hay alguna mejora exclusiva. | Mantener la implementación de integración como referencia provisional; no fusionar #212. |
| CL-010 | PR #195 / rama foundation frente a rama de integración | REVISAR | Las ramas están divergidas y #195 está marcada dirty contra main. No usar la PR como vía automática de integración. | Comparación por archivos y dependencias; conservar cambios útiles. |
