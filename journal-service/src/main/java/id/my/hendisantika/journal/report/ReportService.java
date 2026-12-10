package id.my.hendisantika.journal.report;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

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
@Service
public class ReportService {

    private final ReportRepository reportRepository;
    private final BigDecimal maxLagSeconds;

    public ReportService(ReportRepository reportRepository,
                         @Value("${report.max-replica-lag-seconds:30}") long maxLagSeconds) {
        this.reportRepository = reportRepository;
        this.maxLagSeconds = BigDecimal.valueOf(maxLagSeconds);
    }

    public TrialBalanceReport trialBalance() {
        ReplicaStatus status = reportRepository.replicaStatus();
        List<TrialBalanceReport.Row> rows = reportRepository.trialBalance();

        BigDecimal lag = status.lagSeconds() == null ? BigDecimal.ZERO : status.lagSeconds();
        boolean stale = lag.compareTo(maxLagSeconds) > 0;
        String warning = stale
                ? "Replica tertinggal %s detik (> %s). Bila primary idle, angka ini wajar naik; cek replay_gap di pg_stat_replication."
                .formatted(lag, maxLagSeconds)
                : null;

        BigDecimal totalDebit = rows.stream().map(TrialBalanceReport.Row::debit).reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal totalCredit = rows.stream().map(TrialBalanceReport.Row::credit).reduce(BigDecimal.ZERO, BigDecimal::add);

        return new TrialBalanceReport(
                status.inRecovery() ? "replica" : "primary",
                status.lastReplayAt(),
                lag,
                stale,
                warning,
                totalDebit,
                totalCredit,
                rows);
    }
}
