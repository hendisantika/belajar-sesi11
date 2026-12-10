-- Jalankan di DB asal dan DB hasil restore, lalu bandingkan.
-- Semua nilai harus identik; total_debit = total_credit.
SET search_path = journal;

SELECT 'accounts'      AS item, count(*)::text AS value FROM account
UNION ALL
SELECT 'journals',      count(*)::text FROM journal_entry
UNION ALL
SELECT 'ledger_lines',  count(*)::text FROM ledger_entry
UNION ALL
SELECT 'total_debit',   coalesce(sum(debit), 0)::text  FROM ledger_entry
UNION ALL
SELECT 'total_credit',  coalesce(sum(credit), 0)::text FROM ledger_entry
UNION ALL
SELECT 'ledger_md5',    md5(coalesce(string_agg(id || ':' || debit || ':' || credit,
                                     ',' ORDER BY id), '')) FROM ledger_entry;
