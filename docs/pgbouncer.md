# Connection Pooling dengan PgBouncer

## Kenapa?

7 instance × 10 Hikari = 70 koneksi + admin + migrasi → mendekati `max_connections = 100`;
scale out sedikit lagi → `FATAL: sorry, too many clients already`.
Dengan PgBouncer, ratusan koneksi client ditampung; ke PostgreSQL hanya `default_pool_size`
per (database, user). Client antre sebentar, bukan ditolak.

```
Spring Boot ×N (HikariCP max 10) ──► PgBouncer :6432 (max_client_conn 500, default_pool_size 20) ──► PostgreSQL :5432 (max_connections 100)
Flyway ──────────────────────────────────────────────────────────────────────────────────────────► PostgreSQL :5432 (langsung, butuh sesi)
Laporan (auditor_ro) ────────────────────────────────────────────────────────────────────────────► Replica :5433
```

## Pool mode

| Aspek | session | **transaction** (dipakai di lab) | statement |
|---|---|---|---|
| Koneksi server dikembalikan | saat client disconnect | saat COMMIT/ROLLBACK | setelah setiap statement |
| Efisiensi | rendah | tinggi | paling tinggi |
| Fitur sesi (SET, LISTEN, temp table) | didukung | tidak | tidak |
| Transaksi multi-statement | didukung | didukung | tidak |
| Cocok untuk | aplikasi lama, migrasi, tool admin | API Spring Boot (HikariCP) | kasus khusus autocommit |

## Batasan transaction mode & solusinya di lab

| Fitur | Status | Solusi yang dipakai |
|---|---|---|
| `SET search_path` sesi | hilang di transaksi berikutnya | `ALTER ROLE app_journal IN DATABASE journal_db SET search_path = journal, public` (di `00-init-cluster.sh`) |
| Prepared statement (JDBC) | didukung PgBouncer 1.21+ | `max_prepared_statements = 100`; versi lama: `?prepareThreshold=0` |
| Advisory lock sesi | tidak aman | `pg_advisory_xact_lock` |
| LISTEN / NOTIFY | tidak didukung | koneksi langsung / pool session terpisah |
| Temporary table antar transaksi | tidak aman | buat & pakai dalam satu transaksi |
| Migrasi Flyway | butuh lock & sesi | `spring.flyway.url` langsung ke 5432 dengan role `flyway_owner` |

## Sizing

- Koneksi server = Σ(database × user) × `default_pool_size` + reserve → harus < `max_connections` − cadangan admin.
- Total Hikari semua instance ≤ `max_client_conn`.
- Titik awal: `default_pool_size ≈ 2–4 × core CPU PostgreSQL`, Hikari 10 per instance; naikkan hanya bila `cl_waiting` tinggi.
- Ukur dengan `SHOW POOLS` & latency, jangan menebak.

## Autentikasi

`auth_type = scram-sha-256`, `auth_file = userlist.txt` berisi hash SCRAM yang **sama persis** dengan `pg_authid`.
Dibuat otomatis oleh `./scripts/gen-userlist.sh` (file tidak di-commit). Alternatif tanpa menyalin hash: `auth_query`.
Setelah password role diganti, jalankan lagi `gen-userlist.sh` lalu `RELOAD;`.

## Monitoring (`psql -h localhost -p 6432 -U pgbouncer_admin pgbouncer`)

```sql
SHOW POOLS;    -- cl_active, cl_waiting (>0 terus = pool kurang), sv_active, sv_idle, maxwait (alarm bila naik)
SHOW STATS;    -- total_xact_count, avg_xact_time, avg_wait_time
SHOW CLIENTS;  -- koneksi dari aplikasi
SHOW SERVERS;  -- koneksi ke PostgreSQL
SHOW CONFIG;   -- nilai konfigurasi aktif
```

## Hasil uji beban (`./scripts/pgbench-demo.sh`, lihat `evidence/pgbench-*.log`)

| Skenario | Hasil |
|---|---|
| A. 300 client langsung ke :5432 | `FATAL: sorry, too many clients already` |
| B. 300 client lewat :6432 | 0 gagal, ≈ 5.600–6.100 tps; `SHOW POOLS`: cl_active 21, **cl_waiting 279**, **sv_active 20**; koneksi nyata ke bench_db = 20 |

## Operasi (`./scripts/pgbouncer-ops.sh`, lihat `evidence/pgbouncer-ops-*.log`)

`PAUSE` → restart PostgreSQL → `RELOAD` → `RESUME` saat pgbench berjalan: **0 transaksi gagal**, tps turun ±2 detik lalu normal.
`server_login_retry = 3` (default 15) mempercepat pulih setelah restart.

## Checklist

- [x] PgBouncer berjalan di :6432 (Docker Compose)
- [x] `pool_mode = transaction`, pool size terdokumentasi
- [x] Autentikasi SCRAM (userlist / auth_query)
- [x] Service Spring konek lewat 6432, Flyway lewat 5432
- [x] `SHOW POOLS` dipahami (cl_waiting, maxwait)
- [x] pgbench 300 client berhasil lewat PgBouncer
- [x] PAUSE/RELOAD/RESUME dicoba
- [x] Runbook mencatat langkah failover via RELOAD (`docs/runbook-database-recovery.md`)
