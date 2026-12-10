-- Cheat Sheet 2: DDL & DML
-- RETURNING mengambil ID tanpa query kedua; ON CONFLICT untuk upsert.
SET search_path = journal;

-- Tabel & constraint
CREATE TABLE journal_line (
    id         BIGSERIAL PRIMARY KEY,
    entry_id   BIGINT NOT NULL REFERENCES journal_entry(id) ON DELETE CASCADE,
    account_id BIGINT NOT NULL REFERENCES account(id),
    debit      NUMERIC(19,2) NOT NULL DEFAULT 0 CHECK (debit  >= 0),
    credit     NUMERIC(19,2) NOT NULL DEFAULT 0 CHECK (credit >= 0)
);
ALTER TABLE account ADD COLUMN description TEXT;
ALTER TABLE account ALTER COLUMN name TYPE VARCHAR(200);

-- Insert & ambil ID yang dibuat
INSERT INTO account (code, name, type) VALUES ('1301', 'Persediaan', 'ASSET')
RETURNING id;

-- Upsert: insert atau update bila kode sudah ada
INSERT INTO account (code, name, type) VALUES ('1101', 'Kas Besar', 'ASSET')
ON CONFLICT (code) DO UPDATE SET name = EXCLUDED.name;

UPDATE account SET active = false WHERE code = '5101' RETURNING *;
