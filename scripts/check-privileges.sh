#!/usr/bin/env bash
# Bukti least privilege: setiap role hanya boleh melakukan yang dibutuhkan.
source "$(dirname "$0")/_lib.sh"

LOG="evidence/privileges-$(date +%F_%H%M%S).log"
FAIL=0

# check <deskripsi> <role> <password> <db> <ok|deny> <sql>
check() {
  local desc="$1" role="$2" pass="$3" db="$4" expect="$5" sql="$6" out actual
  set +e
  out="$("${DC[@]}" exec -T -e PGPASSWORD="$pass" postgres \
          psql -h localhost -U "$role" -d "$db" -v ON_ERROR_STOP=1 -q -At -c "$sql" 2>&1)"
  if [[ $? -eq 0 ]]; then actual=ok; else actual=deny; fi
  set -e
  local st=PASS; [[ "$actual" == "$expect" ]] || { st=FAIL; FAIL=1; }
  printf '%-4s | %-12s | %-6s | %-58s | %s\n' "$st" "$role" "$expect" "$desc" "$(head -1 <<<"$out" | cut -c1-70)"
}

{
  echo "=== Least Privilege Check ($(ts)) ==="
  printf '%-4s | %-12s | %-6s | %-58s | %s\n' "stat" "role" "expect" "kasus" "output"
  check "SELECT akun"                               app_journal "$APP_JOURNAL_PASS" journal_db ok   "SELECT count(*) FROM account"
  check "INSERT jurnal (di-rollback)"               app_journal "$APP_JOURNAL_PASS" journal_db ok   "BEGIN; INSERT INTO journal_entry(number, entry_date, description, status) VALUES ('PRIV-TEST', current_date, 'cek hak', 'DRAFT'); ROLLBACK;"
  check "UPDATE ledger_entry (ledger append-only)"  app_journal "$APP_JOURNAL_PASS" journal_db deny "UPDATE ledger_entry SET debit = debit WHERE id = 1"
  check "DELETE ledger_entry"                       app_journal "$APP_JOURNAL_PASS" journal_db deny "DELETE FROM ledger_entry WHERE id = 1"
  check "DDL: CREATE TABLE di skema journal"        app_journal "$APP_JOURNAL_PASS" journal_db deny "CREATE TABLE journal.hack(id int)"
  check "DDL: DROP TABLE account"                   app_journal "$APP_JOURNAL_PASS" journal_db deny "DROP TABLE account"
  check "Ubah riwayat Flyway"                       app_journal "$APP_JOURNAL_PASS" journal_db deny "DELETE FROM flyway_schema_history"
  check "SELECT ledger (read-only)"                 auditor_ro  "$AUDITOR_RO_PASS"  journal_db ok   "SELECT count(*) FROM ledger_entry"
  check "INSERT akun"                               auditor_ro  "$AUDITOR_RO_PASS"  journal_db deny "INSERT INTO account(code, name, type) VALUES ('9999','x','ASSET')"
  check "Konek ke journal_db (service lain)"        app_auth    "$APP_AUTH_PASS"    journal_db deny "SELECT 1"
  echo
  [[ $FAIL -eq 0 ]] && echo "HASIL: PASS - semua hak sesuai least privilege" || echo "HASIL: FAIL"
} 2>&1 | tee "$LOG"
