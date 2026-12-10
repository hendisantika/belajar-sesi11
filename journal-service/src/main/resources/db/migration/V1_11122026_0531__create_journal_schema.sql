-- Skema journal dimiliki flyway_owner (role migrasi), bukan role aplikasi.
CREATE TABLE account (
    id         BIGSERIAL PRIMARY KEY,
    code       VARCHAR(20)  NOT NULL UNIQUE,
    name       VARCHAR(200) NOT NULL,
    type       VARCHAR(20)  NOT NULL CHECK (type IN ('ASSET', 'LIABILITY', 'EQUITY', 'REVENUE', 'EXPENSE')),
    active     BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE journal_entry (
    id          BIGSERIAL PRIMARY KEY,
    number      VARCHAR(30) NOT NULL UNIQUE,
    entry_date  DATE        NOT NULL,
    description VARCHAR(500),
    status      VARCHAR(10) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'POSTED')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Ledger append-only: role aplikasi tidak punya UPDATE/DELETE (lihat V20_11122026_0531__db_roles.sql).
-- Koreksi dilakukan dengan jurnal balik, bukan mengubah baris lama.
CREATE TABLE ledger_entry (
    id               BIGSERIAL PRIMARY KEY,
    journal_entry_id BIGINT        NOT NULL REFERENCES journal_entry (id),
    account_id       BIGINT        NOT NULL REFERENCES account (id),
    posting_date     DATE          NOT NULL,
    debit            NUMERIC(19, 2) NOT NULL DEFAULT 0 CHECK (debit >= 0),
    credit           NUMERIC(19, 2) NOT NULL DEFAULT 0 CHECK (credit >= 0),
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT ledger_one_side CHECK ((debit = 0) <> (credit = 0))
);

CREATE INDEX idx_ledger_account_date ON ledger_entry (account_id, posting_date);
CREATE INDEX idx_ledger_journal ON ledger_entry (journal_entry_id);
CREATE INDEX idx_journal_draft ON journal_entry (created_at) WHERE status = 'DRAFT';
