package com.umc.movie.config;

import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.servlet.HandlerMapping;

import java.io.IOException;
import java.time.Duration;

/**
 * 워크북 대시보드와 알림이 읽는 이름은 Node 관례(http_requests_total,
 * http_request_duration_seconds)다. Spring 기본 이름과 함께 같은 값을 한 번 더 남긴다.
 */
@Component
@Order(Ordered.LOWEST_PRECEDENCE)
public class WorkbookHttpMetricsFilter extends OncePerRequestFilter {

    private static final Duration[] BUCKETS = {
            Duration.ofMillis(50),
            Duration.ofMillis(100),
            Duration.ofMillis(200),
            Duration.ofMillis(300),
            Duration.ofMillis(500),
            Duration.ofMillis(800),
            Duration.ofMillis(1500),
            Duration.ofSeconds(3),
            Duration.ofSeconds(10)
    };

    private final MeterRegistry registry;

    public WorkbookHttpMetricsFilter(MeterRegistry registry) {
        this.registry = registry;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        String uri = request.getRequestURI();
        return uri != null && uri.startsWith("/actuator");
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        long start = System.nanoTime();
        try {
            filterChain.doFilter(request, response);
        } finally {
            String method = request.getMethod();
            String route = route(request);
            String status = Integer.toString(response.getStatus());
            Duration elapsed = Duration.ofNanos(System.nanoTime() - start);

            Counter.builder("http.requests")
                    .description("HTTP requests")
                    .tag("method", method)
                    .tag("route", route)
                    .tag("status", status)
                    .register(registry)
                    .increment();

            Timer.builder("http.request.duration")
                    .description("HTTP request duration")
                    .tag("method", method)
                    .tag("route", route)
                    .tag("status", status)
                    .serviceLevelObjectives(BUCKETS)
                    .register(registry)
                    .record(elapsed);
        }
    }

    private static String route(HttpServletRequest request) {
        Object pattern = request.getAttribute(HandlerMapping.BEST_MATCHING_PATTERN_ATTRIBUTE);
        if (pattern instanceof String value && !value.isBlank()) {
            return value;
        }
        String uri = request.getRequestURI();
        return uri == null || uri.isBlank() ? "unknown" : uri;
    }
}
