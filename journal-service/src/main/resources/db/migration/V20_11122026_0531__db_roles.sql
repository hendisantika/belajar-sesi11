-- Role dibuat oleh superuser di db/primary/00-init-cluster.sh (CREATE ROLE = objek cluster).
-- Migrasi ini dijalankan flyway_owner (owner skema) dan hanya mengatur hak akses.

-- Role aplikasi: hanya DML pada skemanya sendiri, tanpa DDL
GRANT USAGE ON SCHEMA journal TO app_journal;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA journal TO app_journal;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA journal TO app_journal;
REVOKE UPDATE, DELETE ON journal.ledger_entry FROM app_journal;        -- ledger append-only
REVOKE ALL ON journal.flyway_schema_history FROM app_journal;          -- riwayat migrasi bukan urusan aplikasi

-- Role auditor: read-only
GRANT USAGE ON SCHEMA journal TO auditor_ro;
GRANT SELECT ON ALL TABLES IN SCHEMA journal TO auditor_ro;

-- Tabel yang dibuat Flyway nanti otomatis ikut mendapat hak
ALTER DEFAULT PRIVILEGES FOR ROLE flyway_owner IN SCHEMA journal
    GRANT SELECT, INSERT, UPDATE ON TABLES TO app_journal;
ALTER DEFAULT PRIVILEGES FOR ROLE flyway_owner IN SCHEMA journal
    GRANT USAGE ON SEQUENCES TO app_journal;
ALTER DEFAULT PRIVILEGES FOR ROLE flyway_owner IN SCHEMA journal
    GRANT SELECT ON TABLES TO auditor_ro;

-- Migrasi (Flyway) memakai role owner yang terpisah: flyway_owner
