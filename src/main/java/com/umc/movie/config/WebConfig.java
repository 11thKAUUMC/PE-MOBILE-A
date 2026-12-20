package com.umc.movie.config;

import com.umc.movie.interceptor.AuthInterceptor;
import com.umc.movie.resolver.LoginMemberArgumentResolver;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.util.ArrayList;
import java.util.List;

@Configuration
@RequiredArgsConstructor
public class WebConfig implements WebMvcConfigurer {

    private static final String LOCAL_FRONTEND_ORIGIN = "http://localhost:5173";

    private final AuthInterceptor authInterceptor;
    private final LoginMemberArgumentResolver loginMemberArgumentResolver;

    // 배포된 프론트 주소. 없으면 로컬 개발 주소만 허용합니다.
    @Value("${FRONTEND_ORIGIN:}")
    private String frontendOrigin;

    // 5주차에서 작성한 CORS 설정입니다. 로컬 Origin은 유지하고, 운영 Origin만 환경변수로 추가합니다.
    @Override
    public void addCorsMappings(CorsRegistry registry) {
        List<String> origins = new ArrayList<>();
        origins.add(LOCAL_FRONTEND_ORIGIN);
        if (frontendOrigin != null && !frontendOrigin.isBlank()) {
            String origin = frontendOrigin.trim();
            if (!origins.contains(origin)) {
                origins.add(origin);
            }
        }

        registry.addMapping("/**")
                .allowedOrigins(origins.toArray(String[]::new))
                .allowedMethods("GET", "POST", "PATCH", "DELETE", "OPTIONS")
                .allowedHeaders("*");
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(authInterceptor)
                // 일단 모든 경로를 잠그고
                .addPathPatterns("/**")
                // 로그인 없이도 써야 하는 경로만 예외로 열어줍니다
                .excludePathPatterns(
                        "/health",               // ALB health check
                        "/actuator/**",          // Prometheus 스크랩. 토큰 없이 인스턴스 안에서만 연다
                        "/auth/**",              // 로그인
                        "/members",              // 회원가입 (POST /members)
                        "/members/nickname/**",  // 닉네임 중복 체크
                        "/members/email/**",     // 이메일 중복 체크
                        "/members/*/ratings",    // 유저별 평점 조회 (누구나 볼 수 있는 목록)
                        "/error",                // 스프링이 내부적으로 쓰는 경로
                        "/swagger-ui/**",        // Swagger UI
                        "/swagger-ui.html",
                        "/v3/api-docs/**"        // OpenAPI 스펙
                );
    }

    @Override
    public void addArgumentResolvers(List<HandlerMethodArgumentResolver> resolvers) {
        resolvers.add(loginMemberArgumentResolver);
    }
}
