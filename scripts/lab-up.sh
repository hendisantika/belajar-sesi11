#!/usr/bin/env bash
# Menyalakan seluruh lab: primary -> replica -> userlist -> PgBouncer.
source "$(dirname "$0")/_lib.sh"

log "Start primary + replica"
"${DC[@]}" up -d --wait postgres postgres-replica

[[ -s pgbouncer/userlist.txt ]] || ./scripts/gen-userlist.sh

log "Start PgBouncer (:6432)"
"${DC[@]}" up -d pgbouncer
for _ in $(seq 1 30); do
  pgb_admin -At -c "SHOW VERSION;" >/dev/null 2>&1 && break
  sleep 1
done
pgb_admin -c "SHOW VERSION;"

log "Status replikasi:"
./scripts/replication-status.sh
cat <<MSG

Lab siap:
  primary   localhost:5432   (Flyway / admin)
  replica   localhost:5433   (read-only, laporan)
  pgbouncer localhost:6432   (aplikasi)

Berikutnya: jalankan journal-service (Flyway membuat skema), lalu
  ./scripts/check-privileges.sh  ./scripts/backup.sh  ./scripts/restore-verify.sh
  ./scripts/pgbench-demo.sh      ./scripts/demo-sync-async.sh
MSG
