#!/usr/bin/env bash
# Ringkasan perintah dari slide "PostgreSQL: Backup, Restore & Replikasi".
# Di lab, langkah-langkah ini diotomasi oleh scripts/*.sh dan db/replica/entrypoint-replica.sh.

# Backup (format custom) & restore
pg_dump -Fc -d journal_db -f journal_db_$(date +%F).dump
pg_restore -d journal_restore journal_db_2026-11-06.dump

# Streaming replication: siapkan replica dari primary
pg_basebackup -h 10.0.0.21 -U replicator \
    -D /var/lib/postgresql/16/main -R -X stream -P

# Cek status replikasi di primary
psql -c "select client_addr, state, replay_lag
           from pg_stat_replication;"
