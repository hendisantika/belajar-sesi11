package id.my.hendisantika.journal.journal;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

/**
 * Created by IntelliJ IDEA.
 * Project : journal-service
 * User: hendisantika
 * Email: hendisantika@gmail.com
 * Telegram : @hendisantika34
 * Link : s.id/hendisantika
 * Date: 11/12/26
 * Time: 05.27
 */
@Repository
public class JournalRepository {

    private final JdbcClient jdbc;

    public JournalRepository(JdbcClient jdbc) {
        this.jdbc = jdbc;
    }

    /**
     * RETURNING mengambil ID tanpa query kedua.
     */
    public long insertEntry(String number, LocalDate entryDate, String description, String status) {
        return jdbc.sql("""
                        INSERT INTO journal_entry (number, entry_date, description, status)
                        VALUES (:number, :entryDate, :description, :status)
                        RETURNING id
                        """)
                .param("number", number)
                .param("entryDate", entryDate)
                .param("description", description)
                .param("status", status)
                .query(Long.class)
                .single();
    }

    /**
     * Ledger append-only: hanya INSERT (role app_journal tidak punya UPDATE/DELETE di tabel ini).
     */
    public void insertLedger(long journalId, long accountId, LocalDate postingDate, BigDecimal debit, BigDecimal credit) {
        jdbc.sql("""
                        INSERT INTO ledger_entry (journal_entry_id, account_id, posting_date, debit, credit)
                        VALUES (:journalId, :accountId, :postingDate, :debit, :credit)
                        """)
                .param("journalId", journalId)
                .param("accountId", accountId)
                .param("postingDate", postingDate)
                .param("debit", debit)
                .param("credit", credit)
                .update();
    }

    public Optional<JournalView> findById(long id) {
        Optional<JournalSummary> header = jdbc.sql("""
                        SELECT id, number, entry_date, description, status FROM journal_entry WHERE id = :id
                        """)
                .param("id", id)
                .query(JournalSummary.class)
                .optional();
        return header.map(h -> new JournalView(h.id(), h.number(), h.entryDate(), h.description(), h.status(),
                jdbc.sql("""
                                SELECT l.id, a.code AS account_code, a.name AS account_name, l.debit, l.credit
                                  FROM ledger_entry l JOIN account a ON a.id = l.account_id
                                 WHERE l.journal_entry_id = :id
                                 ORDER BY l.id
                                """)
                        .param("id", id)
                        .query(JournalView.Line.class)
                        .list()));
    }

    /**
     * Keyset pagination (cepat untuk data besar), bukan OFFSET.
     */
    public List<JournalSummary> findPage(long afterId, int limit) {
        return jdbc.sql("""
                        SELECT id, number, entry_date, description, status
                          FROM journal_entry
                         WHERE id > :afterId
                         ORDER BY id
                         LIMIT :limit
                        """)
                .param("afterId", afterId)
                .param("limit", limit)
                .query(JournalSummary.class)
                .list();
    }
}
