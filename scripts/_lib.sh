#!/usr/bin/env bash
# Helper bersama untuk semua skrip lab. Di-source, bukan dijalankan langsung.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f .env ]]; then
  echo "File .env belum ada. Jalankan: cp .env.example .env  (lalu ganti password-nya)" >&2
  exit 1
fi
set -a; source .env; set +a

DC=(docker compose)
mkdir -p evidence backups

ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "[$(ts)] $*"; }

# psql di container primary sebagai superuser: psql_primary <db> [args...]
psql_primary() { local db="$1"; shift; "${DC[@]}" exec -T postgres psql -U postgres -d "$db" -v ON_ERROR_STOP=1 "$@"; }
# psql di container replica (read-only)
psql_replica() { local db="$1"; shift; "${DC[@]}" exec -T postgres-replica psql -U postgres -d "$db" -v ON_ERROR_STOP=1 "$@"; }
# console admin PgBouncer (database virtual "pgbouncer"), dijalankan dari container primary
pgb_admin() {
  "${DC[@]}" exec -T -e PGPASSWORD="$PGBOUNCER_ADMIN_PASS" postgres \
    psql -h pgbouncer -p 6432 -U pgbouncer_admin -d pgbouncer "$@"
}
