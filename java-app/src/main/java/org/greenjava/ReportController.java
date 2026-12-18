package org.greenjava;

import com.fasterxml.jackson.core.JsonProcessingException;

import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/report")
public class ReportController {

    private final ReportService service;

    public ReportController(ReportService service) {
        this.service = service;
    }

    @PostMapping("/baseline")
    public Report baseline(@RequestBody String json)
            throws JsonProcessingException {

        return service.baseline(json);
    }

    @PostMapping("/optimized")
    public Report optimized(@RequestBody String json)
            throws JsonProcessingException {

        return service.optimized(json);
    }
}
