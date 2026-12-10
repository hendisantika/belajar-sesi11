package id.my.hendisantika.journal.journal;

import java.math.BigDecimal;
import java.util.List;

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
public final class JournalValidator {

    private JournalValidator() {
    }

    /**
     * Aturan double-entry: setiap baris hanya debit ATAU kredit (> 0), dan total debit = total kredit.
     */
    public static void validate(List<JournalLineRequest> lines) {
        if (lines == null || lines.size() < 2) {
            throw new InvalidJournalException("Jurnal minimal terdiri dari 2 baris");
        }
        BigDecimal totalDebit = BigDecimal.ZERO;
        BigDecimal totalCredit = BigDecimal.ZERO;
        for (int i = 0; i < lines.size(); i++) {
            JournalLineRequest line = lines.get(i);
            boolean hasDebit = line.debitOrZero().signum() > 0;
            boolean hasCredit = line.creditOrZero().signum() > 0;
            if (hasDebit == hasCredit) {
                throw new InvalidJournalException("Baris %d harus berisi debit ATAU kredit (> 0)".formatted(i + 1));
            }
            if (line.debitOrZero().signum() < 0 || line.creditOrZero().signum() < 0) {
                throw new InvalidJournalException("Baris %d bernilai negatif".formatted(i + 1));
            }
            totalDebit = totalDebit.add(line.debitOrZero());
            totalCredit = totalCredit.add(line.creditOrZero());
        }
        if (totalDebit.compareTo(totalCredit) != 0) {
            throw new InvalidJournalException(
                    "Jurnal tidak seimbang: total debit %s != total kredit %s".formatted(totalDebit, totalCredit));
        }
    }
}
