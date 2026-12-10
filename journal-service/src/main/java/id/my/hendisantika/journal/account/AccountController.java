package id.my.hendisantika.journal.account;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.math.BigDecimal;
import java.util.List;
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
@RestController
@RequestMapping("/api/accounts")
public class AccountController {

    private final AccountRepository accountRepository;

    public AccountController(AccountRepository accountRepository) {
        this.accountRepository = accountRepository;
    }

    @GetMapping
    public List<Account> findAll() {
        return accountRepository.findAll();
    }

    /**
     * Cek saldo sebelum transaksi: selalu dari primary (data terbaru), bukan replica.
     */
    @GetMapping("/{code}/balance")
    public Map<String, Object> balance(@PathVariable String code) {
        BigDecimal balance = accountRepository.balanceOf(code);
        return Map.of("code", code, "balance", balance, "source", "primary");
    }
}
