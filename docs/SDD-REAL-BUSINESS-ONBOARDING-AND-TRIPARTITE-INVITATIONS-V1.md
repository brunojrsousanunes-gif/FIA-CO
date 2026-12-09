# SDD — Registro empresarial e participación tripartita real

**Versión:** 0.1 — especificación de trabajo  
**Fecha de revisión:** 2026-12-09  
**Rama de trabajo:** `work/fia-co-foundation-2026-11-28`  
**Estado:** análisis de brechas comprobadas y diseño previo; no implementado.

## 1. Objetivo

Completar de forma progresiva el recorrido real de una empresa y sus usuarios en FIA&CO:

`registro de cuenta → solicitud de alta empresarial → revisión/aprobación → pertenencia → invitación de otras empresas → aceptación → expediente tripartito → seguimiento → entrega → incidencias → cierre`.

La implementación debe reutilizar las tablas, políticas, RPC y componentes existentes. No se debe convertir una demostración sintética en un flujo real ni habilitar operaciones reales antes de cerrar los controles de seguridad.

## 2. Estado comprobado a 2026-12-09

### 2.1 Cuenta y alta actual

- `frontend/js/operation-center-private.js` implementa `signUp` mediante Supabase Auth.
- Tras el registro, el flujo llama a `request_pilot_access` con un código de empresa de demostración.
- `public.request_pilot_access` solo acepta organizaciones activas con `is_synthetic=true`; crea/actualiza el perfil y una fila en `pilot_access_requests`.
- El acceso y las consultas del Centro de Operaciones filtran las organizaciones y operaciones sintéticas.
- `core/identity/progressive-intake.mjs` selecciona los datos necesarios por etapa, pero declara expresamente que no autentica, verifica organizaciones, concede permisos ni persiste información.
- `core/identity/document-requirements.mjs` selecciona requisitos documentales; no verifica documentos ni concede permisos.

**Conclusión:** existe registro de cuenta y solicitud de acceso al piloto sintético. No existe todavía alta empresarial real conectada a Auth y persistencia.

### 2.2 Empresas, pertenencias e invitaciones

- `public.organizations` y `public.organization_members` existen en el esquema remoto.
- No se ha encontrado una tabla independiente de invitaciones a una organización.
- `pilot_access_requests` no sustituye una invitación empresarial: solo tramita el acceso a organizaciones sintéticas.
- La aceptación de una participación de operación se realiza mediante `accept_operation_invitation`, que requiere una pertenencia activa del usuario a la organización participante.
- La aceptación de una participación en una operación no debe confundirse con la incorporación de una persona a una empresa.

**Conclusión:** la pertenencia empresarial y la invitación de usuarios a una empresa no forman aún un recorrido completo verificable.

### 2.3 Expediente tripartito

- `public.create_operation_draft` crea un borrador para tres organizaciones distintas, activas y no sintéticas.
- El creador debe ser miembro activo de la organización titular, que debe ser una de las tres participantes.
- La RPC crea participaciones seller/carrier/buyer con estado `invited`.
- `accept_operation_invitation` vincula la aceptación a una identidad Auth y a una pertenencia activa; impide que una misma identidad acepte dos papeles diferentes en el mismo expediente.
- El Centro de Operaciones consultado no invoca `create_operation_draft` y su carga de operaciones sigue limitada a datos sintéticos.

**Conclusión:** existe una base SQL para crear borradores tripartitos reales, con controles y pruebas de CI; falta conectarla a un flujo de interfaz real de creación, invitación, aceptación y seguimiento.

### 2.4 Estado de integración

- PR #192, #194 y #195 siguen abiertas; #194 y #195 están en borrador.
- La rama W-019 integra las líneas de #192 y #194 y su CI actual consultado pasó en PostgreSQL 16 y 17.6.
- El proyecto Supabase remoto está `ACTIVE_HEALTHY`, PostgreSQL 17.6.
- El historial remoto contiene 22 migraciones; la rama integrada contiene migraciones adicionales de endurecimiento aún no aplicadas en remoto.
- No se ha ejecutado ninguna escritura remota ni despliegue durante esta revisión.

## 3. Reglas de diseño obligatorias

