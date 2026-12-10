#!/usr/bin/env bash
# Membuat pgbouncer/userlist.txt dari hash SCRAM di pg_authid (jalankan sebagai superuser).
source "$(dirname "$0")/_lib.sh"

OUT=pgbouncer/userlist.txt
log "Mengambil hash SCRAM dari pg_authid -> $OUT"
psql_primary postgres -At -c "
  SELECT format('\"%s\" \"%s\"', rolname, rolpassword)
    FROM pg_authid
   WHERE rolname IN ('app_journal','app_auth','auditor_ro','postgres','pgbouncer_admin','pgbouncer_stats')
   ORDER BY rolname" > "$OUT.tmp"
mv "$OUT.tmp" "$OUT"
# Berisi rahasia. 644 agar user "postgres" di container PgBouncer bisa membaca bind mount;
# di server sungguhan gunakan 600 dengan owner user pgbouncer.
chmod 644 "$OUT"
log "Selesai: $(wc -l < "$OUT" | tr -d ' ') user. File ini TIDAK di-commit (.gitignore)."
