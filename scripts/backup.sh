#!/usr/bin/env bash
# Backup logis journal_db (pg_dump -Fc) + globals (role) + manifest verifikasi.
# Hasil: backups/journal_db_<stamp>.dump, .manifest, .sha256, globals_<stamp>.sql
#        evidence/backup-<stamp>.log
source "$(dirname "$0")/_lib.sh"

STAMP="$(date +%F_%H%M%S)"
DUMP="journal_db_${STAMP}.dump"
LOG="evidence/backup-${STAMP}.log"

verify_source() { psql_primary journal_db -q -At -F ' = ' -f /sql/verify-restore.sql; }

{
  log "Backup journal_db -> backups/$DUMP"
  BEFORE="$(verify_source)"

  START=$(date +%s)
  "${DC[@]}" exec -T postgres pg_dump -U postgres -Fc -d journal_db -f "/backups/$DUMP"
  "${DC[@]}" exec -T postgres sh -c "pg_dumpall -U postgres --globals-only --no-role-passwords > /backups/globals_${STAMP}.sql"
  END=$(date +%s)

  AFTER="$(verify_source)"
  if [[ "$BEFORE" != "$AFTER" ]]; then
    log "PERINGATAN: data berubah selama backup -> manifest tidak bisa dipakai sebagai acuan."
    log "Jalankan ulang saat penulisan dihentikan (maintenance mode / PAUSE di PgBouncer)."
    exit 2
  fi
  echo "$AFTER" > "backups/${DUMP}.manifest"
  (cd backups && shasum -a 256 "$DUMP" > "${DUMP}.sha256")

  log "Durasi backup : $((END - START)) detik"
  log "Ukuran dump   : $(du -h "backups/$DUMP" | cut -f1)"
  log "SHA-256       : $(cut -d' ' -f1 "backups/${DUMP}.sha256")"
  log "Isi arsip     : $("${DC[@]}" exec -T postgres pg_restore -l "/backups/$DUMP" | grep -c '^[0-9]') objek (pg_restore -l)"
  log "Manifest sumber (acuan verifikasi restore):"
  sed 's/^/    /' "backups/${DUMP}.manifest"
  log "Langkah berikut: kirim ke offsite (lihat iam/backup-writer-policy.json), contoh:"
  log "    aws s3 cp backups/$DUMP s3://acme-accounting-backup/pg/$DUMP"
  log "Lalu uji restore: ./scripts/restore-verify.sh backups/$DUMP"
} 2>&1 | tee "$LOG"
