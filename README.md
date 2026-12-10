# belajar-sesi11
Belajar Sesi 11 - Spring Boot Training

**PostgreSQL Operations: Backup, Replication & PgBouncer** — Enterprise Java & Spring Boot Engineering, Modul 03, Sesi 11.

Role least privilege, backup/restore dan verifikasinya, streaming replication (sync vs async), PgBouncer, dan runbook RPO/RTO.

## Isi repository

| Path | Isi |
|---|---|
| `compose.yaml` | PostgreSQL 19 (alpine3.24) primary (:5432) + replica streaming (:5433) + PgBouncer (:6432) + instance uji restore (:5434, profile `restore`) |
| `db/primary/00-init-cluster.sh` | role least privilege, database, slot replikasi, `pg_hba` replikasi |
| `db/replica/entrypoint-replica.sh` | `pg_basebackup -R -X stream -S replica1` lalu start hot standby |
| `pgbouncer/pgbouncer.ini` | transaction mode, 500 client, 20 koneksi server per pool, prepared statement |
| `journal-service/` | Spring Boot 4.2 (Java 25 LTS): datasource → PgBouncer :6432, Flyway → :5432, laporan → replica :5433 |
| `scripts/` | lab-up, backup, restore-verify, check-privileges, pgbench-demo, pgbouncer-ops, demo-sync-async, replication-status/mode |
| `sql/verify-restore.sql` | jumlah akun, jurnal, total debit/kredit, checksum ledger |
| `sql/cheatsheet/` | PostgreSQL cheat sheet 1–8 |
| `iam/backup-writer-policy.json` | IAM policy S3 hanya `PutObject` ke prefix backup |
| `docs/` | runbook recovery, sync vs async, PgBouncer, IAM |
| `evidence/` | **log bukti** hasil menjalankan skrip (deliverable) |

## Menjalankan

Prasyarat: Docker, Java 25 (LTS), Maven.

Konvensi migrasi Flyway: `Vx_DDMMYYYY_HHMM__description.sql` (contoh `V20_11122026_0531__db_roles.sql`).

```bash
cp .env.example .env          # ganti semua password; ganti port bila bentrok dengan PostgreSQL lokal
./scripts/lab-up.sh           # primary -> replica -> userlist.txt -> PgBouncer

cd journal-service && mvn spring-boot:run   # Flyway (V1 skema, V2 seed, V20 grants) lalu app di :8081
```

Coba API:

```bash
curl localhost:8081/api/accounts
curl -XPOST localhost:8081/api/journals -H 'Content-Type: application/json' -d '{
  "number":"JV-API-001","entryDate":"2026-12-11","description":"Bayar sewa",
  "lines":[{"accountCode":"5102","debit":2500000},{"accountCode":"1102","credit":2500000}]}'
curl localhost:8081/api/accounts/1102/balance        # dari primary
curl localhost:8081/api/reports/trial-balance        # dari replica + dataAsOf / replicaLagSeconds
curl localhost:8081/api/ops/connection               # user, search_path, pid server, statistik Hikari
```

## Hands-on

| # | Langkah | Perintah | Bukti |
|---|---|---|---|
| 1 | Role DB `app_journal` & `auditor_ro` least privilege | `./scripts/check-privileges.sh` | `evidence/privileges-*.log` |
| 2 | Backup `pg_dump -Fc` | `./scripts/backup.sh` | `evidence/backup-*.log` |
| 3 | Restore ke DB uji + verifikasi jumlah/total/checksum | `./scripts/restore-verify.sh` | `evidence/restore-verification-*.log` |
| 4 | PgBouncer: 300 client langsung vs lewat pooler | `./scripts/pgbench-demo.sh` | `evidence/pgbench-*.log` |
| 5 | PgBouncer PAUSE/RELOAD/RESUME saat restart PostgreSQL | `./scripts/pgbouncer-ops.sh` | `evidence/pgbouncer-ops-*.log` |
| 6 | Replikasi sync vs async, stale read | `./scripts/demo-sync-async.sh` | `evidence/replication-sync-async-*.log` |

Matikan: `./scripts/lab-down.sh` (tambah `--volumes` untuk menghapus data).

## Kriteria keberhasilan

- [x] Restore dapat diverifikasi — `evidence/restore-verification-*.log` (PASS: 9 akun, 501 jurnal, 1.002 baris ledger, debit = kredit, md5 identik)
- [x] Trade-off sync/async dipaparkan — `docs/replication-sync-vs-async.md`
- [x] Batas read replica untuk laporan dijelaskan — `docs/runbook-database-recovery.md` §6
- [x] Deliverable: backup-restore verification log + pooling demo config + database recovery runbook

## Referensi

- [PostgreSQL Documentation](https://www.postgresql.org/docs/current/)
- [psql Reference](https://www.postgresql.org/docs/current/app-psql.html)
- [PgBouncer Configuration](https://www.pgbouncer.org/config.html)
- [PgBouncer Admin Console](https://www.pgbouncer.org/usage.html)
- [HikariCP: About Pool Sizing](https://github.com/brettwooldridge/HikariCP/wiki/About-Pool-Sizing)
- [pg_stat_statements](https://www.postgresql.org/docs/current/pgstatstatements.html)

Sesi berikutnya (12): Docker, CI/CD & Production Observability.
