begin;
create or replace function private.lock_active_guest_session(target_session_hash text)
returns table(invitation_id uuid, session_id uuid, operation_id uuid, participant_role text)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  invite public.operation_guest_invitations%rowtype;
  guest_session public.operation_guest_sessions%rowtype;
begin
  if target_session_hash is null or target_session_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'GUEST_SESSION_INVALID_OR_EXPIRED' using errcode='42501';
  end if;
  select i.* into invite
  from public.operation_guest_invitations i
  join public.operation_guest_sessions s on s.invitation_id=i.id
  where s.session_token_hash=target_session_hash
  for update of i;
  if not found or invite.status <> 'consumed' then
    raise exception 'GUEST_SESSION_INVALID_OR_EXPIRED' using errcode='42501';
  end if;
  select s.* into guest_session
  from public.operation_guest_sessions s
  where s.session_token_hash=target_session_hash
    and s.invitation_id=invite.id
  for update;
  if not found or guest_session.revoked_at is not null
     or guest_session.expires_at <= statement_timestamp()
     or guest_session.operation_id is distinct from invite.operation_id
     or guest_session.participant_role is distinct from invite.participant_role then
    raise exception 'GUEST_SESSION_INVALID_OR_EXPIRED' using errcode='42501';
  end if;
  if not public.is_guest_invitation_authority_current(invite.id) then
    raise exception 'INVITER_AUTHORITY_NOT_CURRENT' using errcode='42501';
  end if;
  if not exists (
    select 1 from public.operations o
    join public.organizations org on org.id=o.owner_organization_id
    where o.id=guest_session.operation_id
      and org.status='active' and o.status in ('draft','invited','accepted')
  ) then
    raise exception 'OPERATION_NOT_AVAILABLE' using errcode='42501';
  end if;
  update public.operation_guest_sessions
  set last_seen_at=statement_timestamp()
  where id=guest_session.id;
  return query select invite.id,guest_session.id,guest_session.operation_id,guest_session.participant_role;
end;
$function$;
revoke all on function private.lock_active_guest_session(text)
  from public, anon, authenticated, service_role;

alter table public.operation_guest_evidence
  add column if not exists upload_status text not null default 'complete'
  check (upload_status in ('uploading','complete'));

create or replace function public.read_operation_guest_view(target_session_hash text)
returns jsonb language plpgsql security definer set search_path = ''
as $function$
declare guest record; operation public.operations%rowtype;
begin
  select * into guest from private.lock_active_guest_session(target_session_hash);
  select * into operation from public.operations where id=guest.operation_id;
  if not found then raise exception 'OPERATION_NOT_AVAILABLE' using errcode='42501'; end if;
  return jsonb_build_object(
    'ok',true,'assigned_role',guest.participant_role,
    'operation',jsonb_build_object(
      'reference',operation.reference,'title',operation.title,'status',operation.status,
      'origin',operation.origin_label,'destination',operation.destination_label,
      'item_description',operation.item_description
    )
  );
end;
$function$;
revoke all on function public.read_operation_guest_view(text) from public, anon, authenticated;
grant execute on function public.read_operation_guest_view(text) to service_role;

create or replace function public.record_operation_guest_event(
  target_session_hash text,target_request_key uuid,target_event_type text,target_event_data jsonb
)
returns jsonb language plpgsql security definer set search_path = ''
as $function$
declare guest record; existing_event public.operation_guest_events%rowtype;
begin
  if target_request_key is null or target_event_type is null
     or target_event_data is null or jsonb_typeof(target_event_data) <> 'object' then
    raise exception 'GUEST_EVENT_INVALID' using errcode='22023';
  end if;
  select * into guest from private.lock_active_guest_session(target_session_hash);
  if not (
    (guest.participant_role='seller' and target_event_type in ('milestone.confirmed','issue.reported'))
    or (guest.participant_role='carrier' and target_event_type in ('pickup.confirmed','delivery.confirmed','issue.reported'))
    or (guest.participant_role='buyer' and target_event_type in ('receipt.confirmed','issue.reported'))
  ) then raise exception 'GUEST_ACTION_NOT_ALLOWED' using errcode='42501'; end if;
  if target_event_type='issue.reported' then
    if not (target_event_data ? 'description')
       or jsonb_typeof(target_event_data->'description') <> 'string'
       or char_length(target_event_data->>'description') not between 3 and 1000
       or (target_event_data - 'description') <> '{}'::jsonb then
      raise exception 'GUEST_EVENT_INVALID' using errcode='22023';
    end if;
  else
    if (target_event_data ? 'note' and jsonb_typeof(target_event_data->'note') <> 'string')
       or char_length(coalesce(target_event_data->>'note','')) > 500
       or (target_event_data - 'note') <> '{}'::jsonb then
      raise exception 'GUEST_EVENT_INVALID' using errcode='22023';
    end if;
  end if;
  select * into existing_event from public.operation_guest_events
  where session_id=guest.session_id and request_key=target_request_key;
  if found then
    if existing_event.event_type is distinct from target_event_type
       or existing_event.event_data is distinct from target_event_data then
      raise exception 'GUEST_EVENT_IDEMPOTENCY_KEY_REUSED' using errcode='22023';
    end if;
    return jsonb_build_object('recorded',true,'replayed',true,'request_key',target_request_key);
  end if;
  insert into public.operation_guest_events(
    operation_id,invitation_id,session_id,participant_role,event_type,event_data,request_key
  ) values (
    guest.operation_id,guest.invitation_id,guest.session_id,guest.participant_role,
    target_event_type,target_event_data,target_request_key
  );
  return jsonb_build_object('recorded',true,'replayed',false,'request_key',target_request_key);
