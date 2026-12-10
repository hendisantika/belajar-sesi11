package id.my.hendisantika.journal.report;

import java.math.BigDecimal;
import java.time.OffsetDateTime;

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
public record ReplicaStatus(boolean inRecovery, OffsetDateTime lastReplayAt, BigDecimal lagSeconds) {
}
