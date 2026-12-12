# Alta inicial del CEO en FIA&CO-TEST

Este procedimiento es exclusivo del proyecto de pruebas `fsqekjbjmewzdozwvqgt`. No ejecutar en producción ni convertirlo en una migración automática.

## Condiciones previas

1. Confirmar que el proyecto Supabase seleccionado es `FIA-CO-TEST`.
2. En Auth, dejar desactivada la confirmación de correo solo para este piloto, si se autoriza expresamente. Supabase debe devolver sesión al registrarse y marcar la cuenta según su propia configuración. No modificar `auth.users.email_confirmed_at` manualmente.
3. Crear la cuenta desde la pantalla privada. No enviar aún el formulario de alta empresarial.
4. Obtener el UUID real de la cuenta en `auth.users` y comprobar que el correo coincide exactamente.
5. Introducir el correo real de la persona que ejecuta la acción desde el panel propietario de Supabase en `v_actor_email`. No asumir que es el mismo correo del CEO.

## Ejecución única

Sustituir los tres valores de ejemplo. Ejecutar el bloque completo en SQL Editor del proyecto TEST. El bloque aborta si ya existe una autoridad CEO, si el correo/UUID no coincide, si la cuenta no tiene estado confirmado según Supabase o si ya existe un perfil. En ese último caso, detenerse y revisar antes de continuar: no actualizar el rol por una vía alternativa.

```sql
do $bootstrap$
declare
  v_target_user_id uuid := '00000000-0000-0000-0000-000000000000';
  v_expected_email text := lower('CEO_EMAIL_EXACTO');
  v_actor_email text := lower('PROPIETARIO_SUPABASE_EMAIL');
  v_actual_email text;
  v_confirmed_at timestamptz;
  v_request_key uuid := gen_random_uuid();
begin
  if v_target_user_id = '00000000-0000-0000-0000-000000000000'::uuid
     or v_expected_email not like '%@%'
     or v_actor_email not like '%@%' then
    raise exception 'CEO_BOOTSTRAP_PLACEHOLDERS_NOT_REPLACED';
  end if;

  if exists (
    select 1 from private.platform_authorities
    where authority_key = 'platform_ceo'
  ) then
    raise exception 'PLATFORM_CEO_ALREADY_BOUND';
  end if;

  select lower(u.email), u.email_confirmed_at
    into v_actual_email, v_confirmed_at
  from auth.users u
  where u.id = v_target_user_id
  for update;

  if not found or v_actual_email is distinct from v_expected_email then
    raise exception 'CEO_UUID_EMAIL_MISMATCH';
  end if;

  if v_confirmed_at is null then
    raise exception 'SUPABASE_AUTH_EMAIL_STATE_NOT_CONFIRMED';
  end if;

  if exists (
    select 1 from public.profiles p where p.user_id = v_target_user_id
  ) then
    raise exception 'CEO_PROFILE_ALREADY_EXISTS_REVIEW_REQUIRED';
  end if;

  insert into private.platform_authority_binding_events
    (authority_key, target_user_id, target_email, actor_email,
     actor_database_role, action, request_key, event_data)
  values
    ('platform_ceo', v_target_user_id, v_actual_email, v_actor_email,
     current_user, 'bound', v_request_key,
     jsonb_build_object(
       'source', 'manual-supabase-test-bootstrap',
       'reason', 'Initial CEO authority assigned to the exact Auth UUID',
       'project_ref', 'fsqekjbjmewzdozwvqgt'
     ));

  insert into private.platform_authorities
    (authority_key, user_id, email_at_binding, status)
  values
    ('platform_ceo', v_target_user_id, v_actual_email, 'active');

  insert into public.profiles(user_id, display_name, platform_role)
  values (v_target_user_id, 'CEO FIA&CO', 'admin');
end;
$bootstrap$;
```

## Verificación posterior

Comprobar, en lectura:

- Existe una sola fila activa en `private.platform_authorities` para `platform_ceo`, con el UUID esperado.
- Existe un evento `bound` correspondiente en `private.platform_authority_binding_events`.
- El perfil tiene `platform_role = 'admin'`.
- La función `private.is_platform_ceo()` devuelve `true` para una sesión autenticada de esa cuenta.
- La cuenta puede consultar las solicitudes empresariales y el resumen de operaciones, pero no obtiene autoridad sobre empresas participantes por ser CEO de plataforma.

Si falla cualquier comprobación, detenerse. No repetir el bloque ni conceder el rol manualmente.
