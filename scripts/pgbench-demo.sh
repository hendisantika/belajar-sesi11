#!/usr/bin/env bash
# Uji beban: 300 client langsung ke PostgreSQL (max_connections=100) vs lewat PgBouncer.
# Pakai: CLIENTS=300 DURATION=30 ./scripts/pgbench-demo.sh
source "$(dirname "$0")/_lib.sh"

CLIENTS="${CLIENTS:-300}"
DURATION="${DURATION:-30}"
LOG="evidence/pgbench-$(date +%F_%H%M%S).log"

pgbench_in() { "${DC[@]}" exec -T postgres pgbench "$@"; }

{
  echo "=== pgbench: ${CLIENTS} client, ${DURATION}s ==="
  log "Siapkan data uji pgbench (sekali) di bench_db"
  if ! psql_primary bench_db -q -At -c "SELECT 1 FROM pgbench_accounts LIMIT 1" >/dev/null 2>&1; then
    pgbench_in -h localhost -p 5432 -U postgres -i -s 10 -q bench_db
  fi

  echo
  log "A. ${CLIENTS} client LANGSUNG ke PostgreSQL :5432 (max_connections=100)"
  set +e
  pgbench_in -h localhost -p 5432 -U postgres -c "$CLIENTS" -j 4 -T "$DURATION" bench_db 2>&1 | grep -E 'too many clients|FATAL|error|tps|latency|number of' | sort -u | head -8
  set -e
  echo "   -> diharapkan: FATAL: sorry, too many clients already"

  echo
  log "B. ${CLIENTS} client lewat PgBouncer :6432 (default_pool_size=20)"
  pgbench_in -h pgbouncer -p 6432 -U postgres -c "$CLIENTS" -j 4 -T "$DURATION" bench_db > "evidence/.pgbench-b.out" 2>&1 &
  PID=$!

  sleep $(( DURATION / 3 ))
  log "   SHOW POOLS selama B berjalan (cl_active/cl_waiting tinggi, sv_active <= 20 + reserve):"
  pgb_admin -c "SHOW POOLS;" | sed -n '1,2p;/bench_db/p'
  log "   Koneksi nyata di PostgreSQL ke bench_db:"
  psql_primary postgres -At -c "SELECT count(*) FROM pg_stat_activity WHERE datname = 'bench_db';" | sed 's/^/      /'

  wait $PID
  grep -E 'number of clients|number of transactions actually|failed|latency average|tps' evidence/.pgbench-b.out
  rm -f evidence/.pgbench-b.out
  echo
  log "Kesimpulan: tanpa pooler 300 client ditolak; lewat PgBouncer semua dilayani (antre sebentar)."
} 2>&1 | tee "$LOG"
