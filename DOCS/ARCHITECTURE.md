<div align="center">

<img src="img/logo.png" alt="Logo de ShareBeat" width="220">

</div>

# Arquitectura del Sistema y Prueba de Concepto (PoC)

**Módulo:** Proyecto Intermodular - 2º DAW

**Equipo de desarrollo:**
- Alejandro López Jiménez
- Laura Sierra Arrabal
- María Victoria Depaoli

**Repositorio:** https://github.com/vicky-dep/sharebeat

**Fecha de entrega:** 29 de noviembre de 2026

## 1. Visión general de la arquitectura

### 1.1. Modelo desacoplado de cuatro capas

| Capa | Responsabilidad | Tecnología / componentes | Estado actual |
|---|---|---|---|
| **1. Presentación** | Interfaz, navegación, formularios y visualización de cambios en tiempo real | Angular 20, SPA, componentes y servicios HTTP/WebSocket | **Base existente:** Angular 20.3.35, SCSS y servidor de desarrollo en Docker; funcionalidades pendientes |
| **2. Lógica de negocio** | Validación, autenticación, autorización, reglas de salas, cola y votos, API REST y eventos | Spring Boot 3.5.7 / Java 21; Controller → Service → Repository; DTO; Spring Security y WebSockets previstos | **Base existente:** aplicación Spring Boot y contenedor; capas funcionales pendientes |
| **3. Persistencia e integraciones** | Guardar usuarios, salas, canciones referenciadas y votos; integrar proveedores externos sin almacenar audio | MySQL 8.4; Spring Data JPA / Hibernate disponibles; integraciones oficiales de YouTube y SoundCloud **previstas** | **Conexión JDBC verificada**; entidades, repositorios e integraciones pendientes |
| **4. Infraestructura** | Orquestación, conectividad, puertos, persistencia y aislamiento | Docker Compose; servicios `database`, `backend` y `frontend`; red interna de Compose; volumen `mysql_data` | **Existentes y verificados:** los tres servicios |

La **capa 4 es transversal**: proporciona el entorno de ejecución y la conectividad de las otras tres capas; no es un paso adicional por el que circule cada petición.

### 1.2. Flujo de datos previsto

1. El usuario interactúa con la SPA de Angular desde el navegador.
2. Angular envía peticiones HTTP a la API REST de Spring Boot, intercambiando JSON. En las operaciones protegidas, se prevé enviar un token JWT mediante `Authorization: Bearer <token>`.
3. El controlador valida la solicitud y delega las reglas de negocio en el servicio; el repositorio accede a MySQL mediante JPA/JDBC.
4. Spring Boot devuelve una respuesta JSON que Angular muestra en pantalla.
5. Para los eventos de sala, participantes, cola y reproducción se prevé un canal WebSocket independiente de las peticiones REST.
6. La selección y reproducción musical utilizará las integraciones permitidas por YouTube y SoundCloud. ShareBeat **no almacenará ni servirá archivos de audio**.

## 2. Diagrama de arquitectura

El diagrama distingue los componentes ya disponibles de los previstos. Los puertos publicados corresponden al `docker-compose.yml` actual, incluidos los tres servicios ya operativos.

```mermaid
flowchart TB
    U["Usuario / navegador"]

    subgraph INF["CAPA 4 · Infraestructura — Docker Compose"]
        direction TB
        subgraph NET["Red interna predeterminada de Compose"]
            direction TB
            subgraph PRES["CAPA 1 · Presentación"]
                FE["frontend · Angular 20 SPA<br/>HTTP :4200"]
            end
            subgraph LOG["CAPA 2 · Lógica de negocio"]
                API["backend · Spring Boot 3.5.7 / Java 21<br/>REST JSON :8080 · WebSocket previsto"]
                SEC["Spring Security / JWT<br/>previsto"]
                CTRL["Controller + DTO<br/>previstos"]
                SVC["Service<br/>previsto"]
                REPO["Repository / JPA<br/>previsto"]
                API --> SEC --> CTRL --> SVC --> REPO
            end
            subgraph DATA["CAPA 3 · Persistencia"]
                DB[("database · MySQL 8.4<br/>TCP :3306")]
            end
            REPO -->|"JDBC / TCP 3306"| DB
        end
        VOL[("Volumen mysql_data")]
        DB --- VOL
    end

    EXT["YouTube / SoundCloud<br/>integraciones oficiales previstas"]
    U -->|"HTTP localhost:4200"| FE
    U -.->|"SPA en navegador: REST localhost:8080 / JSON; WS previsto"| API
    SVC -.->|"API de metadatos · prevista"| EXT
    U -.->|"Reproductor oficial HTTPS · previsto"| EXT
    HOST["Host local: 127.0.0.1:8080<br/>MySQL 127.0.0.1:3307 → 3306"]
    HOST -.-> API
    HOST -.-> DB

    classDef existing fill:#e0f2e9,stroke:#287e56,color:#183d2a;
    classDef planned fill:#e8edff,stroke:#5366a5,color:#243257,stroke-dasharray:5 3;
    class FE,API,DB,VOL existing;
    class SEC,CTRL,SVC,REPO,EXT planned;
```

