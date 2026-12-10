-- Cheat Sheet 5: Transaksi & Locking
-- SKIP LOCKED untuk worker paralel (outbox); pg_blocking_pids untuk mencari pemblokir.
SET search_path = journal;

BEGIN;
  INSERT INTO journal_entry (number, entry_date, status) VALUES ('JV-100', now(), 'DRAFT');
  SAVEPOINT sebelum_baris;
  INSERT INTO ledger_entry (journal_entry_id, account_id, posting_date, debit)
       VALUES (100, 999, now(), 500);                     -- gagal (akun 999 tidak ada)
  ROLLBACK TO SAVEPOINT sebelum_baris;                     -- batalkan sebagian
ROLLBACK;                                                  -- (COMMIT di kasus nyata)

SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;           -- default: READ COMMITTED

-- Kunci baris (pessimistic) & antrean kerja
-- (tabel account_balance / outbox_event milik service lain - contoh pola)
-- SELECT * FROM account_balance WHERE account_id = 7 FOR UPDATE;
-- SELECT * FROM outbox_event WHERE sent = false
--  ORDER BY id LIMIT 100 FOR UPDATE SKIP LOCKED;          -- worker paralel tanpa bentrok
SELECT * FROM account WHERE id = 1 FOR UPDATE;

-- Siapa memblokir siapa?
SELECT pid, pg_blocking_pids(pid) AS diblokir_oleh, state, query
  FROM pg_stat_activity WHERE cardinality(pg_blocking_pids(pid)) > 0;
