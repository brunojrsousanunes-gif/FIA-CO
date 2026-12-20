#!/usr/bin/env bash
set -euo pipefail

migration_dir="supabase/migrations"
if [[ ! -d "$migration_dir" ]]; then
  echo "E2E_MIGRATIONS_DIRECTORY_NOT_FOUND" >&2
  exit 1
fi

hold_dir="$(mktemp -d)"
restore_migrations() {
  if [[ -d "$hold_dir/migrations" ]]; then
    rm -rf "$migration_dir"
    mv "$hold_dir/migrations" "$migration_dir"
  fi
  rm -rf "$hold_dir"
}

mv "$migration_dir" "$hold_dir/migrations"
mkdir "$migration_dir"
trap restore_migrations EXIT

# Supabase starts its local services and automatically applies tracked migrations.
# Temporarily hiding that directory lets us apply the repository's historical
# baseline first, then its tracked migrations, in the same order as the PG CI job.
start_log="\${RUNNER_TEMP:-/tmp}/fia-co-supabase-start.log"
if ! supabase start --exclude realtime,storage,functions,studio,pooler,analytics >"$start_log" 2>&1; then
  grep -viE '(^|[[:space:]])(anon|publishable|secret|service.role|jwt).*(key)?' "$start_log" | tail -n 80 >&2 || true
  echo "SUPABASE_LOCAL_START_FAILED; credential-bearing output suppressed" >&2
  exit 1
fi
echo "Supabase local services started; credential output suppressed."

restore_migrations
trap - EXIT

supabase status --env --output-format text > "\${RUNNER_TEMP:-/tmp}/fia-co-supabase.env"
# shellcheck disable=SC1090
source "\${RUNNER_TEMP:-/tmp}/fia-co-supabase.env"
unset SECRET_KEY SERVICE_ROLE_KEY JWT_SECRET SUPABASE_SECRET_KEY SUPABASE_SERVICE_ROLE_KEY

if [[ "\${API_URL:-}" != "http://127.0.0.1:54321" || "\${DB_URL:-}" != *"127.0.0.1:54322"* ]]; then
  echo "E2E_SUPABASE_ENDPOINTS_MUST_BE_LOCAL" >&2
  exit 1
fi

for baseline in supabase/baseline/*.sql; do
  echo "Applying local baseline: $baseline"
  PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -v ON_ERROR_STOP=1 -f "$baseline"
done

for migration in supabase/migrations/*.sql; do
  echo "Applying local migration: $migration"
  PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -v ON_ERROR_STOP=1 -f "$migration"
done

# Refresh PostgREST after applying DDL outside the Supabase migration runner.
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -v ON_ERROR_STOP=1 -c "NOTIFY pgrst, 'reload schema';"
sleep 1
