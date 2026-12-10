#!/usr/bin/env bash
# Cheat Sheet 8: Backup, Restore & Maintenance
# Format directory (-Fd) mendukung backup & restore paralel dengan -j.
# (Versi otomatis + verifikasi: scripts/backup.sh dan scripts/restore-verify.sh)

# Backup
pg_dump -Fc -d journal_db -f journal_$(date +%F).dump          # custom format
pg_dump -Fd -j 4 -d journal_db -f journal_dir/                  # paralel (directory)
pg_dump --schema-only -d journal_db > schema.sql                # hanya struktur
pg_dump -t journal.ledger_entry -Fc -d journal_db -f ledger.dump  # satu tabel
pg_dumpall --globals-only > roles.sql                           # role & tablespace

# Restore
createdb journal_restore
pg_restore -d journal_restore -j 4 journal_2026-11-20.dump
pg_restore -l journal_2026-11-20.dump | less                    # lihat isi arsip

# Maintenance (psql)
psql -d journal_db -c "VACUUM (ANALYZE, VERBOSE) journal.ledger_entry;"
psql -d journal_db -c "REINDEX INDEX CONCURRENTLY journal.idx_ledger_account_date;"
psql -d journal_db -c "SELECT relname, n_dead_tup, last_autovacuum FROM pg_stat_user_tables
                       ORDER BY n_dead_tup DESC LIMIT 5;"
psql -c "SELECT client_addr, state, replay_lag FROM pg_stat_replication;"
