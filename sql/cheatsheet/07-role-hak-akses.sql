-- Cheat Sheet 7: Role & Hak Akses
-- ALTER DEFAULT PRIVILEGES agar tabel baru dari migrasi otomatis mendapat hak yang benar.
-- (Di lab: role dibuat di db/primary/00-init-cluster.sh, grant di Flyway V20_11122026_0531__db_roles.sql)

-- Role aplikasi dengan password (SCRAM)
SET password_encryption = 'scram-sha-256';
CREATE ROLE app_journal LOGIN PASSWORD 'ganti-dengan-secret' CONNECTION LIMIT 50;

-- Hak akses minimum
GRANT CONNECT ON DATABASE journal_db TO app_journal;
GRANT USAGE ON SCHEMA journal TO app_journal;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA journal TO app_journal;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA journal TO app_journal;

-- Tabel yang dibuat Flyway nanti otomatis ikut mendapat hak
ALTER DEFAULT PRIVILEGES FOR ROLE flyway_owner IN SCHEMA journal
    GRANT SELECT, INSERT, UPDATE ON TABLES TO app_journal;

-- Role read-only untuk auditor & laporan
CREATE ROLE auditor_ro LOGIN PASSWORD '...';
GRANT pg_read_all_data TO auditor_ro;            -- PostgreSQL 14+ (lab memakai GRANT SELECT per skema)

REVOKE UPDATE ON journal.ledger_entry FROM app_journal;   -- ledger append-only
-- \du+                                                    -- cek hasil di psql
