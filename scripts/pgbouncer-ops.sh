#!/usr/bin/env bash
# Operasi PgBouncer: PAUSE -> restart PostgreSQL -> RESUME tanpa error di aplikasi.
source "$(dirname "$0")/_lib.sh"

LOG="evidence/pgbouncer-ops-$(date +%F_%H%M%S).log"

{
  echo "=== PgBouncer PAUSE / RELOAD / RESUME ==="
  psql_primary bench_db -q -At -c "SELECT 1 FROM pgbench_accounts LIMIT 1" >/dev/null 2>&1 \
    || "${DC[@]}" exec -T postgres pgbench -h localhost -U postgres -i -s 10 -q bench_db

  # Pastikan pool sehat dulu (cached login error PgBouncer bertahan server_login_retry = 15 detik)
  for _ in $(seq 1 30); do
    "${DC[@]}" exec -T postgres-replica psql -h pgbouncer -p 6432 -U postgres -d bench_db -Atc "SELECT 1" >/dev/null 2>&1 && break
    sleep 1
  done

  # Klien beban dijalankan dari container replica (bukan container primary yang akan di-restart)
  log "Beban baca 20 detik lewat PgBouncer (simulasi aplikasi)"
  "${DC[@]}" exec -T postgres-replica pgbench -h pgbouncer -p 6432 -U postgres -c 10 -j 2 -S -T 20 -P 2 bench_db \
    > evidence/.ops.out 2>&1 &
  PID=$!
  sleep 4

  log "PAUSE bench_db  -- tunggu transaksi selesai, tahan request baru"
  pgb_admin -c "PAUSE bench_db;"
  pgb_admin -c "SHOW POOLS;" | sed -n '1,2p;/bench_db/p'

  log "Restart PostgreSQL (maintenance) selagi client ditahan PgBouncer"
  "${DC[@]}" restart postgres >/dev/null
  until "${DC[@]}" exec -T postgres pg_isready -U postgres >/dev/null 2>&1; do sleep 1; done

  log "RELOAD  -- baca ulang pgbouncer.ini (mis. host primary baru setelah failover)"
  pgb_admin -c "RELOAD;"
  log "RESUME bench_db -- client yang tertahan diproses"
  pgb_admin -c "RESUME bench_db;"

  wait $PID || true
  cat evidence/.ops.out
  rm -f evidence/.ops.out
  echo
  log "SHOW LISTS / SHOW VERSION:"
  pgb_admin -c "SHOW LISTS;" -c "SHOW VERSION;"
  log "Perhatikan: 'failed' = 0 -> aplikasi tidak menerima error; hanya latency naik saat PAUSE."
} 2>&1 | tee "$LOG"
