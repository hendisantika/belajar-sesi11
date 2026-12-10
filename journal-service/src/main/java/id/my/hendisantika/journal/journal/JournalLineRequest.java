package id.my.hendisantika.journal.journal;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;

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
public record JournalLineRequest(
        @NotBlank String accountCode,
        @PositiveOrZero BigDecimal debit,
        @PositiveOrZero BigDecimal credit) {

    public BigDecimal debitOrZero() {
        return debit == null ? BigDecimal.ZERO : debit;
    }

    public BigDecimal creditOrZero() {
        return credit == null ? BigDecimal.ZERO : credit;
    }
}
