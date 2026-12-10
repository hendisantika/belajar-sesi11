package id.my.hendisantika.journal.journal;

import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.net.URI;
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
@RestController
@RequestMapping("/api/journals")
public class JournalController {

    private final JournalService journalService;

    public JournalController(JournalService journalService) {
        this.journalService = journalService;
    }

    @PostMapping
    public ResponseEntity<JournalView> post(@Valid @RequestBody CreateJournalRequest request) {
        JournalView created = journalService.post(request);
        return ResponseEntity.created(URI.create("/api/journals/" + created.id())).body(created);
    }

    @GetMapping("/{id}")
    public JournalView get(@PathVariable long id) {
        return journalService.get(id);
    }

    @GetMapping
    public List<JournalSummary> page(@RequestParam(defaultValue = "0") long afterId,
                                     @RequestParam(defaultValue = "50") int limit) {
        return journalService.page(afterId, limit);
    }
}
