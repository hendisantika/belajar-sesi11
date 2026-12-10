package id.my.hendisantika.journal.journal;

import java.time.LocalDate;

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
public record JournalSummary(Long id, String number, LocalDate entryDate, String description, String status) {
}
