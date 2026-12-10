-- Cheat Sheet 4: Index & EXPLAIN
-- EXPLAIN ANALYZE sebelum menambah index; CONCURRENTLY agar tidak mengunci tabel.
SET search_path = journal;

-- Rencana eksekusi + waktu nyata + buffer
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ledger_entry WHERE account_id = 1 AND posting_date >= '2026-11-01';
--   Seq Scan  -> perlu index?      Index Scan / Index Only Scan -> baik

-- Index komposit (urutan kolom penting) tanpa mengunci tulis
-- (di lab sudah dibuat oleh V1 migration)
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ledger_account_date
    ON ledger_entry (account_id, posting_date);

-- Partial index: hanya baris yang sering dicari
CREATE INDEX IF NOT EXISTS idx_journal_draft ON journal_entry (created_at) WHERE status = 'DRAFT';

-- Index yang tidak pernah dipakai (kandidat dihapus)
SELECT relname, indexrelname, idx_scan
  FROM pg_stat_user_indexes WHERE idx_scan = 0 ORDER BY relname;

-- Query paling berat (extension pg_stat_statements)
SELECT calls, round(mean_exec_time::numeric, 1) AS avg_ms, query
  FROM pg_stat_statements ORDER BY total_exec_time DESC LIMIT 10;
