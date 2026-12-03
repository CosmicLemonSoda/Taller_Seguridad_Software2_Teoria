package com.unicauca.microserviceb;

import java.util.Map;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class HelloController {

    @GetMapping("/hello_student")
    @PreAuthorize("hasRole('student')")
    public Map<String, String> helloStudent(Authentication auth) {
        return response("Microservicio B: acceso permitido al estudiante", auth);
    }

    @GetMapping("/hello_coordinator")
    @PreAuthorize("hasRole('coordinator')")
    public Map<String, String> helloCoordinator(Authentication auth) {
        return response("Microservicio B: acceso permitido al coordinador", auth);
    }

    @GetMapping("/hello_company")
    @PreAuthorize("hasRole('company')")
    public Map<String, String> helloCompany(Authentication auth) {
        return response("Microservicio B: acceso permitido a la empresa", auth);
    }

    @GetMapping("/hello_all")
    public Map<String, String> helloAll(Authentication auth) {
        return response("Microservicio B: endpoint disponible para cualquier usuario autenticado", auth);
    }

    private Map<String, String> response(String message, Authentication auth) {
        return Map.of("message", message, "user", auth.getName(), "service", "microservice-b");
    }
}