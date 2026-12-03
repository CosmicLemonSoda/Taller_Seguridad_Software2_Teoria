# EjecuciÃ³n local del taller

## Requisitos
- JDK 17.
- Maven 3.9 o superior.
- Docker Desktop con Docker Compose.
- Puertos 8080, 8081, 8082 y 8083 disponibles.

## 1. Iniciar Keycloak
Desde la raÃ­z del proyecto:
```powershell
docker compose -f keycloak/docker-compose.yml up -d
```
Panel: http://localhost:8080 (admin / admin).
Realm importado: `sistema`.

Usuarios de prueba (contraseÃ±a `123`):
- `juan` â€” student
- `julio` â€” coordinator
- `empresa1` â€” company

## 2. Compilar
Desde la raÃ­z:
```powershell
mvn clean package
```

## 3. Ejecutar servicios
Abrir una terminal por servicio, siempre desde la raÃ­z del proyecto:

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

TambiÃ©n se puede probar `/a/...`, `/b/...`, `/microservice-a/...` y `/microservice-b/...` desde el cliente Swing.

> Las credenciales y el flujo Direct Access Grants son exclusivamente para el entorno acadÃ©mico local del taller. No reutilizarlos en producciÃ³n.