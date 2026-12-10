#!/usr/bin/env bash
# Membandingkan replikasi asynchronous vs synchronous: latency tulis, RPO, stale read.
source "$(dirname "$0")/_lib.sh"

LOG="evidence/replication-sync-async-$(date +%F_%H%M%S).log"
DUR="${DURATION:-10}"

write_latency() {   # pgbench tulis (tpcb-like, -N) langsung ke primary
  "${DC[@]}" exec -T postgres pgbench -h localhost -U postgres -c 4 -j 2 -N -T "$DUR" bench_db 2>&1 \
    | grep -E 'latency average|tps' | sed 's/^/      /'
}

{
  echo "=== Synchronous vs Asynchronous Replication ==="
  psql_primary bench_db -q -At -c "SELECT 1 FROM pgbench_accounts LIMIT 1" >/dev/null 2>&1 \
    || "${DC[@]}" exec -T postgres pgbench -h localhost -U postgres -i -s 10 -q bench_db
  psql_primary bench_db -q -c "CREATE TABLE IF NOT EXISTS replication_probe(id serial PRIMARY KEY, note text, created_at timestamptz DEFAULT now());"

  echo; log "1. ASYNC: latency tulis"
  ./scripts/replication-mode.sh async >/dev/null
  write_latency

  echo; log "2. SYNC: latency tulis (commit menunggu konfirmasi replica1)"
  ./scripts/replication-mode.sh sync | sed 's/^/      /'
  write_latency

  echo; log "3. SYNC + replica mati: COMMIT TERTAHAN (statement_timeout pun tidak menolong)"
  "${DC[@]}" stop postgres-replica >/dev/null
  "${DC[@]}" exec -T postgres sh -c \
    "nohup psql -U postgres -d bench_db -c \"INSERT INTO replication_probe(note) VALUES ('sync tanpa replica')\" > /tmp/syncrep.out 2>&1 &"
  sleep 3
  echo "      Sesi yang menunggu konfirmasi replica (wait_event = SyncRep):"
  psql_primary postgres -c "SELECT pid, wait_event_type, wait_event, now() - xact_start AS menunggu, left(query, 50) AS query
                              FROM pg_stat_activity WHERE wait_event = 'SyncRep';" | sed 's/^/      /'
  echo "      Batalkan tunggunya (pg_cancel_backend) agar demo lanjut:"
  psql_primary postgres -At -c "SELECT pg_cancel_backend(pid) FROM pg_stat_activity WHERE wait_event = 'SyncRep';" >/dev/null
  sleep 1
  "${DC[@]}" exec -T postgres cat /tmp/syncrep.out | sed 's/^/      /'
  echo "      -> commit lokal SUDAH terjadi tetapi belum ada di replica; tanpa cancel aplikasi akan 'hang'."
  "${DC[@]}" start postgres-replica >/dev/null
  until "${DC[@]}" exec -T postgres-replica pg_isready -U postgres >/dev/null 2>&1; do sleep 1; done
  sleep 2

  echo; log "4. ASYNC: stale read di replica (replay dijeda untuk mensimulasikan lag)"
  ./scripts/replication-mode.sh async >/dev/null
  psql_replica postgres -q -At -c "SELECT pg_wal_replay_pause();" >/dev/null
  psql_primary bench_db -q -c "INSERT INTO replication_probe(note) VALUES ('ditulis saat replica lag');"
  P="$(psql_primary bench_db -At -c 'SELECT count(*) FROM replication_probe')"
  Q="$(psql_replica bench_db -At -c 'SELECT count(*) FROM replication_probe')"
  echo "      primary: $P baris | replica: $Q baris  -> replica STALE"
  psql_replica postgres -At -c "SELECT 'replay dijeda = ' || pg_is_wal_replay_paused() || ', WAL diterima tapi belum di-replay = ' || pg_size_pretty(pg_wal_lsn_diff(pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn()));" | sed 's/^/      /'
  psql_replica postgres -q -At -c "SELECT pg_wal_replay_resume();" >/dev/null
  sleep 2
  Q="$(psql_replica bench_db -At -c 'SELECT count(*) FROM replication_probe')"
  echo "      setelah replay dilanjutkan: replica $Q baris"

  echo
  log "Ringkasan: sync -> RPO ~0 tapi latency tulis lebih tinggi & tulis tertahan bila replica bermasalah;"
  log "           async -> latency rendah tapi transaksi terakhir bisa hilang saat failover & ada stale read."
  log "Batas read replica: laporan boleh dari replica (tampilkan data_as_of); validasi posting / cek saldo WAJIB ke primary."
} 2>&1 | tee "$LOG"