1. **Cuenta no equivale a empresa.** Una persona puede crear una cuenta sin crear automáticamente una organización ni obtener permisos empresariales.
2. **Pertenencia no equivale a participación.** La pertenencia a una empresa y el papel seller/carrier/buyer en un expediente son relaciones distintas.
3. **Sin autoelevación.** El navegador no puede declarar que una persona es CEO, administrador, representante o miembro autorizado.
4. **Aprobación humana.** La creación/activación de una organización y las facultades de riesgo elevado requieren revisión humana según el nivel de riesgo y la evidencia aplicable.
5. **Datos mínimos.** El registro inicial no debe exigir documentación oficial por defecto. Los requisitos D2/D3 se solicitan solo cuando el servicio o la facultad lo justifique.
6. **Autorización en servidor.** Las RPC y RLS deben validar identidad, pertenencia activa, organización activa, rol permitido, alcance y vigencia.
7. **Invitaciones revocables.** Un enlace de invitación debe ser limitado, de un solo uso, caducable y revocable; el token en claro no se almacena ni se registra en logs.
8. **Identidad única por papel.** Se conserva la protección ya probada que impide que una misma identidad acepte dos papeles en el mismo expediente.
9. **Sin proveedor de correo de pago.** La primera versión puede generar un enlace de invitación para compartir manualmente por correo o WhatsApp. No enviar correos automáticamente ni contratar servicios.
10. **Sin datos reales durante CI.** Las pruebas usarán organizaciones, usuarios y operaciones ficticias en PostgreSQL efímero.
11. **No tocar producción.** No aplicar migraciones, SQL, cambios de Auth/Storage/RLS ni datos en Supabase remoto. No fusionar a `main` ni desplegar.

## 4. Diseño funcional propuesto

### Fase A — Registro de cuenta

- Mantener Supabase Auth como identidad de acceso.
- Confirmar el correo antes de aceptar invitaciones empresariales que estén vinculadas a una dirección concreta.
- Mantener el alta de cuenta separada del alta empresarial.
- No almacenar contraseñas en FIA&CO ni persistir tokens privilegiados en el navegador.
- Mostrar claramente si la cuenta está pendiente de confirmación, sin empresa o vinculada a una o varias empresas.

### Fase B — Solicitud de alta de empresa

- Añadir una solicitud empresarial independiente de `pilot_access_requests`.
- La solicitud debe recoger únicamente datos iniciales mínimos: nombre de la organización, tipo de entidad, país y contacto de referencia.
- No insertar directamente una organización activa desde el navegador.
- Una RPC validada debe registrar la solicitud de forma idempotente y asociarla al usuario autenticado.
- La revisión de FIA&CO decide si se crea/activa la organización y qué persona queda verificada como autoridad inicial.
- La evidencia legal o sectorial se solicita después, cuando el servicio o la facultad concreta lo exija.

### Fase C — Invitación a una empresa

- Incorporar un registro de invitaciones separado de las participaciones de operaciones.
- El emisor debe ser miembro activo con permiso específico para invitar en esa organización.
- La invitación debe identificar organización, alcance/rol solicitado, emisor, fecha de caducidad y, cuando se conozca, correo destinatario.
- El token debe generarse con aleatoriedad criptográfica; almacenar solo su hash.
- La aceptación debe bloquear y revalidar invitación, organización y emisor; comprobar caducidad, revocación, correo verificado cuando exista destinatario y ausencia de pertenencia incompatible.
- La aceptación crea o activa la pertenencia con el rol mínimo permitido. No concede facultades L3 ni autoridad CEO por aceptar una invitación.
- El emisor puede revocar una invitación pendiente. La revocación y la aceptación concurrentes deben serializarse.
- La primera versión devuelve un enlace compartible una sola vez. No integra envío automático de correo ni servicios externos.

### Fase D — Crear el expediente tripartito

- Mostrar al usuario solo las organizaciones a las que pertenece activamente y para las que tiene permiso de crear expedientes.
- Exigir tres organizaciones distintas, activas y aprobadas: vendedor, transportista y comprador.
- Exigir que la organización titular sea una de las tres y que el creador tenga autorización en ella.
- Crear el borrador mediante la RPC existente, no mediante INSERT directo desde el navegador.
- Mantener cada participación como invitación de operación separada de la invitación empresarial.
- La organización invitada debe recibir un aviso visible en su espacio y permitir que una persona miembro activa acepte el papel.
- La aceptación debe quedar vinculada a la identidad humana que la realiza.

### Fase E — Seguimiento, entrega e incidencias

