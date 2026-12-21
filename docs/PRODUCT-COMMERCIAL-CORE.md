# FIA&CO — núcleo comercial y de producto

**Estado:** directriz de producto prioritaria del fundador.  
**Vigencia:** 2026-12-21.  
**Alcance:** gobierna el posicionamiento, el flujo comercial y la interpretación de módulos relacionados. No certifica que las capacidades técnicas o los cobros estén implementados.

## 1. Modelo central

FIA&CO es una plataforma de intermediación y coordinación de operaciones entre empresas/personas que compran y venden bienes o servicios, con transportistas u otros participantes cuando la operación lo requiere.

El flujo comercial central es:

1. **Apertura:** vendedor o comprador inicia una gestión para una operación concreta.
2. **Propuesta:** la otra parte recibe la propuesta y puede aceptarla, rechazarla o solicitar cambios.
3. **Aceptación:** cuando la contraparte acepta las condiciones, queda cerrado el acuerdo comercial entre las partes.
4. **Comisión FIA&CO:** FIA&CO tiene derecho a cobrar la comisión de intermediación conforme a las condiciones comunicadas y aceptadas.
5. **Ejecución y seguimiento:** FIA&CO facilita coordinación, documentación, hitos, evidencias, transporte/entrega cuando aplique, incidencias y trazabilidad.

La gestión debe poder iniciarla cualquiera de las dos partes: vendedor o comprador. No imponer al vendedor como único iniciador.

## 2. Eventos que no deben confundirse

Son eventos distintos y deben modelarse por separado:

- gestión abierta;
- propuesta enviada;
- propuesta aceptada;
- acuerdo comercial cerrado entre las partes;
- comisión devengada según el contrato/regla aplicable;
- factura o solicitud de pago emitida;
- comisión cobrada efectivamente;
- operación ejecutada/entregada;
- operación finalizada en FIA&CO.

**Regla:** no retrasar por defecto el cierre comercial ni el devengo de la comisión hasta la entrega. La aceptación cierra el acuerdo comercial. El instante exacto de devengo, vencimiento y cobro efectivo debe coincidir con las condiciones contractuales aprobadas; si no están definidas, queda pendiente y no se inventa.

El motor operativo puede seguir gestionando la ejecución, entrega, aceptación de recepción, incidencias y cierre del expediente después del cierre comercial.

## 3. Qué aporta FIA&CO

El producto no es simplemente un CRM de presupuestos ni una herramienta aislada de recuperación. Su núcleo es facilitar y hacer trazable la intermediación:

- apertura de una gestión por comprador o vendedor;
- identificación de las partes y alcance de la operación;
- propuesta y respuesta de la contraparte;
- registro de aceptación/rechazo y condiciones;
- cálculo y seguimiento de la comisión conforme a reglas aprobadas;
- coordinación de participantes, transportista y entrega cuando corresponda;
- documentación, hitos, evidencias y confirmaciones;
- incidencias, cancelaciones y disputas;
- historial auditable y estado claro para cada participante.

La plataforma debe contemplar, como mínimo, rechazo, contraoferta/cambios, aceptación parcial si el producto la admite, expiración, cancelación, duplicidad de gestión, disputa, impago de comisión, devolución y fallo del proveedor de pagos.

## 4. Posición de módulos relacionados

- **FIA Recover / Quote Recovery:** módulo auxiliar o línea complementaria. Puede ayudar a recuperar oportunidades o hacer seguimiento, pero no define ni sustituye el modelo central de intermediación.
- **Trust Transaction:** mecanismo de seguridad, permisos y acceso progresivo que puede proteger una operación; no es por sí mismo el modelo comercial.
- **Document Flow / Partner Coordination:** capacidades de soporte al flujo central, sujetas a validación y gates.
- **Transport / Logistics:** participantes y servicios de ejecución de una operación; no deben convertirse en requisito universal cuando la operación no los necesita.

Cualquier documento que presente Recover como vía principal de ingresos o como tesis central queda subordinado a esta directriz y debe revisarse.

## 5. Comisión y límites financieros

La comisión es ingreso de intermediación de FIA&CO, pero su importe, base, pagador, momento de devengo, vencimiento, tratamiento de IVA, reembolsos y consecuencias de cancelación requieren condiciones comerciales y jurídicas expresas.

No tratar como decisión aprobada ningún porcentaje, mínimo, máximo, tarifa Base/Plus ni precio heredado salvo ratificación expresa del fundador y validación de costes, fiscalidad y encaje jurídico.

FIA&CO mantiene la frontera técnica/financiera documentada: no afirmar que recibe, custodia o mueve fondos por cuenta de clientes. El cobro de la comisión deberá instrumentarse con un proveedor o mecanismo legalmente adecuado, una vez validado. La intención comercial de cobrar comisión no demuestra que el cobro real esté implementado.

## 6. Máquina de estados: separación comercial y de ejecución

No usar un único estado para representar simultáneamente acuerdo comercial, comisión y cumplimiento logístico.

Como mínimo, separar conceptualmente:

- **Gestión comercial:** DRAFT / OPEN / PROPOSAL_SENT / ACCEPTED / REJECTED / EXPIRED / CANCELLED / DISPUTED.
- **Comisión:** NOT_EARNED / EARNED / INVOICED / DUE / PAID / OVERDUE / REFUNDED / WAIVED (nombres sujetos al diseño técnico).
- **Ejecución:** NOT_STARTED / IN_PROGRESS / DELIVERED / RECEIPT_CONFIRMED / INCIDENT / COMPLETED.

Estos nombres son un modelo conceptual, no un contrato de API ni estados implementados. Antes de cambiar el motor existente hay que comparar código, persistencia, migraciones y pruebas, y diseñar una migración compatible.

## 7. Precedencia documental

En caso de contradicción sobre el modelo comercial, prevalece este documento hasta que el fundador lo cambie explícitamente.

Orden de lectura:
1. Este núcleo comercial y de producto.
2. Skill del proyecto y reglas operativas.
3. Especificaciones de operación, comercial, pricing, pagos y Trust, interpretadas dentro de este modelo.
4. Documentos de módulos auxiliares como Recover.
5. Material histórico, hipótesis y propuestas.

La precedencia no convierte una intención comercial en capacidad implementada ni anula controles legales, de seguridad o financieros.

## 8. Pendientes que requieren decisión o evidencia

- quién paga la comisión: comprador, vendedor, ambas partes o según tipo de operación;
- base de cálculo y tarifa aprobada;
- evento contractual exacto de devengo y vencimiento;
- tratamiento de rechazo, cancelación posterior a aceptación, incumplimiento y devolución;
- facturación, IVA y documentación fiscal;
- mecanismo de cobro y proveedor autorizado;
- alcance de la intermediación y revisión jurídica por vertical;
- si la comisión es exclusiva, compartida o variable según origen de la gestión.

No rellenar estos huecos por inferencia. Mantenerlos como decisiones pendientes y no activar cobros reales hasta superar los gates aplicables.

## 9. Regla para asistentes y desarrollo

Antes de proponer producto, código, documentación o pitch:
- comprobar este documento;
- distinguir COMPROBADO / PROBABLE / PENDIENTE / NO VERIFICABLE;
- no reabrir el modelo comercial como si no estuviera decidido;
- no promocionar Recover como tesis principal;
- no cambiar producción, dinero, contratos o datos sin autorización específica;
- conservar documentos útiles y clasificar antes de retirar.
