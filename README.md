# ShareBeat

Aplicación web de radio colaborativa — Proyecto Intermodular de 2º DAW.

## Tecnologías

- Frontend: Angular 20 LTS y SCSS.
- Entorno de desarrollo frontend: Node.js 24 LTS.
- Backend: Java 21 y Spring Boot 3.5.7.
- Base de datos: MySQL 8.4 LTS.
- Contenedores: Docker y Docker Compose.
- Documentación de API: OpenAPI 3.0.3 y Swagger UI.

## Documentación del proyecto

La documentación de **ShareBeat** se encuentra organizada en GitHub Projects y en la carpeta `DOCS` del repositorio.

### Gestión y planificación

El proyecto se gestiona mediante GitHub Projects, donde se organizan las épicas, las historias de usuario, las prioridades y el seguimiento del desarrollo.

| Recurso | Descripción | Enlace |
|---|---|---|
| Tablero Kanban | Seguimiento de las historias por estado | [Ver tablero](https://github.com/users/vicky-dep/projects/1/views/1) |
| Product Backlog | Historias de usuario, responsables, prioridades y Story Points | [Ver tabla](https://github.com/users/vicky-dep/projects/1/views/2) |
| GitHub Issues | Listado de las 12 historias de usuario | [Ver historias](https://github.com/vicky-dep/sharebeat/issues) |

### Documentación técnica

| Sesión | Documento | Enlace |
|:---:|---|:---:|
| **05** | Riesgos técnicos, contingencias y PRL | [Ver documento](DOCS/RISK_MANAGEMENT.md) |
| **06** | Alcance del MVP, Story Points, matriz RACI y Gantt | [Ver documento](DOCS/ESTIMATION_GANTT.md) |
| **07** | Especificación de Requisitos Software (ERS) | [Ver documento](DOCS/ERS.md) |
| **08** | Arquitectura, patrones de diseño, rendimiento y prueba de concepto (PoC) | [Ver documento](DOCS/ARCHITECTURE.md) |
| **09** | Diseño y creación de la base de datos | [Ver documento](DOCS/DB_DESIGN.md) |
| **10** | Diseño de API y Especificación OpenAPI | [Ver documento](DOCS/API_SPEC.md) |

### Contrato de la API

El contrato de interfaz REST se encuentra en [API/openapi.yaml](API/openapi.yaml).

La documentación interactiva puede consultarse mediante Swagger UI en el entorno local.

## Requisitos previos

- Git.
- Docker Engine y Docker Compose (o Docker Desktop).
- Conexión a Internet para descargar las imágenes y dependencias.

No es necesario instalar Java, Maven, MySQL, Node.js, npm ni Angular CLI localmente para ejecutar el proyecto mediante Docker.

## Instalación y ejecución

### 1. Clonar el repositorio

Mediante HTTPS:

```bash
git clone https://github.com/vicky-dep/sharebeat.git
cd sharebeat
```

Si se dispone de una clave SSH configurada en GitHub, también se puede clonar mediante SSH:

```bash
git clone git@github.com:vicky-dep/sharebeat.git
cd sharebeat
```

### 2. Configurar las variables de entorno

```bash
cp .env.example .env
```

Editar `.env` y sustituir las contraseñas de ejemplo por contraseñas locales.

El archivo `.env` contiene credenciales y no debe subirse a GitHub.

La variable `DB_PORT` permite configurar el puerto de MySQL en el ordenador. Por defecto se utiliza el puerto `3307`, para evitar conflictos con otras instalaciones de MySQL.

Si ese puerto está ocupado, se puede cambiar en `.env` sin modificar `docker-compose.yml`.

### 3. Construir e iniciar los contenedores

```bash
docker compose up -d --build
```

Este comando inicia cuatro servicios:

- `database`: MySQL 8.4.
- `backend`: aplicación Spring Boot.
- `frontend`: aplicación Angular 20.
- `swagger-ui`: documentación interactiva de la API REST.

El backend espera a que MySQL supere su comprobación de disponibilidad antes de iniciarse.

El frontend se inicia después del backend.

Swagger UI funciona de forma independiente y carga directamente el contrato `API/openapi.yaml`.

### 4. Comprobar los contenedores

```bash
docker compose ps
```

Los cuatro servicios deben aparecer en ejecución y el servicio `database` debe mostrar el estado `healthy`.

Una vez iniciados, se puede acceder desde el navegador:

- Aplicación web: [http://localhost:4200](http://localhost:4200).
- Documentación interactiva de la API: [http://localhost:8081](http://localhost:8081).

Para iniciar únicamente Swagger UI:

```bash
docker compose up -d swagger-ui
```

### 5. Consultar los registros

```bash
docker compose logs -f
```

Para consultar únicamente el backend:

```bash
docker compose logs -f backend
```

Para consultar únicamente el frontend:

```bash
docker compose logs -f frontend
```

Para consultar únicamente la base de datos:

```bash
docker compose logs -f database
```

Para consultar únicamente Swagger UI:

```bash
docker compose logs -f swagger-ui
```

### 6. Detener el entorno

```bash
docker compose down
```

Los datos de MySQL se conservan en un volumen Docker.

**Importante:** `docker compose down -v` elimina también el volumen y puede provocar la pérdida de los datos locales.

## Configuración

Las variables se definen en `.env.example` y se personalizan mediante `.env`.

| Variable | Descripción |
|---|---|
| `DB_ROOT_PASSWORD` | Contraseña del administrador de MySQL |
| `DB_NAME` | Nombre de la base de datos |
| `DB_USER` | Usuario de la aplicación |
| `DB_PASSWORD` | Contraseña del usuario de la aplicación |
| `DB_PORT` | Puerto local de MySQL (por defecto, 3307) |

## Puertos

| Servicio | Dirección local | Puerto interno |
|---|---|---|
| Angular | [http://localhost:4200](http://localhost:4200) | 4200 |
| Spring Boot | [http://localhost:8080](http://localhost:8080) | 8080 |
| MySQL | 127.0.0.1:3307 (configurable mediante `DB_PORT`) | 3306 |
| Swagger UI | [http://localhost:8081](http://localhost:8081) | 8080 |

Los puertos están publicados únicamente en localhost.

Dentro de Docker, Spring Boot se conecta a MySQL mediante el nombre del servicio `database` y el puerto interno `3306`.

Por tanto, modificar `DB_PORT` no afecta a la comunicación entre los contenedores.

Los cuatro servicios comparten la red interna creada automáticamente por Docker Compose.

## Estado del proyecto

Actualmente se dispone de un entorno de desarrollo inicial integrado mediante Docker Compose, con los siguientes servicios y avances:

- Frontend Angular 20.
- Backend Spring Boot.
- Base de datos MySQL.
- Swagger UI con el contrato OpenAPI.
- Conexión entre Spring Boot y MySQL verificada.
- Acceso al frontend desde el navegador verificado.
- Diseño del modelo de datos y script SQL de creación.
- Contrato de interfaz REST definido y documentación interactiva disponible.

El frontend utiliza el servidor de desarrollo de Angular. Esta configuración está destinada al desarrollo local, no a producción.

La comunicación completa entre Angular, Spring Boot y MySQL se ha validado mediante una prueba de concepto (PoC) en la rama [feat/poc-architecture](https://github.com/vicky-dep/sharebeat/tree/feat/poc-architecture).

Las funcionalidades de autenticación, gestión de usuarios, salas colaborativas y reproducción musical se incorporarán progresivamente durante el desarrollo del MVP, siguiendo el contrato OpenAPI definido.

## Equipo

- Alejandro López Jiménez
- Laura Sierra Arrabal
- María Victoria Depaoli