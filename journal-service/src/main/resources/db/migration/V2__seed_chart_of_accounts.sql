INSERT INTO account (code, name, type) VALUES
    ('1101', 'Kas Besar',            'ASSET'),
    ('1102', 'Bank BCA',             'ASSET'),
    ('1201', 'Piutang Usaha',        'ASSET'),
    ('1301', 'Persediaan',           'ASSET'),
    ('2101', 'Utang Usaha',          'LIABILITY'),
    ('3101', 'Modal Disetor',        'EQUITY'),
    ('4101', 'Pendapatan Penjualan', 'REVENUE'),
    ('5101', 'Beban Gaji',           'EXPENSE'),
    ('5102', 'Beban Sewa',           'EXPENSE');

-- Data contoh deterministik (500 jurnal penjualan tunai) agar backup/restore punya isi
-- dan checksum bisa dibandingkan.
INSERT INTO journal_entry (number, entry_date, description, status)
SELECT 'JV-' || lpad(g::text, 6, '0'), DATE '2026-01-01' + (g % 330), 'Penjualan tunai #' || g, 'POSTED'
FROM generate_series(1, 500) AS g;

INSERT INTO ledger_entry (journal_entry_id, account_id, posting_date, debit, credit)
SELECT j.id, (SELECT id FROM account WHERE code = '1101'), j.entry_date, ((j.id * 37) % 1000 + 1) * 1000, 0
FROM journal_entry j
UNION ALL
SELECT j.id, (SELECT id FROM account WHERE code = '4101'), j.entry_date, 0, ((j.id * 37) % 1000 + 1) * 1000
FROM journal_entry j
ORDER BY 1, 4 DESC;
