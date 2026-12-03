$ErrorActionPreference = "Stop"

$ProjectRoot = (Get-Location).Path
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-ProjectFile {
    param(
        [Parameter(Mandatory=$true)][string]$RelativePath,
        [Parameter(Mandatory=$true)][string]$Content
    )
    $FullPath = Join-Path $ProjectRoot $RelativePath
    $Parent = Split-Path -Parent $FullPath
    if (-not (Test-Path $Parent)) {
        New-Item -ItemType Directory -Path $Parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
    Write-Host "Creado: $RelativePath" -ForegroundColor Green
}

Write-Host "Generando la implementación del taller en: $ProjectRoot" -ForegroundColor Cyan

# ---------------------------------------------------------------------------
# Maven: proyecto agregador
# ---------------------------------------------------------------------------
Write-ProjectFile "pom.xml" @'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <groupId>com.unicauca.taller</groupId>
    <artifactId>taller-seguridad</artifactId>
    <version>1.0.0</version>
    <packaging>pom</packaging>
    <modules>
        <module>backend/api-gateway</module>
        <module>backend/microservice-a</module>
        <module>backend/microservice-b</module>
        <module>desktop-client</module>
    </modules>
    <properties>
        <java.version>17</java.version>
        <spring-boot.version>3.4.5</spring-boot.version>
        <spring-cloud.version>2024.0.1</spring-cloud.version>
        <maven.compiler.release>17</maven.compiler.release>
        <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
    </properties>
    <dependencyManagement>
        <dependencies>
            <dependency>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-dependencies</artifactId>
                <version>${spring-boot.version}</version>
                <type>pom</type>
                <scope>import</scope>
            </dependency>
            <dependency>
                <groupId>org.springframework.cloud</groupId>
                <artifactId>spring-cloud-dependencies</artifactId>
                <version>${spring-cloud.version}</version>
                <type>pom</type>
                <scope>import</scope>
            </dependency>
        </dependencies>
    </dependencyManagement>
    <build>
        <plugins>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-compiler-plugin</artifactId>
                <version>3.13.0</version>
                <configuration>
                    <release>${java.version}</release>
                </configuration>
            </plugin>
        </plugins>
        <pluginManagement>
            <plugins>
                <plugin>
                    <groupId>org.apache.maven.plugins</groupId>
                    <artifactId>maven-compiler-plugin</artifactId>
                    <version>3.13.0</version>
                    <configuration>
                        <release>${java.version}</release>
                    </configuration>
                </plugin>
                <plugin>
                    <groupId>org.springframework.boot</groupId>
                    <artifactId>spring-boot-maven-plugin</artifactId>
                    <version>${spring-boot.version}</version>
                </plugin>
            </plugins>
        </pluginManagement>
    </build>
</project>
'@

# ---------------------------------------------------------------------------
# Keycloak: realm, cliente, roles y usuarios de prueba
# ---------------------------------------------------------------------------
Write-ProjectFile "keycloak/docker-compose.yml" @'
services:
  keycloak:
    image: quay.io/keycloak/keycloak:26.0
    container_name: keycloak-taller
    command: start-dev --import-realm
    environment:
      KC_BOOTSTRAP_ADMIN_USERNAME: admin
      KC_BOOTSTRAP_ADMIN_PASSWORD: admin
    ports:
      - "8080:8080"
    volumes:
      - ./realm-export.json:/opt/keycloak/data/import/realm-export.json:ro
'@

Write-ProjectFile "keycloak/realm-export.json" @'
{
  "realm": "sistema",
  "enabled": true,
  "displayName": "Sistema - Taller de Seguridad",
  "clients": [
    {
      "clientId": "sistema-desktop",
      "name": "Cliente Java Swing",
      "enabled": true,
      "protocol": "openid-connect",
      "publicClient": true,
      "bearerOnly": false,
      "standardFlowEnabled": false,
      "implicitFlowEnabled": false,
      "directAccessGrantsEnabled": true,
      "serviceAccountsEnabled": false,
      "fullScopeAllowed": true,
      "clientAuthenticatorType": "client-secret",
      "attributes": {
        "access.token.lifespan": "900"
      },
      "protocolMappers": []
    }
  ],
  "roles": {
    "realm": [],
    "client": {
      "sistema-desktop": [
        { "name": "student", "description": "Estudiante" },
        { "name": "coordinator", "description": "Coordinador del PIS" },
        { "name": "company", "description": "Empresa" }
      ]
    }
  },
  "users": [
    {
      "username": "juan",
      "enabled": true,
      "email": "juan@unicauca.edu.co",
      "emailVerified": true,
      "firstName": "Juan",
      "lastName": "Estudiante",
      "credentials": [
        { "type": "password", "value": "123", "temporary": false }
      ],
      "clientRoles": {
        "sistema-desktop": ["student"]
      }
    },
    {
      "username": "julio",
      "enabled": true,
      "email": "julio@unicauca.edu.co",
      "emailVerified": true,
      "firstName": "Julio",
      "lastName": "Coordinador",
      "credentials": [
        { "type": "password", "value": "123", "temporary": false }
      ],
      "clientRoles": {
        "sistema-desktop": ["coordinator"]
      }
    },
    {
      "username": "empresa1",
      "enabled": true,
      "email": "empresa1@gmail.com",
      "emailVerified": true,
      "firstName": "Empresa",
      "lastName": "Uno",
      "credentials": [
        { "type": "password", "value": "123", "temporary": false }
      ],
      "clientRoles": {
        "sistema-desktop": ["company"]
      }
    }
  ]
}
'@

# ---------------------------------------------------------------------------
# API Gateway
# ---------------------------------------------------------------------------
Write-ProjectFile "backend/api-gateway/pom.xml" @'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <parent>
        <groupId>com.unicauca.taller</groupId>
        <artifactId>taller-seguridad</artifactId>
        <version>1.0.0</version>
        <relativePath>../../pom.xml</relativePath>
    </parent>
    <artifactId>api-gateway</artifactId>
    <dependencies>
        <dependency>
            <groupId>org.springframework.cloud</groupId>
            <artifactId>spring-cloud-starter-gateway</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-oauth2-resource-server</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-actuator</artifactId>
        </dependency>
    </dependencies>
    <build>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>
'@

Write-ProjectFile "backend/api-gateway/src/main/java/com/unicauca/gateway/ApiGatewayApplication.java" @'
package com.unicauca.gateway;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class ApiGatewayApplication {
    public static void main(String[] args) {
        SpringApplication.run(ApiGatewayApplication.class, args);
    }
}
'@

Write-ProjectFile "backend/api-gateway/src/main/java/com/unicauca/gateway/SecurityConfig.java" @'
package com.unicauca.gateway;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.web.server.ServerHttpSecurity;
import org.springframework.security.web.server.SecurityWebFilterChain;

@Configuration
public class SecurityConfig {

    @Bean
    SecurityWebFilterChain springSecurityFilterChain(ServerHttpSecurity http) {
        return http
                .csrf(ServerHttpSecurity.CsrfSpec::disable)
                .authorizeExchange(exchange -> exchange
                        .pathMatchers("/actuator/health").permitAll()
                        .anyExchange().authenticated())
                .oauth2ResourceServer(oauth2 -> oauth2.jwt(Customizer.withDefaults()))
                .build();
    }
}
'@

Write-ProjectFile "backend/api-gateway/src/main/resources/application.yml" @'
server:
  port: 8081

spring:
  application:
    name: api-gateway
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: http://localhost:8080/realms/sistema
  cloud:
    gateway:
      routes:
        - id: microservice-a-short
          uri: http://localhost:8082
          predicates:
            - Path=/a/**
          filters:
            - StripPrefix=1
        - id: microservice-a-full
          uri: http://localhost:8082
          predicates:
            - Path=/microservice-a/**
          filters:
            - StripPrefix=1
        - id: microservice-b-short
          uri: http://localhost:8083
          predicates:
            - Path=/b/**
          filters:
            - StripPrefix=1
        - id: microservice-b-full
          uri: http://localhost:8083
          predicates:
            - Path=/microservice-b/**
          filters:
            - StripPrefix=1

management:
  endpoints:
    web:
      exposure:
        include: health,info
'@

# ---------------------------------------------------------------------------
# Microservicio A
# ---------------------------------------------------------------------------
Write-ProjectFile "backend/microservice-a/pom.xml" @'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <parent>
        <groupId>com.unicauca.taller</groupId>
        <artifactId>taller-seguridad</artifactId>
        <version>1.0.0</version>
        <relativePath>../../pom.xml</relativePath>
    </parent>
    <artifactId>microservice-a</artifactId>
    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-security</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-oauth2-resource-server</artifactId>
        </dependency>
    </dependencies>
    <build>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>
'@

Write-ProjectFile "backend/microservice-a/src/main/java/com/unicauca/microservicea/MicroserviceAApplication.java" @'
package com.unicauca.microservicea;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class MicroserviceAApplication {
    public static void main(String[] args) {
        SpringApplication.run(MicroserviceAApplication.class, args);
    }
}
'@

Write-ProjectFile "backend/microservice-a/src/main/java/com/unicauca/microservicea/SecurityConfig.java" @'
package com.unicauca.microservicea;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.convert.converter.Converter;
import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
@EnableMethodSecurity
public class SecurityConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        return http
                .csrf(csrf -> csrf.disable())
                .authorizeHttpRequests(auth -> auth
                        .anyRequest().authenticated())
                .oauth2ResourceServer(oauth2 -> oauth2
                        .jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter())))
                .build();
    }

    @Bean
    Converter<Jwt, ? extends AbstractAuthenticationToken> jwtAuthenticationConverter() {
        JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(this::extractClientRoles);
        return converter;
    }

    private Collection<GrantedAuthority> extractClientRoles(Jwt jwt) {
        List<GrantedAuthority> authorities = new ArrayList<>();
        Map<String, Object> resourceAccess = jwt.getClaim("resource_access");
        if (resourceAccess == null) return authorities;

        Object clientObject = resourceAccess.get("sistema-desktop");
        if (!(clientObject instanceof Map<?, ?> client)) return authorities;

        Object rolesObject = client.get("roles");
        if (!(rolesObject instanceof Collection<?> roles)) return authorities;

        for (Object role : roles) {
            authorities.add(new SimpleGrantedAuthority("ROLE_" + role));
        }
        return authorities;
    }
}
'@

Write-ProjectFile "backend/microservice-a/src/main/java/com/unicauca/microservicea/HelloController.java" @'
package com.unicauca.microservicea;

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
        return response("Microservicio A: acceso permitido al estudiante", auth);
    }

    @GetMapping("/hello_coordinator")
    @PreAuthorize("hasRole('coordinator')")
    public Map<String, String> helloCoordinator(Authentication auth) {
        return response("Microservicio A: acceso permitido al coordinador", auth);
    }

    @GetMapping("/hello_company")
    @PreAuthorize("hasRole('company')")
    public Map<String, String> helloCompany(Authentication auth) {
        return response("Microservicio A: acceso permitido a la empresa", auth);
    }

    @GetMapping("/hello_all")
    public Map<String, String> helloAll(Authentication auth) {
        return response("Microservicio A: endpoint disponible para cualquier usuario autenticado", auth);
    }

    private Map<String, String> response(String message, Authentication auth) {
        return Map.of("message", message, "user", auth.getName(), "service", "microservice-a");
    }
}
'@

Write-ProjectFile "backend/microservice-a/src/main/resources/application.yml" @'
server:
  port: 8082

spring:
  application:
    name: microservice-a
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: http://localhost:8080/realms/sistema
'@

# ---------------------------------------------------------------------------
# Microservicio B
# ---------------------------------------------------------------------------
Write-ProjectFile "backend/microservice-b/pom.xml" @'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <parent>
        <groupId>com.unicauca.taller</groupId>
        <artifactId>taller-seguridad</artifactId>
        <version>1.0.0</version>
        <relativePath>../../pom.xml</relativePath>
    </parent>
    <artifactId>microservice-b</artifactId>
    <dependencies>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-web</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-security</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-oauth2-resource-server</artifactId>
        </dependency>
    </dependencies>
    <build>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>
'@

Write-ProjectFile "backend/microservice-b/src/main/java/com/unicauca/microserviceb/MicroserviceBApplication.java" @'
package com.unicauca.microserviceb;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class MicroserviceBApplication {
    public static void main(String[] args) {
        SpringApplication.run(MicroserviceBApplication.class, args);
    }
}
'@

Write-ProjectFile "backend/microservice-b/src/main/java/com/unicauca/microserviceb/SecurityConfig.java" @'
package com.unicauca.microserviceb;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.convert.converter.Converter;
import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
@EnableMethodSecurity
public class SecurityConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        return http
                .csrf(csrf -> csrf.disable())
                .authorizeHttpRequests(auth -> auth.anyRequest().authenticated())
                .oauth2ResourceServer(oauth2 -> oauth2
                        .jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter())))
                .build();
    }

    @Bean
    Converter<Jwt, ? extends AbstractAuthenticationToken> jwtAuthenticationConverter() {
        JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
        converter.setJwtGrantedAuthoritiesConverter(this::extractClientRoles);
        return converter;
    }

    private Collection<GrantedAuthority> extractClientRoles(Jwt jwt) {
        List<GrantedAuthority> authorities = new ArrayList<>();
        Map<String, Object> resourceAccess = jwt.getClaim("resource_access");
        if (resourceAccess == null) return authorities;

        Object clientObject = resourceAccess.get("sistema-desktop");
        if (!(clientObject instanceof Map<?, ?> client)) return authorities;

        Object rolesObject = client.get("roles");
        if (!(rolesObject instanceof Collection<?> roles)) return authorities;

        for (Object role : roles) {
            authorities.add(new SimpleGrantedAuthority("ROLE_" + role));
        }
        return authorities;
    }
}
'@

Write-ProjectFile "backend/microservice-b/src/main/java/com/unicauca/microserviceb/HelloController.java" @'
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
'@

Write-ProjectFile "backend/microservice-b/src/main/resources/application.yml" @'
server:
  port: 8083

spring:
  application:
    name: microservice-b
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: http://localhost:8080/realms/sistema
'@

# ---------------------------------------------------------------------------
# Cliente Desktop Java Swing
# ---------------------------------------------------------------------------
Write-ProjectFile "desktop-client/pom.xml" @'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <parent>
        <groupId>com.unicauca.taller</groupId>
        <artifactId>taller-seguridad</artifactId>
        <version>1.0.0</version>
        <relativePath>../pom.xml</relativePath>
    </parent>
    <artifactId>desktop-client</artifactId>
    <dependencies>
        <dependency>
            <groupId>com.fasterxml.jackson.core</groupId>
            <artifactId>jackson-databind</artifactId>
        </dependency>
    </dependencies>
    <build>
        <plugins>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-compiler-plugin</artifactId>
            </plugin>
            <plugin>
                <groupId>org.codehaus.mojo</groupId>
                <artifactId>exec-maven-plugin</artifactId>
                <version>3.5.0</version>
            </plugin>
        </plugins>
    </build>
</project>
'@

Write-ProjectFile "desktop-client/src/main/java/com/unicauca/client/DesktopClientApplication.java" @'
package com.unicauca.client;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import javax.swing.*;
import java.awt.*;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Base64;

public class DesktopClientApplication extends JFrame {

    private static final String KEYCLOAK_TOKEN_URL =
            "http://localhost:8080/realms/sistema/protocol/openid-connect/token";
    private static final String GATEWAY_URL = "http://localhost:8081";

    private final HttpClient http = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();
    private final ObjectMapper mapper = new ObjectMapper();

    private final JTextField usernameField = new JTextField("juan", 16);
    private final JPasswordField passwordField = new JPasswordField("123", 16);
    private final JLabel sessionLabel = new JLabel("No autenticado");
    private final JTextArea output = new JTextArea(18, 72);
    private String accessToken;

    public DesktopClientApplication() {
        super("Taller - Autenticación y autorización");
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setLayout(new BorderLayout(10, 10));

        JPanel loginPanel = new JPanel(new FlowLayout(FlowLayout.LEFT));
        loginPanel.setBorder(BorderFactory.createTitledBorder("Autenticación con Keycloak"));
        loginPanel.add(new JLabel("Usuario:"));
        loginPanel.add(usernameField);
        loginPanel.add(new JLabel("Contraseña:"));
        loginPanel.add(passwordField);

        JButton loginButton = new JButton("Iniciar sesión");
        loginButton.addActionListener(e -> login());
        JButton logoutButton = new JButton("Cerrar sesión");
        logoutButton.addActionListener(e -> logout());
        loginPanel.add(loginButton);
        loginPanel.add(logoutButton);

        JPanel north = new JPanel(new BorderLayout());
        north.add(loginPanel, BorderLayout.CENTER);
        north.add(sessionLabel, BorderLayout.SOUTH);
        add(north, BorderLayout.NORTH);

        output.setEditable(false);
        output.setFont(new Font(Font.MONOSPACED, Font.PLAIN, 12));
        add(new JScrollPane(output), BorderLayout.CENTER);

        JPanel endpoints = new JPanel(new GridLayout(0, 4, 6, 6));
        endpoints.setBorder(BorderFactory.createTitledBorder("Pruebas de endpoints vía API Gateway"));
        addEndpointButton(endpoints, "A - student", "/a/hello_student");
        addEndpointButton(endpoints, "A - coordinator", "/a/hello_coordinator");
        addEndpointButton(endpoints, "A - company", "/a/hello_company");
        addEndpointButton(endpoints, "A - all", "/a/hello_all");
        addEndpointButton(endpoints, "B - student", "/b/hello_student");
        addEndpointButton(endpoints, "B - coordinator", "/b/hello_coordinator");
        addEndpointButton(endpoints, "B - company", "/b/hello_company");
        addEndpointButton(endpoints, "B - all", "/b/hello_all");
        add(endpoints, BorderLayout.SOUTH);

        pack();
        setLocationRelativeTo(null);
    }

    private void addEndpointButton(JPanel panel, String label, String path) {
        JButton button = new JButton(label);
        button.addActionListener(e -> callEndpoint(path));
        panel.add(button);
    }

    private void login() {
        String username = usernameField.getText().trim();
        String password = new String(passwordField.getPassword());

        if (username.isBlank() || password.isBlank()) {
            showMessage("Ingresa usuario y contraseña.");
            return;
        }

        try {
            String body = "grant_type=password"
                    + "&client_id=" + encode("sistema-desktop")
                    + "&username=" + encode(username)
                    + "&password=" + encode(password);

            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(KEYCLOAK_TOKEN_URL))
                    .timeout(Duration.ofSeconds(15))
                    .header("Content-Type", "application/x-www-form-urlencoded")
                    .POST(HttpRequest.BodyPublishers.ofString(body))
                    .build();

            HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
            JsonNode json = mapper.readTree(response.body());

            if (response.statusCode() != 200) {
                accessToken = null;
                sessionLabel.setText("Autenticación fallida");
                showMessage("Error de autenticación (" + response.statusCode() + "):\n" + response.body());
                return;
            }

            accessToken = json.path("access_token").asText(null);
            if (accessToken == null || accessToken.isBlank()) {
                showMessage("Keycloak no devolvió access_token.");
                return;
            }

            String roles = extractRoles(accessToken);
            sessionLabel.setText("Sesión: " + username + " | Roles: " + roles);
            showMessage("Autenticación exitosa.\nUsuario: " + username + "\nRoles: " + roles
                    + "\nToken JWT recibido. Ya puedes probar los endpoints.");
        } catch (Exception ex) {
            showMessage("No fue posible iniciar sesión: " + ex.getMessage());
        }
    }

    private void callEndpoint(String path) {
        if (accessToken == null) {
            showMessage("Primero debes iniciar sesión. Sin token se espera 401 Unauthorized.");
            return;
        }

        try {
            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(GATEWAY_URL + path))
                    .timeout(Duration.ofSeconds(15))
                    .header("Authorization", "Bearer " + accessToken)
                    .GET()
                    .build();

            HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
            showMessage("GET " + path + "\nHTTP " + response.statusCode()
                    + "\n" + response.body());
        } catch (Exception ex) {
            showMessage("Error llamando " + path + ": " + ex.getMessage());
        }
    }

    private String extractRoles(String token) {
        try {
            String[] parts = token.split("\\.");
            if (parts.length < 2) return "(no disponibles)";
            byte[] decoded = Base64.getUrlDecoder().decode(parts[1]);
            JsonNode payload = mapper.readTree(decoded);
            JsonNode roles = payload.path("resource_access").path("sistema-desktop").path("roles");
            return roles.isArray() ? roles.toString() : "(sin roles)";
        } catch (Exception ex) {
            return "(no fue posible leerlos)";
        }
    }

    private void logout() {
        accessToken = null;
        sessionLabel.setText("No autenticado");
        showMessage("Sesión local cerrada. El token fue eliminado de memoria.");
    }

    private String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8);
    }

    private void showMessage(String message) {
        output.setText(message);
    }

    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> new DesktopClientApplication().setVisible(true));
    }
}
'@

# ---------------------------------------------------------------------------
# Documentación breve de ejecución
# ---------------------------------------------------------------------------
Write-ProjectFile "docs/ejecucion-local.md" @'
# Ejecución local del taller

## Requisitos
- JDK 17.
- Maven 3.9 o superior.
- Docker Desktop con Docker Compose.
- Puertos 8080, 8081, 8082 y 8083 disponibles.

## 1. Iniciar Keycloak
Desde la raíz del proyecto:
```powershell
docker compose -f keycloak/docker-compose.yml up -d
```
Panel: http://localhost:8080 (admin / admin).
Realm importado: `sistema`.

Usuarios de prueba (contraseña `123`):
- `juan` — student
- `julio` — coordinator
- `empresa1` — company

## 2. Compilar
Desde la raíz:
```powershell
mvn clean package
```

## 3. Ejecutar servicios
Abrir una terminal por servicio, siempre desde la raíz del proyecto:

```powershell
mvn -pl backend/microservice-a spring-boot:run
mvn -pl backend/microservice-b spring-boot:run
mvn -pl backend/api-gateway spring-boot:run
```

## 4. Ejecutar cliente Swing
```powershell
mvn -pl desktop-client exec:java -Dexec.mainClass=com.unicauca.client.DesktopClientApplication
```
Si Maven no encuentra el plugin exec, ejecutarlo desde VS Code con el plugin Maven o agregar `org.codehaus.mojo:exec-maven-plugin` al POM del cliente.

## 5. Pruebas esperadas
- Sin token: 401 Unauthorized.
- `juan` en `/a/hello_student`: 200.
- `juan` en `/a/hello_coordinator`: 403.
- `julio` en `/b/hello_coordinator`: 200.
- `empresa1` en `/b/hello_company`: 200.
- Cualquier usuario autenticado en `/b/hello_all`: 200.

También se puede probar `/a/...`, `/b/...`, `/microservice-a/...` y `/microservice-b/...` desde el cliente Swing.

> Las credenciales y el flujo Direct Access Grants son exclusivamente para el entorno académico local del taller. No reutilizarlos en producción.
'@

Write-Host ""
Write-Host "Archivos generados. No se ha iniciado ningún servicio." -ForegroundColor Cyan
Write-Host "Siguiente paso: revisar Java, Maven y Docker; luego ejecutar los comandos de compilación." -ForegroundColor Yellow