### 2.1. Puertos, redes y protocolos

| Comunicación | Dirección / puerto | Protocolo | Estado |
|---|---|---|---|
| Navegador → backend (acceso directo de desarrollo) | `127.0.0.1:8080` | HTTP / JSON | Publicación existente en Compose |
| Backend → MySQL | `database:3306` | JDBC sobre TCP | Conexión JDBC verificada |
| Host → MySQL (herramientas locales) | `127.0.0.1:${DB_PORT:-3307}` → `3306` | TCP / MySQL | Publicación existente en Compose |
| Navegador → frontend | `127.0.0.1:4200` | HTTP | Acceso verificado desde el navegador |
| Angular → Spring Boot | `http://localhost:8080` desde el navegador (CORS local propuesto) | HTTP / REST / JSON | Pendiente de implementar y comprobar CORS |
| Clientes de una sala ↔ backend | Endpoint WebSocket por definir | WebSocket | Previsto para el MVP; no necesario para la PoC mínima |
| ShareBeat ↔ proveedores musicales | Según las APIs y reproductores oficiales | HTTPS | Previsto; sujeto a restricciones de proveedores |

Docker Compose crea por defecto una red interna del proyecto, aunque el archivo actual no declara una red con nombre propio. Los contenedores se resuelven por nombre de servicio (`database`). **Desde el navegador, `database` y `backend` no son nombres DNS utilizables como si el navegador estuviera dentro de Docker**: se accederá a los puertos publicados en el host o mediante un proxy configurado.

No se incorpora proxy inverso ni Redis en la PoC porque no forman parte de la configuración actual ni son necesarios para verificar el recorrido vertical mínimo.

## 3. Patrones de diseño aplicados

| Patrón | Aplicación prevista en ShareBeat | Problema que resuelve | Comprobación prevista |
|---|---|---|---|
| **Arquitectura en capas: Controller–Service–Repository** | US01–US08 y US10–US12: los controladores recibirán peticiones de usuarios, salas y cola; los servicios aplicarán reglas como «un voto por usuario y canción»; los repositorios accederán a MySQL. | Evita mezclar HTTP, reglas de negocio y consultas SQL; facilita pruebas y mantenimiento. | El endpoint de la PoC delegará la consulta a un servicio y un repositorio, sin SQL en el controlador. |
| **DTO (Data Transfer Object)** | US01–US03 y US05–US08: solicitudes y respuestas específicas, por ejemplo un DTO público de usuario sin `password_hash` y un DTO de estado de la PoC. | Impide exponer directamente entidades internas y campos sensibles en JSON. | Revisar que la respuesta de la PoC contiene únicamente los campos definidos. |
| **Filtros de seguridad / cadena de responsabilidad** | US02–US04 y US05–US08: Spring Security comprobará autenticación JWT y permisos antes de permitir editar perfiles o administrar salas. | Centraliza seguridad y evita repetir comprobaciones en cada controlador. | En el MVP, verificar rechazo de operaciones protegidas sin credenciales; la PoC tendrá un endpoint público de diagnóstico. |
| **Componentes y servicios en Angular** | US01–US03 y US05–US12: componentes contenedores (smart) coordinan el estado y los servicios HTTP/WebSocket; componentes presentacionales (dumb) reciben datos mediante `@Input()` y emiten eventos mediante `@Output()`. Por ejemplo, la vista de sala coordina la cola y la lista de participantes. | Separa presentación y acceso a datos, reduce duplicación y facilita reutilización. | En la PoC, un servicio consumirá el endpoint y un componente mostrará la respuesta. |
| **Adapter para proveedores musicales** | US09 y US11: abstracción común para metadatos de YouTube y SoundCloud, conservando la identidad del proveedor. | Evita acoplar la lógica de selección musical a una única API y facilita manejar indisponibilidad. | Posteriormente, probar respuestas normalizadas y errores de cada proveedor. |

## 4. Estrategia de rendimiento y escalabilidad

