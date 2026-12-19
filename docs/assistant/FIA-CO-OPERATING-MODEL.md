# FIA&CO — modelo operativo inicial de compraventa

**Estado:** criterio de producto acordado por el propietario; especificación funcional inicial.  
**Ámbito:** modelo de inicio de FIA&CO.  
**Fuente:** definición del propietario en la conversación del 19-12-2026.  
**Regla de interpretación:** este documento define el modelo de producto previsto. No acredita que el flujo esté implementado, desplegado o validado en producción.

## 1. Principio rector

FIA&CO debe permitir gestionar una compraventa entre dos partes —comprador y vendedor— desde un único expediente/informe. Cualquiera de las dos partes puede iniciar la gestión. La contraparte recibe la propuesta y debe poder aceptar las condiciones o plantear su desacuerdo/cambios.

El transporte no es un requisito universal ni una tercera parte obligatoria. Se incorpora cuando las partes lo necesitan. En ese caso, FIA&CO facilita la gestión del transporte y las opciones correspondientes.

La finalidad es automatizar la gestión de la operación y concentrar su información y trazabilidad en un solo informe.

## 2. Flujo funcional de referencia

1. **Inicio y creación automática del expediente.** El comprador o el vendedor puede iniciar. El sistema crea automáticamente un expediente en estado `BORRADOR` cuando se cumplen todas las condiciones de la sección 6: usuario autenticado, organización iniciadora autorizada, contraparte identificada, producto/cantidad/ubicación y confirmación expresa.
2. **Registro de la propuesta.** Se incorporan los datos y condiciones necesarios para describir la operación: producto o mercancía, cantidad, precio, condiciones acordadas o propuestas, datos de las partes, origen/destino y necesidades de entrega, además de la documentación aplicable.
3. **Respuesta de la contraparte.** La otra parte revisa la propuesta y acepta las condiciones o solicita cambios/rechaza la propuesta. Una aceptación debe quedar atribuida a la parte que la realiza y vinculada a las condiciones concretas aceptadas.
4. **Decisión logística.** Se determina si hace falta transporte:
   - **No hace falta:** la operación continúa sin contratar ni coordinar transporte mediante FIA&CO.
   - **Hace falta:** FIA&CO facilita opciones y la gestión/coordinación del transporte según el alcance que se defina para el servicio.
5. **Seguimiento y cierre.** Se registran los hitos pertinentes de preparación, transporte cuando exista, entrega/recepción, evidencias e incidencias, hasta el cierre de la operación.
6. **Informe único.** La información de las fases anteriores se consolida en un único expediente/informe FIA&CO, evitando informes separados y desconectados para cada fase.

## 3. El informe único

El expediente/informe es la pieza central de la experiencia. Debe reunir, según corresponda:

- Identificador único de la operación.
- Parte iniciadora y contraparte, con sus organizaciones y funciones.
- Propuesta comercial y sus versiones.
- Condiciones aceptadas y constancia de quién aceptó qué versión y cuándo.
- Decisión sobre transporte y, si procede, opciones, presupuesto, proveedor y coordinación.
- Hitos de seguimiento, entrega y recepción.
- Documentos y evidencias asociados.
- Incidencias, resolución y observaciones.
- Estado actual e historial de actividad.

La información se incorpora progresivamente para mantener una única fuente de consulta. La exportación o formato final del informe (por ejemplo, PDF) es una decisión de diseño pendiente; no debe confundirse el expediente digital único con la elección de un formato de exportación.

## 4. Roles y límites

- **Comprador:** puede iniciar o responder a una propuesta y confirmar los hitos que le correspondan.
- **Vendedor:** puede iniciar o responder a una propuesta y confirmar los hitos que le correspondan.
- **Transportista/proveedor logístico:** participa solo cuando la operación requiere transporte y se incorpora ese servicio.
- **FIA&CO:** facilita y coordina la gestión y conserva el expediente y su trazabilidad, dentro de las capacidades realmente implementadas y contratadas.

No se debe imponer un transportista como condición para toda compraventa. Tampoco se debe atribuir a FIA&CO custodia, financiación, transferencia o garantía de dinero por el mero hecho de coordinar una operación.

## 5. Requisitos de integridad y trazabilidad

- Las dos partes deben estar identificadas y separadas por organización y permisos.
- La contraparte no debe poder alterar unilateralmente la propuesta original como si la otra parte la hubiera aceptado.
- Las modificaciones relevantes de condiciones deben producir una nueva versión o revisión identificable.
- La aceptación debe referirse inequívocamente a una versión concreta.
- Las confirmaciones y eventos relevantes deben registrar actor, fecha/hora y operación, con controles de servidor y auditoría adecuados.
- La visibilidad de documentos y datos debe respetar permisos por organización y rol.
- El expediente no debe presentar como ocurrido un hito que solo esté propuesto o pendiente.
- Las pruebas y demostraciones usarán identidades, empresas y operaciones sintéticas.

