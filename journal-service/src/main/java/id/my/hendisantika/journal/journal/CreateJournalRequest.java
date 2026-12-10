package id.my.hendisantika.journal.journal;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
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
public record CreateJournalRequest(
        @NotBlank @Size(max = 30) String number,
        @NotNull LocalDate entryDate,
        @Size(max = 500) String description,
        @NotNull @Size(min = 2) List<@Valid JournalLineRequest> lines) {
}
