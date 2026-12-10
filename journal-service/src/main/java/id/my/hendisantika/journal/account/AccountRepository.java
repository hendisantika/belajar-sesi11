package id.my.hendisantika.journal.account;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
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
@Repository
public class AccountRepository {

    private final JdbcClient jdbc;

    public AccountRepository(JdbcClient jdbc) {
        this.jdbc = jdbc;
    }

    public List<Account> findAll() {
        return jdbc.sql("SELECT id, code, name, type, active FROM account ORDER BY code")
                .query(Account.class)
                .list();
    }

    public Map<String, Account> findActiveByCodes(Collection<String> codes) {
        return jdbc.sql("SELECT id, code, name, type, active FROM account WHERE active AND code IN (:codes)")
                .param("codes", codes)
                .query(Account.class)
                .stream()
                .collect(Collectors.toMap(Account::code, Function.identity()));
    }

    /**
     * Saldo dari PRIMARY (lewat PgBouncer) - jangan pernah dari replica untuk keputusan transaksi.
     */
    public BigDecimal balanceOf(String code) {
        return jdbc.sql("""
                        SELECT coalesce(sum(l.debit - l.credit), 0)
                          FROM account a LEFT JOIN ledger_entry l ON l.account_id = a.id
                         WHERE a.code = :code
                        """)
                .param("code", code)
                .query(BigDecimal.class)
                .single();
    }
}