## 6. Criterios de producto confirmados y decisiones pendientes

### Confirmado por el propietario

- La gestión inicial es una compraventa entre comprador y vendedor.
- Cualquiera de las dos partes puede activar/iniciar la gestión.
- La contraparte debe aceptar las condiciones o responder planteando cambios/desacuerdo.
- FIA&CO facilita transporte si las partes lo necesitan; no es obligatorio en todos los casos.
- La gestión debe automatizarse y concentrarse en un único informe.

### Regla confirmada de nacimiento automático del expediente

El expediente se crea automáticamente solo cuando se cumplen simultáneamente estas condiciones:

1. El usuario está autenticado.
2. El usuario pertenece a una organización iniciadora con autorización vigente para operar en el entorno.
3. Se identifica una contraparte distinta y activa.
4. Se indican producto o mercancía, cantidad y ubicación inicial.
5. El usuario confirma expresamente que desea iniciar la gestión y crear el expediente.

No se exige precio, condiciones comerciales completas, documentación ni transportista para crear el borrador. El expediente recibe identificador único, organización y papel iniciador, fecha/hora y evento de auditoría. La contraparte queda identificada en el borrador, pero no se incorpora como participante invitado ni obtiene acceso al expediente hasta que el iniciador complete y envíe la propuesta. El estado `BORRADOR` no implica aceptación de condiciones comerciales ni compromiso de transporte.

En la implementación actual de TEST, la autorización del iniciador se comprueba mediante membresía activa y grant piloto vigente para organizaciones sintéticas; para organizaciones reales se exige registro empresarial aprobado. Esta regla de TEST no acredita todavía el comportamiento de producción.

### Pendiente de concretar en el diseño

- Estados exactos y reglas de transición para propuesta, negociación, aceptación, ejecución y cierre.
- Estados exactos y reglas de transición para propuesta, negociación, aceptación, ejecución y cierre.
- Qué campos son obligatorios para iniciar y cuáles dependen del tipo de mercancía/operación.
- Alcance exacto del servicio logístico de FIA&CO, proveedores, presupuestos y aceptación de costes.
- Qué hitos requieren confirmación de una o ambas partes.
- Formato de exportación, firma, retención y distribución del informe.
- Tratamiento de cancelaciones, disputas, cambios posteriores y operaciones parciales.

Las decisiones pendientes no deben darse por aprobadas por inferencia. Se resolverán durante el diseño detallado.

## 7. No objetivos y salvaguardas

- No exigir tres empresas para iniciar una compraventa.
- No hacer obligatorio el transporte cuando las partes no lo necesitan.
- No dividir la operación en informes independientes que pierdan continuidad.
- No confundir propuesta, aceptación, coordinación y ejecución: cada estado debe reflejar hechos verificables.
- No afirmar que las capacidades están live por estar descritas aquí. Clasificar cada una como live, in testing, prototype o planned según evidencia actual.
- No presentar FIA&CO como entidad financiera, custodio de fondos o garante de pago.

## 8. Estado de implementación

- **En pruebas en Supabase TEST:** creación automática de borrador comprador-vendedor con las cinco condiciones confirmadas, dos organizaciones identificadas, sin transportista obligatorio, idempotencia y auditoría.
- **Pendiente:** completar y enviar propuesta a la contraparte; versionado de condiciones y aceptación atribuida a una versión concreta; flujo logístico opcional; hitos de entrega/recepción; informe consolidado/exportable; validación E2E desde dos sesiones reales de Auth.
- No describir estas capacidades pendientes como live ni interpretar la prueba SQL transaccional como un recorrido real de interfaz y Auth.

## 9. Instrucción para asistentes y colaboradores

Antes de proponer arquitectura, UX, modelo de datos, código, pruebas, documentación comercial o cambios de flujo de compraventa:

1. Leer este documento.
2. Tratarlo como la fuente de verdad del modelo operativo inicial.
3. Leer también las reglas operativas y las referencias de seguridad aplicables.
4. Comprobar la implementación real antes de afirmar que algo existe.
5. Si una propuesta o documento histórico contradice este modelo, señalar la discrepancia y no restaurar silenciosamente el flujo anterior.
6. No convertir decisiones pendientes de la sección 6 en requisitos aprobados sin consultarlo con el propietario.
