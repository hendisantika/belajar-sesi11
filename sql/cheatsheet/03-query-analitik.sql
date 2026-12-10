-- Cheat Sheet 3: Query & Analitik
-- Window function untuk saldo berjalan; keyset pagination untuk data besar.
SET search_path = journal;

-- Join + agregasi: saldo per akun
SELECT a.code, a.name, SUM(l.debit - l.credit) AS saldo
  FROM account a JOIN ledger_entry l ON l.account_id = a.id
 GROUP BY a.code, a.name
HAVING SUM(l.debit - l.credit) <> 0
 ORDER BY a.code;

-- CTE + window function: saldo berjalan
WITH mutasi AS (
  SELECT posting_date, debit - credit AS nilai FROM ledger_entry WHERE account_id = 1)
SELECT posting_date, nilai,
       SUM(nilai) OVER (ORDER BY posting_date) AS saldo_berjalan
  FROM mutasi;

-- Pagination: keyset (cepat) vs OFFSET (lambat di halaman jauh)
-- psql: \set last_id 450
SELECT * FROM journal_entry WHERE id > :last_id ORDER BY id LIMIT 50;
SELECT * FROM journal_entry ORDER BY id LIMIT 50 OFFSET 50000;
