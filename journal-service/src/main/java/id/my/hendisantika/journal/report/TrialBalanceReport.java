package id.my.hendisantika.journal.report;

import java.math.BigDecimal;
import java.time.OffsetDateTime;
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
/**
 * Laporan dari read replica selalu membawa "waktu data" (dataAsOf) dan lag, karena replica
 * bisa tertinggal dari primary. Jangan dipakai untuk validasi posting atau cek saldo.
 */
public record TrialBalanceReport(
        String source,
        OffsetDateTime dataAsOf,
        BigDecimal replicaLagSeconds,
        boolean stale,
        String warning,
        BigDecimal totalDebit,
        BigDecimal totalCredit,
        List<Row> rows) {

    public record Row(String code, String name, String type, BigDecimal debit, BigDecimal credit, BigDecimal balance) {
    }
}
