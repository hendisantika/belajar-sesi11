#!/bin/sh
# Dijalankan SEKALI oleh docker-entrypoint saat volume primary masih kosong.
# Role (objek level cluster) dibuat di sini oleh superuser; hak per tabel diatur
# oleh migrasi Flyway V20_11122026_0531__db_roles.sql yang dijalankan role owner terpisah (flyway_owner).
set -eu

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname postgres \
  -v flyway_owner_pass="$FLYWAY_OWNER_PASS" \
  -v app_journal_pass="$APP_JOURNAL_PASS" \
  -v app_auth_pass="$APP_AUTH_PASS" \
  -v auditor_ro_pass="$AUDITOR_RO_PASS" \
  -v replicator_pass="$REPLICATOR_PASS" \
  -v pgbouncer_admin_pass="$PGBOUNCER_ADMIN_PASS" \
  -v pgbouncer_stats_pass="$PGBOUNCER_STATS_PASS" <<'SQL'
SET password_encryption = 'scram-sha-256';

-- Owner skema & migrasi (Flyway). Bukan superuser.
CREATE ROLE flyway_owner LOGIN PASSWORD :'flyway_owner_pass';

-- Satu role per service, hanya DML (hak detail diberikan di V20_11122026_0531__db_roles.sql)
CREATE ROLE app_journal LOGIN PASSWORD :'app_journal_pass' CONNECTION LIMIT 50;
CREATE ROLE app_auth    LOGIN PASSWORD :'app_auth_pass'    CONNECTION LIMIT 50;

-- Auditor & laporan: read-only
CREATE ROLE auditor_ro  LOGIN PASSWORD :'auditor_ro_pass'  CONNECTION LIMIT 10;

-- Streaming replication
CREATE ROLE replicator  WITH REPLICATION LOGIN PASSWORD :'replicator_pass';

-- Hanya untuk console admin PgBouncer (tidak bisa login ke PostgreSQL)
CREATE ROLE pgbouncer_admin NOLOGIN PASSWORD :'pgbouncer_admin_pass';
CREATE ROLE pgbouncer_stats NOLOGIN PASSWORD :'pgbouncer_stats_pass';

CREATE DATABASE journal_db OWNER flyway_owner;
CREATE DATABASE auth_db    OWNER flyway_owner;
CREATE DATABASE bench_db;

-- Tidak ada akses default untuk PUBLIC
REVOKE ALL ON DATABASE journal_db FROM PUBLIC;
REVOKE ALL ON DATABASE auth_db    FROM PUBLIC;
GRANT CONNECT ON DATABASE journal_db TO app_journal, auditor_ro;
GRANT CONNECT ON DATABASE auth_db    TO app_auth, auditor_ro;

-- search_path di level role (bukan SET sesi) -> aman di PgBouncer transaction mode
ALTER ROLE flyway_owner IN DATABASE journal_db SET search_path = journal, public;
ALTER ROLE app_journal  IN DATABASE journal_db SET search_path = journal, public;
ALTER ROLE auditor_ro   IN DATABASE journal_db SET search_path = journal, public;

-- Slot replikasi agar WAL tidak dibuang sebelum replica menerimanya
SELECT pg_create_physical_replication_slot('replica1');

\connect journal_db
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT pg_read_all_stats TO auditor_ro;
SQL

# Izinkan koneksi replikasi dari jaringan docker (SCRAM)
echo "host replication replicator all scram-sha-256" >> "$PGDATA/pg_hba.conf"
