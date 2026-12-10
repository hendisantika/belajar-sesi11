package id.my.hendisantika.journal.journal;

import java.math.BigDecimal;
import java.time.LocalDate;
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
public record JournalView(Long id, String number, LocalDate entryDate, String description, String status,
                          List<Line> lines) {

    public record Line(Long id, String accountCode, String accountName, BigDecimal debit, BigDecimal credit) {
    }
}