- Conectar la interfaz existente a operaciones reales mediante consultas que no filtren `is_synthetic=true` como único modo.
- Mantener separación visible entre modo demo y modo real; nunca mezclar registros sintéticos y reales en la misma lista sin etiquetado inequívoco.
- Respetar transiciones SQL y autorización por papel; no inferir equivalencias con la máquina local JavaScript.
- Confirmaciones, evidencias e incidencias deben ser acciones servidoras con idempotencia, auditoría y control de concurrencia.
- El expediente no se cierra si existe una incidencia bloqueante pendiente.
- No presentar Storage físico ni entrega de archivos como implementados hasta tener bucket privado, políticas, carga/descarga y pruebas de aislamiento.

## 5. Contratos y datos que deben definirse antes de programar

- Estados de una solicitud empresarial y quién puede aprobarla, rechazarla o pedir información adicional.
- Matriz de roles para invitar, gestionar pertenencias y crear expedientes.
- Si una invitación se limita a un correo concreto o puede ser un enlace abierto con código/PIN.
- Duración de validez y política de reenvío/revocación.
- Procedimiento de verificación de la autoridad inicial de la empresa.
- Datos mínimos y documentos exigibles por tipo de servicio y jurisdicción.
- Qué datos de un expediente son compartidos y cuáles son internos de cada organización.

No inventar estas reglas a partir de los nombres de columnas o de la interfaz actual. Si un contrato no está definido, documentarlo como pendiente y mantener la acción bloqueada.

## 6. Pruebas de aceptación obligatorias

### Cuenta y solicitud empresarial
- Cuenta nueva sin organización ni permisos empresariales.
- Solicitud duplicada idempotente.
- Usuario no autenticado no puede crear solicitud.
- Usuario no puede aprobar su propia solicitud.
- Solicitud rechazada o pendiente no crea pertenencia activa.

### Invitaciones empresariales
- Emisor sin permiso no puede invitar.
- Token inválido, caducado, revocado o ya utilizado se rechaza.
- Correo destinatario distinto del correo verificado se rechaza cuando la invitación está restringida.
- Dos aceptaciones concurrentes producen una única pertenencia.
- Suspensión/cierre de organización impide aceptar.
- Revocación concurrente con aceptación tiene un resultado único y auditable.
- Aceptar una invitación no concede CEO, admin ni L3 por defecto.

### Expediente tripartito
- Solo tres organizaciones distintas, activas y no sintéticas.
- El creador pertenece activamente a la organización titular.
- Ninguna empresa puede aceptar el papel de otra.
- Una identidad no puede aceptar dos papeles distintos.
- Revocar/suspender la pertenencia corta el acceso correspondiente.
- Reintentos idénticos no duplican operación, invitación, aceptación ni auditoría.
- Pruebas negativas de lectura/escritura entre empresas.

### Interfaz y seguridad
- Modo demo y modo real no se mezclan.
- No se muestran importes, márgenes o datos internos a empresas no autorizadas.
- No se registran tokens, contraseñas ni datos sensibles en logs.
- Pruebas de teclado y móvil para registro, invitaciones y expediente.
- El artefacto público Pages no incluye recursos privados.

## 7. Secuencia de implementación

1. Inventariar las RPC, políticas y columnas existentes y comprobar que no existe ya una función equivalente.
2. Cerrar el contrato de solicitud empresarial, invitación y matriz de roles.
3. Añadir migración aditiva en la rama aislada, con transacción, grants mínimos, RLS y pruebas negativas.
4. Añadir pruebas PostgreSQL de idempotencia, revocación, expiración y concurrencia.
5. Conectar interfaz de registro y gestión de invitaciones usando el cliente Supabase compartido.
6. Conectar creación y aceptación de expedientes tripartitos reales.
7. Ejecutar CI completo en PostgreSQL 16 y 17.6 y revisar el diff de forma independiente.
8. Actualizar documentación de estado, registro y traspaso con SHA y resultados verificables.

## 8. Criterio de salida

Este bloque solo podrá declararse **VERIFICADO en entorno aislado** cuando una cuenta nueva pueda solicitar alta, una empresa aprobada pueda invitar a un miembro, el miembro pueda aceptar de forma segura, y tres empresas distintas puedan crear y aceptar un expediente con seguimiento, entrega e incidencias, todo con pruebas positivas y negativas.

Esto no autoriza el uso con datos reales. Para un piloto real seguirán siendo necesarios la reconciliación de migraciones remotas, una recuperación comprobada, revisión independiente de seguridad y pruebas runtime autorizadas de Auth y Storage.

**Estado al redactar:** diseño y brechas documentados; implementación pendiente. No se ha modificado Supabase remoto, `main` ni producción.
