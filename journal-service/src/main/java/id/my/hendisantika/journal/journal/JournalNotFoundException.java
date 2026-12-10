package id.my.hendisantika.journal.journal;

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
public class JournalNotFoundException extends RuntimeException {

    public JournalNotFoundException(long id) {
        super("Jurnal id " + id + " tidak ditemukan");
    }
}
