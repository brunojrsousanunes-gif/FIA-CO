# Guest collaboration (solo-first)

## Implementation type

- PostgreSQL migration: isolated guest invitations, sessions and append-only event records.
- PostgreSQL RPC: authenticated solo-first draft creation and atomic, single-use PIN redemption.
- Supabase Edge Function: validates owner JWTs for privileged actions and validates short-lived guest sessions for guest actions.
- Storage uploads are intentionally not enabled in this phase.

## Security boundary

Guest records are separate from `operation_participants`, `operation_confirmations` and `operation_evidence`, all of which retain their existing account-bound rules. Browser roles receive no table privileges or RLS policies for the guest tables. The Edge Function uses the service-role key only server-side.

The function sets `verify_jwt = false` because invitation redemption and guest-session actions do not carry a Supabase user JWT. This does **not** make owner actions anonymous: `create_solo_first_draft`, `create_invitation` and `revoke_invitation` independently validate the supplied bearer token with Supabase Auth, and the draft RPC is called with that user's JWT (not the service-role client).

Guest access is limited to the operation summary fields returned by `guest_view` and the role-specific event types. The Edge Function rechecks the operation, owner organization and inviter's current verified authority on every guest action. A database trigger also revokes invitations and sessions in the same transaction when the owner organization is suspended or closed, preventing later reactivation from reviving old access. Financial and other-company data are not returned. PIN attempts are counted under a row lock in PostgreSQL, and an invitation can be consumed only once.

## Required Edge Function secrets

Configure these only in the Supabase project's Edge Function secrets when deployment is explicitly authorized:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY` (server-side secret; never expose to browser code)
- `GUEST_TOKEN_PEPPER` (at least 32 bytes of high-entropy random data)
- `GUEST_INVITE_BASE_URL` (HTTPS application origin)
- `CORS_ALLOWED_ORIGINS` (comma-separated exact HTTPS origins)

No secret values belong in this repository.

## API actions

All calls use POST with JSON. Owner actions additionally require `Authorization: Bearer <Supabase access token>`.

- `create_solo_first_draft`: `owner_organization_id`, `owner_role`, `title`, optional `operation_type`, optional UUID `request_key`.
- `create_invitation`: `operation_id`, `role`, optional `ttl_seconds`. Returns a one-time URL and an eight-digit PIN; share the PIN separately.
- `redeem_invitation`: `token`, `pin`. Returns a short-lived guest session token.
- `guest_view`: `session_token`. Returns only the permitted operation summary.
- `guest_event`: `session_token`, role-permitted `event_type`, and an optional bounded note or issue description, plus an optional UUID `request_key` for idempotent retries.
- `revoke_invitation`: `invitation_id`; can revoke an unused invitation or a consumed invitation with an active guest session.
- `list_guest_events`: `operation_id`, optional `limit` (maximum 100); available only to a currently verified CEO/zone manager in the owner organization.

The URL carries the invite token in its fragment so it is not sent in the initial HTTP request or ordinary referrer headers. The PIN must be delivered separately. Revocation of an unused invite or an active session is performed transactionally in PostgreSQL.

## Not included yet

- Private Storage bucket, signed upload flow, file signature validation, malware scanning and EXIF stripping.
- Guest confirmation rendering in the app UI.
- Notification delivery (email/WhatsApp).
- Automated expiry cleanup and operational rate-limit monitoring.
- Deno integration tests against a local Supabase stack.

Do not describe uploads, malware scanning, EXIF removal, production deployment or end-to-end operation as complete until those pieces exist and have been verified.
