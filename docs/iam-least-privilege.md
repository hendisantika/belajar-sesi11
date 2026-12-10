# IAM: Roles & Permissions (Least Privilege)

Identitas terpisah per orang & per service; role berisi kumpulan permission; tidak ada akun bersama.

## Role database

| Role | Login | Hak | Dipakai oleh |
|---|---|---|---|
| `postgres` | ya | superuser | DBA (admin, backup) — bukan aplikasi |
| `flyway_owner` | ya | owner `journal_db`/`auth_db` & skema `journal` (DDL) | migrasi Flyway (langsung :5432) |
| `app_journal` | ya, max 50 koneksi | `SELECT, INSERT, UPDATE` di skema `journal`; **tanpa** `UPDATE/DELETE` di `ledger_entry`; tanpa DDL; tanpa akses `flyway_schema_history` | journal-service (lewat PgBouncer) |
| `app_auth` | ya | hanya `auth_db` (tidak bisa konek ke `journal_db`) | auth-service |
| `auditor_ro` | ya, max 10 | read-only skema `journal` | laporan / auditor (replica) |
| `replicator` | ya | `REPLICATION` saja | streaming replication |
| `pgbouncer_admin`, `pgbouncer_stats` | **tidak** (NOLOGIN) | hanya console admin PgBouncer | operator |

- Role dibuat superuser di `db/primary/00-init-cluster.sh` (CREATE ROLE = objek level cluster).
- Grant per tabel di migrasi `journal-service/src/main/resources/db/migration/V20_11122026_0531__db_roles.sql` (dijalankan `flyway_owner`).
- `ALTER DEFAULT PRIVILEGES FOR ROLE flyway_owner` → tabel baru dari migrasi otomatis mendapat hak yang benar.
- `REVOKE ALL ON DATABASE ... FROM PUBLIC` + `GRANT CONNECT` eksplisit.

Bukti: `./scripts/check-privileges.sh` → `evidence/privileges-*.log` (10 kasus, semua PASS).

## Connection lifecycle & connection exhaustion

- Setiap koneksi PostgreSQL = 1 proses backend (beberapa MB memori). `max_connections` lab = 100.
- `CONNECTION LIMIT` per role mencegah satu service menghabiskan semua slot.
- HikariCP `max-lifetime` (25 menit) < `server_lifetime` PgBouncer (60 menit) agar koneksi diganti oleh pool aplikasi, bukan diputus dari bawah.
- PgBouncer memisahkan koneksi client (banyak, murah) dari koneksi server (sedikit, mahal).

## IAM cloud: upload backup

`iam/backup-writer-policy.json`:

- Aksi minimum: hanya `s3:PutObject`.
- Resource spesifik: satu prefix bucket backup `arn:aws:s3:::acme-accounting-backup/pg/*`.
- Tanpa wildcard (`*`) di aksi.
- Kredensial backup tidak bisa membaca atau menghapus backup (ransomware / kredensial bocor tidak bisa memusnahkan backup). Restore memakai role terpisah.
- Review akses berkala; MFA untuk akses admin & console cloud.
