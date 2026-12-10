#!/usr/bin/env bash
# Restore dump ke instance UJI terisolasi (postgres-restore :5434, bukan production),
# lalu bandingkan jumlah akun, jurnal, total debit/kredit, dan checksum dengan manifest.
# Pakai: ./scripts/restore-verify.sh [backups/journal_db_<stamp>.dump] [--keep]
source "$(dirname "$0")/_lib.sh"

DUMP_PATH="${1:-$(ls -t backups/journal_db_*.dump 2>/dev/null | head -1 || true)}"
KEEP="${2:-}"
[[ -n "$DUMP_PATH" && -f "$DUMP_PATH" ]] || { echo "Dump tidak ditemukan. Jalankan ./scripts/backup.sh dulu." >&2; exit 1; }
DUMP="$(basename "$DUMP_PATH")"
STAMP_SRC="${DUMP#journal_db_}"; STAMP_SRC="${STAMP_SRC%.dump}"
MANIFEST="backups/${DUMP}.manifest"
STAMP="$(date +%F_%H%M%S)"
LOG="evidence/restore-verification-${STAMP}.log"
R=("${DC[@]}" --profile restore)

psql_restore() { local db="$1"; shift; "${R[@]}" exec -T postgres-restore psql -U postgres -d "$db" "$@"; }

{
  echo "=== Backup-Restore Verification Log ==="
  log "Dump      : $DUMP"
  log "Target    : postgres-restore (localhost:${PG_RESTORE_PORT:-5434}) - instance uji terisolasi"

  if [[ -f "backups/${DUMP}.sha256" ]]; then
    (cd backups && shasum -a 256 -c "${DUMP}.sha256") && log "Checksum file dump OK"
  fi

  START=$(date +%s)
  log "1. Start instance uji kosong"
  "${R[@]}" up -d --wait --force-recreate postgres-restore >/dev/null

  log "2. Restore globals (role) - error 'already exists' untuk role postgres wajar"
  psql_restore postgres -q -f "/backups/globals_${STAMP_SRC}.sql" 2>&1 | grep -v 'already exists' || true

  log "3. createdb + pg_restore -j 4"
  psql_restore postgres -q -c "CREATE DATABASE journal_restore;"
  set +e
  "${R[@]}" exec -T postgres-restore pg_restore -U postgres -d journal_restore -j 4 "/backups/$DUMP"
  RC=$?
  set -e
  END=$(date +%s)
  log "   pg_restore exit code: $RC ; durasi restore: $((END - START)) detik (komponen RTO)"

  log "4. Verifikasi (jumlah, total, checksum)"
  RESTORED="$(psql_restore journal_restore -q -At -F ' = ' -f /sql/verify-restore.sql)"
  SOURCE="$(cat "$MANIFEST")"

  printf '\n%-14s | %-34s | %-34s | %s\n' "item" "sumber (manifest)" "hasil restore" "status"
  printf -- '---------------+------------------------------------+------------------------------------+-------\n'
  FAIL=0
  while IFS= read -r line; do
    key="${line%% = *}"; src="${line#* = }"
    dst="$(grep "^${key} = " <<<"$RESTORED" | sed 's/^[^=]*= //')"
    if [[ "$src" == "$dst" ]]; then st="OK"; else st="BEDA"; FAIL=1; fi
    printf '%-14s | %-34s | %-34s | %s\n' "$key" "$src" "$dst" "$st"
  done <<<"$SOURCE"

  DEBIT="$(grep '^total_debit = ' <<<"$RESTORED" | sed 's/^[^=]*= //')"
  CREDIT="$(grep '^total_credit = ' <<<"$RESTORED" | sed 's/^[^=]*= //')"
  echo
  if [[ "$DEBIT" == "$CREDIT" ]]; then log "total_debit = total_credit ($DEBIT) -> neraca seimbang"; else log "NERACA TIDAK SEIMBANG"; FAIL=1; fi

  echo
  if [[ $FAIL -eq 0 && $RC -eq 0 ]]; then
    log "HASIL: PASS - restore terverifikasi"
  else
    log "HASIL: FAIL - jangan arahkan aplikasi ke hasil restore ini"
  fi

  if [[ "$KEEP" != "--keep" ]]; then
    "${R[@]}" rm -sf postgres-restore >/dev/null 2>&1
    log "Instance uji dihapus (pakai --keep untuk membiarkannya hidup di :${PG_RESTORE_PORT:-5434})"
  fi
  [[ $FAIL -eq 0 && $RC -eq 0 ]]
} 2>&1 | tee "$LOG"
