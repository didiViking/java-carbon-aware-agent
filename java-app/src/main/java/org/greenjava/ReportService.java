
package org.greenjava;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.core.JsonProcessingException;

import io.opentelemetry.api.GlobalOpenTelemetry;
import io.opentelemetry.api.trace.Span;
import io.opentelemetry.api.trace.Tracer;
import io.opentelemetry.api.trace.StatusCode;
import io.opentelemetry.context.Scope;

import org.springframework.stereotype.Service;

import java.util.Map;
import java.util.TreeMap;

@Service
public class ReportService {

    private final ObjectMapper mapper;

    private final Tracer tracer =
        GlobalOpenTelemetry.getTracer("green-java.report");

    public ReportService(ObjectMapper mapper) {
        this.mapper = mapper;
    }

    private JsonNode parse(String json, String purpose)
            throws JsonProcessingException {

        Span span = tracer.spanBuilder("report.parse")
            .setAttribute("report.parse.purpose", purpose)
            .startSpan();

        try (Scope scope = span.makeCurrent()) {
            return mapper.readTree(json);
        } catch (JsonProcessingException e) {
            span.recordException(e);
            span.setStatus(StatusCode.ERROR);
            throw e;
        } finally {
            span.end();
        }
    }

    public Report baseline(String json)
            throws JsonProcessingException {

        Span span = tracer.spanBuilder("report.process")
            .setAttribute("report.mode", "baseline")
            .startSpan();

        try (Scope scope = span.makeCurrent()) {

            JsonNode countData = parse(json, "count");
            long count = countData.size();

            JsonNode revenueData = parse(json, "revenue");
            JsonNode categoryData = parse(json, "category");

            Span aggregation =
                tracer.spanBuilder("report.aggregate")
                    .startSpan();

            long total = 0;
            Map<String, Long> categories = new TreeMap<>();

            try (Scope aggregationScope =
                     aggregation.makeCurrent()) {

                for (JsonNode transaction : revenueData) {
                    total += transaction
                        .get("amountCents").asLong();
                }

                for (JsonNode transaction : categoryData) {
                    String category =
                        transaction.get("category").asText();

                    long amount =
                        transaction.get("amountCents").asLong();

                    categories.merge(category, amount, Long::sum);
                }

            } finally {
                aggregation.end();
            }

            span.setAttribute("report.transaction.count", count);

            return new Report(count, total, categories);

        } catch (JsonProcessingException | RuntimeException e) {
            span.recordException(e);
            span.setStatus(StatusCode.ERROR);
            throw e;
        } finally {
            span.end();
        }
    }

    public Report optimized(String json)
            throws JsonProcessingException {

        Span span = tracer.spanBuilder("report.process")
            .setAttribute("report.mode", "optimized")
            .startSpan();

        try (Scope scope = span.makeCurrent()) {

            JsonNode transactions = parse(json, "all");

            Span aggregation =
                tracer.spanBuilder("report.aggregate")
                    .startSpan();

            long count = 0;
            long total = 0;
            Map<String, Long> categories = new TreeMap<>();

            try (Scope aggregationScope =
                     aggregation.makeCurrent()) {

                for (JsonNode transaction : transactions) {

                    String category =
                        transaction.get("category").asText();

                    long amount =
                        transaction.get("amountCents").asLong();

                    count++;
                    total += amount;

                    categories.merge(category, amount, Long::sum);
                }

            } finally {
                aggregation.end();
            }

            span.setAttribute("report.transaction.count", count);

            return new Report(count, total, categories);

        } catch (JsonProcessingException | RuntimeException e) {
            span.recordException(e);
            span.setStatus(StatusCode.ERROR);
            throw e;
        } finally {
            span.end();
        }
    }
}

