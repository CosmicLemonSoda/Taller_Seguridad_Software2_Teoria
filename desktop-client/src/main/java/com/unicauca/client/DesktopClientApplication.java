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
        super("Taller - AutenticaciÃ³n y autorizaciÃ³n");
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setLayout(new BorderLayout(10, 10));

        JPanel loginPanel = new JPanel(new FlowLayout(FlowLayout.LEFT));
        loginPanel.setBorder(BorderFactory.createTitledBorder("AutenticaciÃ³n con Keycloak"));
        loginPanel.add(new JLabel("Usuario:"));
        loginPanel.add(usernameField);
        loginPanel.add(new JLabel("ContraseÃ±a:"));
        loginPanel.add(passwordField);

        JButton loginButton = new JButton("Iniciar sesiÃ³n");
        loginButton.addActionListener(e -> login());
        JButton logoutButton = new JButton("Cerrar sesiÃ³n");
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
        endpoints.setBorder(BorderFactory.createTitledBorder("Pruebas de endpoints vÃ­a API Gateway"));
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
            showMessage("Ingresa usuario y contraseÃ±a.");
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
                sessionLabel.setText("AutenticaciÃ³n fallida");
                showMessage("Error de autenticaciÃ³n (" + response.statusCode() + "):\n" + response.body());
                return;
            }

            accessToken = json.path("access_token").asText(null);
            if (accessToken == null || accessToken.isBlank()) {
                showMessage("Keycloak no devolviÃ³ access_token.");
                return;
            }

            String roles = extractRoles(accessToken);
            sessionLabel.setText("SesiÃ³n: " + username + " | Roles: " + roles);
            showMessage("AutenticaciÃ³n exitosa.\nUsuario: " + username + "\nRoles: " + roles
                    + "\nToken JWT recibido. Ya puedes probar los endpoints.");
        } catch (Exception ex) {
            showMessage("No fue posible iniciar sesiÃ³n: " + ex.getMessage());
        }
    }

    private void callEndpoint(String path) {
        if (accessToken == null) {
            showMessage("Primero debes iniciar sesiÃ³n. Sin token se espera 401 Unauthorized.");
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
        showMessage("SesiÃ³n local cerrada. El token fue eliminado de memoria.");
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