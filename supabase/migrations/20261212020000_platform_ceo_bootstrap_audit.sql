begin;

-- Record the one-time initial CEO binding performed by the project owner.
-- This is separate from ordinary CEO-authorized platform-role changes.
create table if not exists private.platform_authority_binding_events (
  id uuid primary key default gen_random_uuid(),
  authority_key text not null check (authority_key='platform_ceo'),
  target_user_id uuid not null references auth.users(id) on delete restrict,
  target_email text not null check (target_email=lower(btrim(target_email))),
  actor_email text not null check (actor_email=lower(btrim(actor_email))),
  actor_database_role text not null check (char_length(btrim(actor_database_role)) between 1 and 128),
  action text not null check (action in ('bound','revoked')),
  request_key uuid not null unique,
  event_data jsonb not null default '{}'::jsonb check (jsonb_typeof(event_data)='object'),
  transaction_id bigint not null default txid_current(),
  created_at timestamptz not null default clock_timestamp()
);

create index if not exists platform_authority_binding_events_target_created_idx
  on private.platform_authority_binding_events(target_user_id,created_at desc,id desc);

alter table private.platform_authority_binding_events enable row level security;
revoke all on table private.platform_authority_binding_events
  from public,anon,authenticated,service_role;

commit;
