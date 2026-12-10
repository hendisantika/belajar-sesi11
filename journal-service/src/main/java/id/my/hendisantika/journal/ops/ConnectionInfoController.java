package id.my.hendisantika.journal.ops;

import com.zaxxer.hikari.HikariDataSource;
import com.zaxxer.hikari.HikariPoolMXBean;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.Map;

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
 * Demo pooling: saat beban tinggi server_pid bisa berganti-ganti walaupun
 * HikariCP memakai koneksi client yang sama -> PgBouncer (transaction mode) meminjamkan
 * koneksi server yang berbeda per transaksi.
 */
@RestController
@RequestMapping("/api/ops")
public class ConnectionInfoController {

    private final JdbcClient jdbc;
    private final HikariDataSource dataSource;

    public ConnectionInfoController(JdbcClient jdbc, HikariDataSource dataSource) {
        this.jdbc = jdbc;
        this.dataSource = dataSource;
    }

    @GetMapping("/connection")
    public Map<String, Object> connection() {
        Map<String, Object> result = new LinkedHashMap<>(jdbc.sql("""
                        SELECT current_user                    AS db_user,
                               current_database()              AS database,
                               current_setting('search_path')  AS search_path,
                               inet_server_port()              AS server_port,
                               pg_backend_pid()                AS server_pid
                        """)
                .query()
                .singleRow());
        result.put("jdbcUrl", dataSource.getJdbcUrl());
        HikariPoolMXBean pool = dataSource.getHikariPoolMXBean();
        if (pool != null) {
            result.put("hikari", Map.of(
                    "pool", dataSource.getPoolName(),
                    "active", pool.getActiveConnections(),
                    "idle", pool.getIdleConnections(),
                    "total", pool.getTotalConnections(),
                    "waiting", pool.getThreadsAwaitingConnection(),
                    "max", dataSource.getMaximumPoolSize()));
        }
        return result;
    }
}
