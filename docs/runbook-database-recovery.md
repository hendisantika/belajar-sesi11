# Runbook: Backup & Recovery Database (journal_db)

| | |
|---|---|
| Sistem | Sistem akuntansi: `journal-service`, `auth-service` → PgBouncer → PostgreSQL 16 |
| Database | `journal_db` (ledger), `auth_db` |
| Pemilik | Tim Platform / DBA on-call |
| Terakhir diuji | lihat `evidence/restore-verification-*.log` terbaru |

## 1. Target

| Target | Nilai | Dasar |
|---|---|---|
| **RPO** (data yang boleh hilang) | **15 menit** | `pg_dump` harian + WAL archiving tiap ≤ 15 menit (pgBackRest/`archive_command`) untuk PITR. Dengan replica **sync** RPO ≈ 0 untuk kegagalan server. |
| **RTO** (lama layanan boleh mati) | **2 jam** sampai restore **terverifikasi** | Restore lab (`journal_db`, ±1.000 baris ledger) 3 detik; ukur ulang dengan ukuran data produksi tiap kuartal. |
| **Replica lag** | alert bila **> 30 detik** | Laporan dari replica wajib menampilkan waktu data (`dataAsOf`). |

> Replica **bukan** pengganti backup: `DELETE` tanpa `WHERE` juga tereplikasi dalam milidetik.
> Backup yang tidak pernah diuji restore = belum tentu backup.

## 2. Jadwal backup

| Apa | Kapan | Perintah | Disimpan di |
|---|---|---|---|
| Backup logis `journal_db` (custom format) | harian 01:00 | `./scripts/backup.sh` | `backups/` lalu `s3://acme-accounting-backup/pg/` |
| Globals (role, tanpa password) | bersamaan | (di dalam `backup.sh`) `pg_dumpall --globals-only --no-role-passwords` | idem |
| WAL archive (PITR) | kontinu | pgBackRest / `archive_command` | object storage terpisah |
| **Uji restore + verifikasi** | mingguan & setelah perubahan skema | `./scripts/restore-verify.sh` | `evidence/restore-verification-*.log` |

Kredensial upload memakai IAM policy least privilege `iam/backup-writer-policy.json`
(hanya `s3:PutObject` ke prefix `pg/`; tidak bisa baca/hapus backup → backup aman dari kredensial bocor).

## 3. Verifikasi restore (wajib sebelum restore dianggap selesai)

`sql/verify-restore.sql` dijalankan di sumber (disimpan sebagai `*.manifest` saat backup) dan di hasil restore:

| Item | Syarat |
|---|---|
| `accounts`, `journals`, `ledger_lines` | jumlah baris identik |
| `total_debit`, `total_credit` | identik **dan** `total_debit = total_credit` |
| `ledger_md5` | checksum isi ledger (id:debit:credit berurutan) identik |
| file dump | SHA-256 cocok dengan `*.sha256` |

Restore selalu ke **instance uji terisolasi** (`postgres-restore`, port 5434), bukan production.

## 4. Langkah recovery (primary rusak / data korup)

| # | Langkah | Perintah / catatan | Catat waktu |
|---|---|---|---|
| 1 | **Hentikan penulisan** (maintenance mode) | Console PgBouncer: `PAUSE journal_db;` (request ditahan, bukan error). Bila lama: aktifkan maintenance page di gateway. | T0 |
| 2 | **Restore backup terakhir ke instance baru** | Ambil dump + `.manifest` + `.sha256` dari S3 → `createdb journal_db` → `pg_restore -j 4 -d journal_db <dump>`. Untuk PITR: pgBackRest `--type=time --target="<sebelum insiden>"`. | T1 |
| 3 | **Verifikasi** (jumlah, total, checksum) | `sql/verify-restore.sql` vs manifest. **Jangan lanjut bila ada BEDA.** | T2 |
| 4 | **Arahkan PgBouncer ke instance baru** | Ubah `[databases] journal_db = host=<instance-baru> ...` di `pgbouncer.ini` → `RELOAD;` → `RESUME journal_db;`. Aplikasi tidak perlu deploy ulang. | T3 |
| 5 | **Catat insiden & waktu pemulihan** | RTO aktual = T3 − T0; RPO aktual = waktu insiden − waktu data terakhir yang ter-restore. Tulis post-mortem. | |

### 4a. Failover ke replica (primary mati, data replica sehat)

1. `PAUSE journal_db;` di PgBouncer.
2. Pastikan primary lama benar-benar mati (hindari *split brain*).
3. Promote replica: `SELECT pg_promote();` (atau `pg_ctl promote`).
4. Ubah host di `pgbouncer.ini` → `RELOAD;` → `RESUME journal_db;`.
5. Bangun replica baru dari primary baru (`pg_basebackup -R`), kembalikan mode sync bila dipakai.
6. Mode **async**: transaksi terakhir yang belum terkirim ke replica **hilang** → cocokkan dengan log aplikasi / outbox.

## 5. Replica lag

| Pantau | Perintah |
|---|---|
| Di primary | `SELECT application_name, state, sync_state, replay_lag, pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn) FROM pg_stat_replication;` |
| Di replica | `SELECT pg_last_xact_replay_timestamp(), pg_last_wal_receive_lsn() = pg_last_wal_replay_lsn();` |
| Skrip | `./scripts/replication-status.sh` |
| Aplikasi | `GET /api/reports/trial-balance` → `replicaLagSeconds`, `stale`, `dataAsOf` |

**Alert bila lag > 30 detik.** Penyebab umum: query panjang di replica (konflik replay), jaringan, disk replica lambat, beban tulis tinggi.

## 6. Batas read replica untuk laporan

- **Boleh** dari replica: neraca saldo, laporan periodik, dashboard, query auditor (`auditor_ro`). Laporan **wajib** menampilkan waktu data.
- **Tidak boleh** dari replica: validasi posting, cek saldo sebelum transaksi, cek duplikasi nomor jurnal, apa pun yang hasilnya dipakai untuk menulis. Itu selalu ke primary (lewat PgBouncer).
- Laporan tutup buku (closing) dijalankan setelah memastikan lag = 0, atau langsung ke primary di luar jam sibuk.

## 7. Operasi PgBouncer saat maintenance

```sql
-- psql -h <pgbouncer> -p 6432 -U pgbouncer_admin pgbouncer
PAUSE journal_db;     -- tunggu transaksi selesai, tahan request baru
-- ... restart / failover PostgreSQL, atau ubah host di [databases] ...
RELOAD;               -- baca ulang pgbouncer.ini
RESUME journal_db;    -- lanjutkan, client yang tertahan diproses
KILL journal_db;      -- (darurat) putus semua koneksi database
```

Bukti lab: `evidence/pgbouncer-ops-*.log` — restart PostgreSQL di tengah beban, **0 transaksi gagal**.

## 8. Kontak & eskalasi

| Peran | Siapa | Kapan |
|---|---|---|
| DBA on-call | (isi) | lag > 30 s, backup gagal, restore gagal verifikasi |
| Lead backend | (isi) | keputusan maintenance mode / failover |
| Finance owner | (isi) | data hilang (RPO terlampaui) |
