package id.my.hendisantika.journal.journal;

import id.my.hendisantika.journal.account.Account;
import id.my.hendisantika.journal.account.AccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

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
@Service
public class JournalService {

    private final JournalRepository journalRepository;
    private final AccountRepository accountRepository;

    public JournalService(JournalRepository journalRepository, AccountRepository accountRepository) {
        this.journalRepository = journalRepository;
        this.accountRepository = accountRepository;
    }

    /**
     * Posting jurnal dalam SATU transaksi. Cocok untuk PgBouncer transaction mode: koneksi server
     * dipinjam dari BEGIN sampai COMMIT, tanpa state sesi (SET, temp table, advisory lock sesi).
     * Validasi akun dibaca dari primary, bukan replica (replica bisa stale).
     */
    @Transactional
    public JournalView post(CreateJournalRequest request) {
        JournalValidator.validate(request.lines());

        Set<String> codes = request.lines().stream().map(JournalLineRequest::accountCode).collect(Collectors.toSet());
        Map<String, Account> accounts = accountRepository.findActiveByCodes(codes);
        List<String> unknown = codes.stream().filter(c -> !accounts.containsKey(c)).sorted().toList();
        if (!unknown.isEmpty()) {
            throw new InvalidJournalException("Akun tidak ditemukan / tidak aktif: " + unknown);
        }

        long journalId = journalRepository.insertEntry(request.number(), request.entryDate(), request.description(), "POSTED");
        for (JournalLineRequest line : request.lines()) {
            journalRepository.insertLedger(journalId, accounts.get(line.accountCode()).id(), request.entryDate(),
                    line.debitOrZero(), line.creditOrZero());
        }
        return journalRepository.findById(journalId).orElseThrow();
    }

    @Transactional(readOnly = true)
    public JournalView get(long id) {
        return journalRepository.findById(id)
                .orElseThrow(() -> new JournalNotFoundException(id));
    }

    @Transactional(readOnly = true)
    public List<JournalSummary> page(long afterId, int limit) {
        return journalRepository.findPage(afterId, Math.clamp(limit, 1, 200));
    }
}
