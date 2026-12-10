package id.my.hendisantika.journal.journal;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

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
class JournalValidatorTest {

    private static JournalLineRequest debit(String code, String amount) {
        return new JournalLineRequest(code, new BigDecimal(amount), null);
    }

    private static JournalLineRequest credit(String code, String amount) {
        return new JournalLineRequest(code, null, new BigDecimal(amount));
    }

    @Test
    void balancedJournalIsValid() {
        assertThatCode(() -> JournalValidator.validate(List.of(
                debit("1101", "1500000.00"),
                credit("4101", "1000000"),
                credit("2101", "500000"))))
                .doesNotThrowAnyException();
    }

    @Test
    void unbalancedJournalIsRejected() {
        assertThatThrownBy(() -> JournalValidator.validate(List.of(
                debit("1101", "1000"),
                credit("4101", "900"))))
                .isInstanceOf(InvalidJournalException.class)
                .hasMessageContaining("tidak seimbang");
    }

    @Test
    void lineWithBothSidesIsRejected() {
        assertThatThrownBy(() -> JournalValidator.validate(List.of(
                new JournalLineRequest("1101", new BigDecimal("10"), new BigDecimal("10")),
                credit("4101", "0"))))
                .isInstanceOf(InvalidJournalException.class)
                .hasMessageContaining("Baris 1");
    }

    @Test
    void lineWithoutAmountIsRejected() {
        assertThatThrownBy(() -> JournalValidator.validate(List.of(
                debit("1101", "100"),
                new JournalLineRequest("4101", null, null))))
                .isInstanceOf(InvalidJournalException.class)
                .hasMessageContaining("Baris 2");
    }

    @Test
    void singleLineIsRejected() {
        assertThatThrownBy(() -> JournalValidator.validate(List.of(debit("1101", "100"))))
                .isInstanceOf(InvalidJournalException.class);
    }
}
