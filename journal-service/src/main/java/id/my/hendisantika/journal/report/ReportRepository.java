package id.my.hendisantika.journal.report;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import javax.sql.DataSource;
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
 * Membaca dari READ REPLICA (role auditor_ro). Tidak ada tulis di sini.
 */
@Repository
public class ReportRepository {

    private final JdbcClient replica;

    public ReportRepository(@Qualifier("reportDataSource") DataSource reportDataSource) {
        this.replica = JdbcClient.create(reportDataSource);
    }

    public ReplicaStatus replicaStatus() {
        return replica.sql("""
                        SELECT pg_is_in_recovery()             AS in_recovery,
                               pg_last_xact_replay_timestamp() AS last_replay_at,
                               CASE WHEN NOT pg_is_in_recovery() THEN 0
                                    -- semua WAL yang diterima sudah di-replay -> sinkron (primary mungkin idle)
                                    WHEN pg_last_wal_receive_lsn() = pg_last_wal_replay_lsn() THEN 0
                                    ELSE round(extract(epoch FROM now() - pg_last_xact_replay_timestamp())::numeric, 1)
                               END                             AS lag_seconds
                        """)
                .query(ReplicaStatus.class)
                .single();
    }

    public List<TrialBalanceReport.Row> trialBalance() {
        return replica.sql("""
                        SELECT a.code, a.name, a.type,
                               coalesce(sum(l.debit), 0)              AS debit,
                               coalesce(sum(l.credit), 0)             AS credit,
                               coalesce(sum(l.debit - l.credit), 0)   AS balance
                          FROM account a
                          LEFT JOIN ledger_entry l ON l.account_id = a.id
                         GROUP BY a.code, a.name, a.type
                         ORDER BY a.code
                        """)
                .query(TrialBalanceReport.Row.class)
                .list();
    }
}