| Área | Medida técnica | Aplicación concreta | Métrica / validación |
|---|---|---|---|
| **Base de datos** | Índices sobre campos de búsqueda y relaciones | Índice único para correo de usuario; índices en claves foráneas de sala, participantes y votos. Para US12, restricción única compuesta sobre el identificador de la canción en cola y el del usuario, según el modelo definitivo. | En pruebas con al menos 1.000 registros de prueba, revisar con `EXPLAIN` que las consultas críticas utilizan índices adecuados y no hacen exploraciones completas evitables. Comprobar además que un segundo voto del mismo usuario sobre la misma entrada de cola es rechazado por la restricción única. |
| **Backend / API** | Paginación y consultas acotadas | Listados potencialmente extensos de salas o canciones referenciadas, con parámetros `page` y `size`. | Límite máximo propuesto de **50 elementos por página**; probar que una solicitud superior al límite se restringe o rechaza. |
| **Backend / API** | Diseño HTTP sin estado (stateless) | Autenticación prevista mediante JWT; no depender de sesiones HTTP persistidas en RAM del backend. | Probar que una petición protegida sin token válido es rechazada y que el servidor no necesita una sesión HTTP previa. |
| **Frontend** | Lazy loading de rutas | Cargar diferidamente vistas de salas y perfil, evitando incorporarlas innecesariamente a la carga inicial. | Verificar en las herramientas de red del navegador que los recursos de una ruta diferida no se descargan hasta navegar a ella. |
| **Persistencia / JPA** | Prevención de consultas N+1 | Utilizar proyecciones o `JOIN FETCH` cuando proceda para recuperar datos relacionados de la cola y sus votos (US10–US12), evitando consultas repetidas por cada elemento. | Revisar el SQL generado en una prueba con 10 y 50 entradas: el número de consultas de lectura no debe crecer linealmente con el número de entradas. Evitar combinar indiscriminadamente fetch de colecciones y paginación. |
| **Frontend / búsqueda musical** | Debouncing y eliminación de duplicados | Para US09, aplicar `debounceTime(350)` y `distinctUntilChanged()` de RxJS a los términos de búsqueda; el intervalo de 350 ms es una propuesta inicial. | En Network, comprobar que una secuencia de pulsaciones separadas por menos de 350 ms genera una sola petición al finalizar y que términos consecutivos idénticos no generan nuevas peticiones. |
| **Comunicación en tiempo real** | Envío de eventos a participantes de la sala | Difundir cambios de cola y participantes mediante WebSockets, evitando sondeos HTTP repetidos. | Con 10 clientes conectados, al menos el **95 %** de las actualizaciones deberá recibirse en menos de **2 s**, conforme al objetivo definido en la ERS. |

## 5. Validación mediante Prueba de Concepto (PoC)

La Prueba de Concepto tiene como objetivo validar la comunicación
end-to-end entre Angular, Spring Boot y MySQL mediante Docker Compose.

Se ha desarrollado en la rama independiente [feat/poc-architecture](https://github.com/vicky-dep/sharebeat/tree/feat/poc-architecture),
manteniendo la rama `main` como base de desarrollo del proyecto.

### 5.1. Estructura de carpetas

```text
backend/
├── src/main/java/com/sharebeat/
│   ├── controller/HealthController.java
│   ├── dto/SystemStatusResponse.java
│   ├── entity/SystemStatus.java
│   ├── repository/SystemStatusRepository.java
│   └── service/SystemStatusService.java
└── src/main/resources/
    ├── application.properties
    └── schema.sql

frontend/src/app/
├── app.config.ts
├── app.html
├── app.scss
├── app.spec.ts
├── app.ts
└── system-status.service.ts
```

### 5.2. Comandos de despliegue Docker

Desde la raíz del proyecto:

```bash
docker compose -p sharebeat-poc up --build -d
```

Comprobación del estado de los contenedores:

```bash
docker compose -p sharebeat-poc ps
```

### 5.3. Evidencias visuales de funcionamiento

Contenedores y estado de MySQL:

![Contenedores Docker](img/poc/01-compose.png)

Registro consultado en MySQL:

![Consulta a MySQL](img/poc/02-compose.png)

Respuesta JSON del endpoint REST:

![Respuesta de la API REST](img/poc/03-compose.png)

Dato recuperado en la interfaz Angular:

![Interfaz Angular](img/poc/04-compose.png)

Petición desde el navegador:

![Petición HTTP desde Angular](img/poc/05-compose.png)

### 5.4. Resultado de la implementación

La entidad `SystemStatus`, el repositorio `SystemStatusRepository`, el DTO `SystemStatusResponse`, el servicio `SystemStatusService` y el controlador `HealthController` implementan el flujo Controller–Service–Repository. El servicio consulta en MySQL el registro con identificador `1`, y el controlador lo devuelve como JSON en `GET /api/health`. CORS permite el origen `http://localhost:4200`.

En Angular, `SystemStatusService` consume el endpoint mediante `HttpClient`. La interfaz muestra el estado de conexión, el identificador y el mensaje recibido de la API. La tabla `system_status` se crea y se inicializa mediante `schema.sql`, ejecutado al iniciar Spring Boot.

Para repetir la comprobación, desde la raíz del proyecto:

```bash
if [ ! -f .env ]; then cp .env.example .env; fi
docker compose down
docker compose -p sharebeat-poc up --build -d
docker compose -p sharebeat-poc ps
```