end;
$function$;
revoke all on function public.record_operation_guest_event(text,uuid,text,jsonb) from public, anon, authenticated;
grant execute on function public.record_operation_guest_event(text,uuid,text,jsonb) to service_role;

create or replace function public.reserve_operation_guest_evidence_upload(
  target_session_hash text,target_evidence_id uuid,target_mime_type text,
  target_byte_size bigint,target_sha256_hex text
)
returns jsonb language plpgsql security definer set search_path = ''
as $function$
declare guest record; evidence_count integer; extension text; object_path text;
begin
  if target_evidence_id is null or target_mime_type is null
     or target_mime_type not in ('image/jpeg','image/png','application/pdf')
     or target_byte_size is null or target_byte_size not between 1 and 10485760
     or target_sha256_hex is null or target_sha256_hex !~ '^[0-9a-f]{64}$' then
    raise exception 'EVIDENCE_UPLOAD_INVALID' using errcode='22023';
  end if;
  select * into guest from private.lock_active_guest_session(target_session_hash);
  select count(*) into evidence_count from public.operation_guest_evidence
  where session_id=guest.session_id;
  if evidence_count >= 5 then
    raise exception 'GUEST_EVIDENCE_LIMIT_REACHED' using errcode='P0001';
  end if;
  extension := case target_mime_type when 'image/jpeg' then 'jpg'
    when 'image/png' then 'png' else 'pdf' end;
  object_path := guest.operation_id::text || '/' || guest.invitation_id::text || '/'
    || guest.session_id::text || '/' || target_evidence_id::text || '.' || extension;
  insert into public.operation_guest_evidence(
    id,operation_id,invitation_id,session_id,participant_role,object_path,mime_type,
    byte_size,sha256_hex,scan_status,metadata_status,upload_status
  ) values (
    target_evidence_id,guest.operation_id,guest.invitation_id,guest.session_id,
    guest.participant_role,object_path,target_mime_type,target_byte_size,target_sha256_hex,
    'pending_scan','not_processed','uploading'
  );
  return jsonb_build_object('ok',true,'evidence_id',target_evidence_id,'object_path',object_path);
end;
$function$;
revoke all on function public.reserve_operation_guest_evidence_upload(text,uuid,text,bigint,text)
  from public, anon, authenticated;
grant execute on function public.reserve_operation_guest_evidence_upload(text,uuid,text,bigint,text) to service_role;

create or replace function public.complete_operation_guest_evidence_upload(target_session_hash text,target_evidence_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $function$
declare guest record; evidence public.operation_guest_evidence%rowtype;
begin
  if target_evidence_id is null then raise exception 'EVIDENCE_ID_REQUIRED' using errcode='22023'; end if;
  select * into guest from private.lock_active_guest_session(target_session_hash);
  select * into evidence from public.operation_guest_evidence
  where id=target_evidence_id and session_id=guest.session_id for update;
  if not found then raise exception 'EVIDENCE_RESERVATION_NOT_FOUND' using errcode='P0002'; end if;
  if evidence.upload_status='complete' then return true; end if;
  if evidence.upload_status <> 'uploading' then
    raise exception 'EVIDENCE_RESERVATION_INVALID' using errcode='23514';
  end if;
  update public.operation_guest_evidence set upload_status='complete' where id=evidence.id;
  return true;
end;
$function$;
revoke all on function public.complete_operation_guest_evidence_upload(text,uuid)
  from public, anon, authenticated;
grant execute on function public.complete_operation_guest_evidence_upload(text,uuid) to service_role;

create or replace function public.release_operation_guest_evidence_upload(target_session_hash text,target_evidence_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $function$
declare invite public.operation_guest_invitations%rowtype; guest_session public.operation_guest_sessions%rowtype;
begin
  if target_session_hash is null or target_session_hash !~ '^[0-9a-f]{64}$'
     or target_evidence_id is null then return false; end if;
  select i.* into invite from public.operation_guest_invitations i
  join public.operation_guest_sessions s on s.invitation_id=i.id
  where s.session_token_hash=target_session_hash for update of i;
  if not found then return false; end if;
  select s.* into guest_session from public.operation_guest_sessions s
  where s.session_token_hash=target_session_hash and s.invitation_id=invite.id for update;
  if not found then return false; end if;
  delete from public.operation_guest_evidence
  where id=target_evidence_id and session_id=guest_session.id and upload_status='uploading';
  return found;
end;
$function$;
revoke all on function public.release_operation_guest_evidence_upload(text,uuid)
  from public, anon, authenticated;
grant execute on function public.release_operation_guest_evidence_upload(text,uuid) to service_role;

revoke insert on public.operation_guest_events, public.operation_guest_evidence from service_role;
revoke insert, update on public.operation_guest_sessions from service_role;
revoke update on public.operation_guest_evidence from service_role;

commit;
