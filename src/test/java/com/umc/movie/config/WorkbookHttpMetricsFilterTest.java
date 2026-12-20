package com.umc.movie.config;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class WorkbookHttpMetricsFilterTest {

    @Autowired
    private MockMvc mockMvc;

    @Test
    void prometheusExposesWorkbookMetricNames() throws Exception {
        mockMvc.perform(get("/health")).andExpect(status().isOk());

        mockMvc.perform(get("/actuator/prometheus"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("http_requests_total")))
                .andExpect(content().string(containsString("http_request_duration_seconds_bucket")))
                .andExpect(content().string(containsString("route=\"/health\"")))
                .andExpect(content().string(containsString("status=\"200\"")));
    }
}
