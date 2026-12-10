# Streaming Replication: Synchronous vs Asynchronous

Lab: `postgres` (primary, :5432) → `postgres-replica` (hot standby, :5433), dibuat dengan
`pg_basebackup -R -X stream -S replica1` (lihat `db/replica/entrypoint-replica.sh`).

| Aspek | Synchronous | Asynchronous (default) |
|---|---|---|
| Commit di primary | Menunggu replica mengonfirmasi | Tidak menunggu replica |
| Latency tulis | Lebih tinggi | Rendah |
| RPO saat primary gagal | ≈ 0 (tidak ada data hilang) | Bisa kehilangan transaksi terakhir |
| Risiko | Tulis tertahan bila replica bermasalah | Stale read di replica (replica lag) |
| Cocok untuk | Data kritis, jaringan dekat | Read replica laporan, DR jarak jauh |

## Mengganti mode

```bash
./scripts/replication-mode.sh sync    # synchronous_standby_names = 'FIRST 1 (replica1)'
./scripts/replication-mode.sh async   # synchronous_standby_names = ''
./scripts/replication-status.sh
```

`replica1` adalah `cluster_name` replica, yang dipakai walreceiver sebagai `application_name`.

## Hasil demo (`./scripts/demo-sync-async.sh`, lihat `evidence/replication-sync-async-*.log`)

| Skenario | Hasil di lab (Docker, satu mesin) |
|---|---|
| Async, pgbench tulis 4 client | latency ≈ 0,48–0,52 ms |
| Sync, pgbench tulis 4 client | latency ≈ 0,59–0,61 ms (± 15–25 % lebih lambat; di jaringan antar-AZ selisihnya jauh lebih besar) |
| Sync + replica mati | `COMMIT` **menggantung** (`wait_event = SyncRep`); `statement_timeout` tidak membatalkannya. Setelah `pg_cancel_backend`: *"The transaction has already committed locally, but might not have been replicated"* |
| Async + replay replica dijeda | primary punya 1 baris lebih banyak dari replica → **stale read**; setelah resume, sama |

## Trade-off & rekomendasi

- **Ledger (journal_db)**: jika ada ≥ 2 replica dekat, pakai `ANY 1 (replica1, replica2)` agar satu replica mati tidak menahan tulis. Dengan satu replica, sync = ketersediaan tulis bergantung pada replica.
- **DR jarak jauh**: async + WAL archiving (RPO beberapa detik–menit).
- Pasang `synchronous_commit = local` per transaksi untuk data yang tidak kritis (mis. log audit non-finansial) bila primary memakai sync.

## Batas read replica untuk laporan

Laporan dari replica bisa tertinggal; **jangan** pakai replica untuk validasi posting atau cek saldo sebelum transaksi.

Di `journal-service`:

| Endpoint | Sumber | Alasan |
|---|---|---|
| `POST /api/journals` | primary via PgBouncer | menulis + validasi akun aktif |
| `GET /api/accounts/{code}/balance` | primary via PgBouncer | cek saldo dipakai untuk keputusan |
| `GET /api/reports/trial-balance` | **replica** (`auditor_ro`) | laporan; response membawa `dataAsOf`, `replicaLagSeconds`, `stale` (> 30 s) |
