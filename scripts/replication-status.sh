#!/usr/bin/env bash
# Status streaming replication di primary & replica (pantau replay_lag).
source "$(dirname "$0")/_lib.sh"

echo "== Primary: pg_stat_replication"
psql_primary postgres -c "
  SELECT application_name, client_addr, state, sync_state,
         write_lag, flush_lag, replay_lag,
         pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn)) AS replay_gap
    FROM pg_stat_replication;"
psql_primary postgres -At -c "SELECT 'synchronous_standby_names = ''' || current_setting('synchronous_standby_names') || '''';"

echo "== Replica"
psql_replica postgres -c "
  SELECT pg_is_in_recovery()                          AS is_replica,
         pg_last_xact_replay_timestamp()              AS data_as_of,
         CASE WHEN pg_last_wal_receive_lsn() = pg_last_wal_replay_lsn() THEN 0
              ELSE round(extract(epoch FROM now() - pg_last_xact_replay_timestamp())::numeric, 1) END AS lag_seconds,
         pg_is_wal_replay_paused()                    AS replay_paused;"
echo "Catatan: lag_seconds = 0 bila semua WAL yang diterima sudah di-replay (primary idle bukan berarti lag)."
echo "         replay_gap (byte) di primary = 0 berarti replica sudah sinkron."
