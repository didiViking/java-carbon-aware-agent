
package org.greenjava;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;

class ReportServiceTest {

    private final ReportService service =
        new ReportService(new ObjectMapper());

    @Test
    void implementationsProduceIdenticalResults()
            throws Exception {

        String json = """
            [
              {"category":"electronics","amountCents":12000},
              {"category":"books","amountCents":2500},
              {"category":"electronics","amountCents":8000},
              {"category":"clothing","amountCents":4500},
              {"category":"books","amountCents":1500}
            ]
            """;

        Report expected = new Report(
            5,
            28500,
            Map.of(
                "books", 4000L,
                "clothing", 4500L,
                "electronics", 20000L
            )
        );

        assertEquals(expected, service.baseline(json));
        assertEquals(expected, service.optimized(json));
    }

    @Test
    void handlesEmptyDataset() throws Exception {

        Report expected = new Report(0, 0, Map.of());

        assertEquals(expected, service.baseline("[]"));
        assertEquals(expected, service.optimized("[]"));
    }

    @Test
    void handlesRepeatedCategories() throws Exception {

        String json = """
            [
              {"category":"books","amountCents":100},
              {"category":"books","amountCents":200},
              {"category":"books","amountCents":300}
            ]
            """;

        Report expected = new Report(
            3,
            600,
            Map.of("books", 600L)
        );

        assertEquals(expected, service.baseline(json));
        assertEquals(expected, service.optimized(json));
    }
}

