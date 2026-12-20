<div align="center">

<img src="img/logo.png" alt="Logo de ShareBeat" width="220">

</div>

# Diseño de API y Especificación OpenAPI

**Módulo:** Proyecto Intermodular - 2º DAW

**Equipo de desarrollo:**
- Alejandro López Jiménez
- Laura Sierra Arrabal
- María Victoria Depaoli

**Repositorio:** https://github.com/vicky-dep/sharebeat

**Fecha de entrega:** 20 de diciembre de 2026

## 1. Estilo arquitectónico y convenciones

ShareBeat adopta una API RESTful bajo la metodología *Design-First*. El contrato OpenAPI 3.0.3 define previamente la comunicación entre el frontend SPA (Angular 20) y el backend (Java 21 y Spring Boot 3.5.7), permitiendo que ambos se desarrollen de forma coordinada e independiente.

El diseño mantiene la arquitectura definida en la Sesión 8, los requisitos de la [ERS](ERS.md) y el modelo relacional elaborado en la [Sesión 9](DB_DESIGN.md), implementado sobre MySQL 8.4 LTS mediante JPA/Hibernate.

### 1.1. Rutas y métodos HTTP

La URL base del entorno local es `http://localhost:8080/api/v1`. El versionado permite introducir futuras modificaciones incompatibles sin alterar el contrato de la versión anterior.

Los recursos se identifican mediante sustantivos en plural y las relaciones se representan mediante rutas anidadas de hasta dos niveles. Se mantiene la convención habitual `/auth/register` y `/auth/login` para la autenticación.

| Método | Finalidad |
|---|---|
| GET | Consultar un recurso o una colección. |
| POST | Crear un recurso o realizar una operación de validación o autenticación. |
| PATCH | Actualizar parcialmente un recurso. |
| PUT | Reemplazar el estado completo de un recurso. |
| DELETE | Eliminar un recurso. |

### 1.2. Paginación, filtrado y ordenación

Las colecciones de salas y referencias musicales utilizan parámetros de consulta. La respuesta paginada incluye los campos `items`, `page`, `limit`, `total` y `totalPages`.

| Parámetro | Descripción |
|---|---|
| `page` | Número de página, a partir de 1. Valor predeterminado: 1. |
| `limit` | Elementos por página. Valor predeterminado: 10; máximo: 50. |
| `sort` | Campo de ordenación. El prefijo `-` indica orden descendente. |
| `q` | Búsqueda parcial por nombre de sala o título de canción. |
| `privacidad` | Filtrado de salas públicas o privadas. |
| `proveedor` | Filtrado de canciones por YouTube o SoundCloud. |

**Ejemplo:** `GET /api/v1/salas?privacidad=PUBLICA&sort=-fechaCreacion&page=1&limit=10`

La lista de participantes no se pagina y permite filtrar mediante `conectado`. La cola tampoco se pagina ni admite ordenación arbitraria; se devuelve en el orden de reproducción establecido por el backend y permite filtrar mediante `estado`.

### 1.3. DTOs y convenciones de datos

Se utilizarán DTOs diferenciados de las entidades JPA para controlar los datos intercambiados entre frontend y backend.

| Tipo | Ejemplos |
|---|---|
| DTOs de entrada | `RegisterRequestDTO`, `CreateSalaRequestDTO`, `UpdateSalaRequestDTO`. |
| DTOs de salida | `UsuarioResponseDTO`, `SalaResponseDTO`, `EntradaColaResponseDTO`. |
| Respuestas paginadas | `SalaPageResponseDTO`, `CancionPageResponseDTO`. |
| Errores | `ErrorResponse`, `ErrorDetalleDTO`. |

Los datos se intercambian en formato JSON, utilizando propiedades en `camelCase`, identificadores enteros de 64 bits, fechas ISO 8601 en UTC y valores enumerados en mayúsculas. Cada esquema especifica los campos obligatorios, tipos, restricciones y ejemplos de valores.

Las contraseñas únicamente se reciben en los DTOs de entrada. Las respuestas nunca incluyen contraseñas ni sus hashes.

### 1.4. Comunicación en tiempo real

La API REST gestiona las consultas y operaciones sobre los recursos. Spring WebSockets complementa el contrato para difundir los cambios de participantes, cola y reproducción tras confirmar las operaciones correspondientes.

| Evento | Finalidad |
|---|---|
| `PARTICIPANTS_UPDATED` | Actualizar la presencia de los participantes. |
| `QUEUE_UPDATED` | Comunicar el estado actualizado de la cola compartida. |
| `PLAYBACK_UPDATED` | Sincronizar la canción, estado y posición de reproducción. |
| `ROOM_DELETED` | Notificar la eliminación de una sala. |

Estos eventos se describen en la extensión `x-websocket` del contrato. Al reconectarse, el cliente consulta el estado de la sala mediante REST. Las referencias musicales se reproducirán mediante las integraciones previstas de YouTube y SoundCloud, sin almacenar ni distribuir archivos de audio propios.

## 2. Seguridad y autenticación

### 2.1. Autenticación mediante JWT

ShareBeat utilizará autenticación sin estado mediante JSON Web Tokens (JWT), definida en OpenAPI mediante el esquema de seguridad `BearerAuth`.

1. El usuario se registra o inicia sesión mediante `POST /auth/register` o `POST /auth/login`.
2. El backend valida los datos y emite un token JWT con una vigencia de 3.600 segundos.
3. Angular incorpora el token en la cabecera de las peticiones protegidas:

```http
Authorization: Bearer <token>
```

4. El backend verifica la firma, caducidad, existencia de la cuenta y permisos del usuario antes de autorizar la operación.

Las contraseñas se almacenarán mediante BCrypt con un factor de coste mínimo de 10. En el registro se exigirá un mínimo de 8 caracteres y un máximo de 72 bytes UTF-8, comprobados en el backend. No se utilizarán tokens de renovación en el MVP.

El cierre de sesión (RF-03) se realiza en el cliente, eliminando el token, cerrando las conexiones WebSocket y regresando al inicio de sesión. Un token previamente copiado permanece válido hasta su caducidad, salvo que su cuenta haya sido eliminada.

### 2.2. Control de acceso y roles

El control de acceso se aplica según la autenticación, pertenencia a la sala y propiedad del recurso.

| Perfil | Permisos |
|---|---|
| Visitante no autenticado | Registro e inicio de sesión. |
| Usuario autenticado | Gestión de su cuenta, consulta de salas accesibles, creación de salas y acceso mediante invitación o identificador cuando esté permitido. |
| Participante de sala | Consultar participantes, seleccionar referencias musicales, añadir canciones, votar y consultar el estado de reproducción de su sala. |
| Creador de sala | Permisos de participante, modificación y eliminación de su sala, consulta de su código de invitación y control de la reproducción. |

No existe un rol global de administrador en el MVP. El administrador de una sala es su creador, identificado mediante `salas.id_creador`, tal como establece el modelo de datos.

Las salas privadas solo son accesibles a miembros autorizados o mediante un código de invitación válido. El código de invitación se devuelve únicamente al creador de la sala. El backend también comprueba la autenticación y pertenencia a la sala en las conexiones WebSocket y sus suscripciones.

La eliminación de cuenta requiere confirmación previa en la interfaz. Se eliminan físicamente la cuenta, sus salas, participaciones y votos; las aportaciones en salas ajenas se conservan sin referencia al usuario eliminado. Se invalida su acceso y se cierran sus conexiones activas.

## 3. Catálogo de endpoints

El contrato define 19 operaciones REST. Las rutas de esta tabla son relativas al prefijo común `/api/v1`.

| Método | Ruta | Acceso | Descripción | HTTP | RF |
|---|---|---|---|---|---|
| POST | `/auth/register` | Público | Registrar usuario y emitir JWT. | 201, 400, 409 | RF-01 |
| POST | `/auth/login` | Público | Autenticar usuario y emitir JWT. | 200, 400, 401 | RF-02 |
| GET | `/usuarios/me` | Autenticado | Consultar perfil propio. | 200, 401 | RF-04 |
| PATCH | `/usuarios/me` | Autenticado | Modificar nombre visible. | 200, 400, 401 | RF-04 |
| DELETE | `/usuarios/me` | Autenticado | Eliminar cuenta propia. | 204, 401 | RF-05 |
| GET | `/salas` | Autenticado | Listar salas accesibles. | 200, 400, 401 | RF-06, RF-07, RF-08 |
| POST | `/salas` | Autenticado | Crear sala y asignar a su creador. | 201, 400, 401 | RF-06, RF-08 |
| POST | `/participaciones` | Autenticado | Acceder mediante identificador o código de invitación. | 200, 201, 400, 401, 403, 404 | RF-07, RF-09 |
| GET | `/salas/{idSala}` | Autenticado con acceso | Consultar detalle de sala. | 200, 400, 401, 403, 404 | RF-06, RF-07, RF-08 |
| PATCH | `/salas/{idSala}` | Creador | Modificar nombre o privacidad. | 200, 400, 401, 403, 404 | RF-08 |
| DELETE | `/salas/{idSala}` | Creador | Eliminar sala. | 204, 400, 401, 403, 404 | RF-06 |
| GET | `/salas/{idSala}/participantes` | Participante / creador | Consultar participantes y presencia. | 200, 400, 401, 403, 404 | RF-09 |
| POST | `/salas/{idSala}/validaciones-musicales` | Participante / creador | Validar una referencia musical y obtener sus metadatos. | 200, 400, 401, 403, 404, 503 | RF-10 |
| GET | `/canciones` | Autenticado | Consultar referencias musicales registradas. | 200, 400, 401 | RF-10 |
| GET | `/salas/{idSala}/cola` | Participante / creador | Consultar cola compartida. | 200, 400, 401, 403, 404 | RF-11, RF-12, RF-14 |
| POST | `/salas/{idSala}/cola` | Participante / creador | Añadir una canción a la cola. | 201, 400, 401, 403, 404, 409, 503 | RF-10, RF-11, RF-12 |
| POST | `/entradas-cola/{idEntrada}/votos` | Participante / creador | Votar una entrada pendiente. | 201, 400, 401, 403, 404, 409 | RF-12, RF-14 |
| GET | `/salas/{idSala}/estado-reproduccion` | Participante / creador | Consultar estado sincronizado. | 200, 400, 401, 403, 404 | RF-13 |
| PUT | `/salas/{idSala}/estado-reproduccion` | Creador | Actualizar estado de reproducción. | 200, 400, 401, 403, 404, 409 | RF-12, RF-13 |

Todas las operaciones contemplan adicionalmente el código HTTP 500 y una respuesta `default` para otros errores HTTP 4xx o 5xx.

### 3.1. Reglas de negocio principales

- **Usuarios:** el correo es único. Se incorpora el nombre visible obligatorio, de acuerdo con el modelo de datos de la Sesión 9, para identificar las aportaciones sin mostrar el correo a otros participantes.
- **Salas:** el creador se registra automáticamente como participante. La creación genera un código de invitación e inicializa el estado de reproducción. Si el usuario ya pertenece a una sala, una nueva solicitud de acceso devuelve 200 sin duplicar la participación.
- **Referencias musicales:** el usuario proporciona una URL de YouTube o SoundCloud. El backend valida la referencia y obtiene los metadatos disponibles. La referencia se persiste al añadirla a la cola, reutilizando la combinación proveedor e identificador externo cuando ya exista.
- **Cola colaborativa:** no se permite añadir una canción que ya esté pendiente o reproduciéndose en la misma sala. Las operaciones concurrentes se gestionan mediante transacciones.
- **Votaciones:** cada participante puede emitir un voto por entrada pendiente. La prioridad se determina por número de votos y, en caso de empate, por antigüedad e identificador de entrada. Los votos no interrumpen la reproducción actual.
- **Reproducción:** el creador controla la reproducción, pausa y avance según el orden de la cola. El backend conserva el estado, la posición de referencia y la marca temporal del servidor, y comunica los cambios mediante WebSockets. El cliente ajusta la posición de reproducción según el tiempo transcurrido.

La tabla, el cierre de sesión en Angular (RF-03) y los eventos WebSocket (RF-09, RF-12 y RF-13) cubren los 14 requisitos funcionales definidos en la ERS. Las métricas de rendimiento y sincronización se verificarán durante las pruebas de la implementación.

## 4. Gestión estandarizada de errores

Se utiliza un único esquema `ErrorResponse` para las respuestas HTTP de error. Esto permite que Angular procese los errores de manera uniforme, sin exponer información interna del backend.

**Ejemplo:** respuesta HTTP 401 ante credenciales incorrectas.

```json
{
  "timestamp": "2026-12-19T10:30:00Z",
  "status": 401,
  "error": "Unauthorized",
  "code": "AUTH_INVALID_CREDENTIALS",
  "message": "Credenciales incorrectas.",
  "path": "/api/v1/auth/login",
  "details": []
}
```

En errores de validación, `details` puede incluir el campo afectado y el motivo mediante el esquema `ErrorDetalleDTO`. El campo `path` contiene la ruta real de la petición. Los ejemplos de respuestas reutilizadas son ilustrativos.

### 4.1. Códigos HTTP

| Código | Significado |
|---|---|
| 200 OK | Operación completada correctamente. |
| 201 Created | Recurso creado. |
| 204 No Content | Operación completada sin cuerpo de respuesta. |
| 400 Bad Request | Datos incorrectos o fallo de validación. |
| 401 Unauthorized | Credenciales o autenticación no válidas. |
| 403 Forbidden | Usuario autenticado sin permisos suficientes. |
| 404 Not Found | Recurso o contenido musical no encontrado. |
| 409 Conflict | Conflicto con una regla de negocio o el estado del recurso. |
| 500 Internal Server Error | Error interno del servidor. |
| 503 Service Unavailable | Proveedor musical temporalmente no disponible. |

### 4.2. Códigos de negocio

| HTTP | Código | Descripción |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Error en el formato o los campos recibidos. |
| 400 | `UNSUPPORTED_PROVIDER` | Proveedor musical no admitido. |
| 401 | `AUTH_INVALID_CREDENTIALS` | Credenciales incorrectas. |
| 401 | `AUTH_TOKEN_MISSING` | Token ausente. |
| 401 | `AUTH_TOKEN_INVALID` | Token inválido o cuenta inexistente. |
| 401 | `AUTH_TOKEN_EXPIRED` | Token caducado. |
| 403 | `ACCESS_DENIED` | Permisos insuficientes. |
| 404 | `RESOURCE_NOT_FOUND` | Recurso inexistente. |
| 404 | `TRACK_NOT_AVAILABLE` | Contenido musical no disponible. |
| 409 | `DUPLICATE_EMAIL` | Correo electrónico ya registrado. |
| 409 | `DUPLICATE_ACTIVE_TRACK` | Canción duplicada en la cola activa. |
| 409 | `DUPLICATE_VOTE` | Voto repetido para la misma entrada. |
| 409 | `TRACK_NOT_PENDING` | La entrada ya no está pendiente. |
| 409 | `INVALID_PLAYBACK_TRANSITION` | Cambio de reproducción no permitido. |
| 500 | `INTERNAL_ERROR` | Error interno. |
| 503 | `PROVIDER_UNAVAILABLE` | Proveedor musical temporalmente no disponible. |
| 4xx / 5xx | `HTTP_ERROR` | Otro error HTTP no catalogado específicamente. |

## 5. Validación en Swagger UI

El contrato completo se encuentra en [API/openapi.yaml](../API/openapi.yaml) y utiliza OpenAPI 3.0.3. Se organiza en los bloques `info`, `servers`, `paths`, `components` y `security`, con 19 operaciones REST, 28 esquemas de datos y referencias reutilizables mediante `$ref`.

Se ha cargado el archivo en [Swagger Editor](https://editor.swagger.io/) y comprobado el renderizado de su documentación interactiva: rutas, seguridad Bearer JWT, cuerpos de petición, ejemplos de respuesta y esquemas de datos.

Las evidencias corresponden a la validación del contrato de interfaz, no a la ejecución de endpoints del backend.

### 5.1. Catálogo de rutas

Vista general de los recursos, operaciones HTTP y rutas protegidas.

![Rutas de autenticación, usuarios y salas](img/swagger/01-rutas-generales.png)

![Rutas de participantes, canciones, cola, votos y reproducción](img/swagger/02-rutas-generales.png)

### 5.2. Peticiones y respuestas HTTP

Detalle de `POST /auth/login`, con su DTO de entrada, respuesta de autenticación y ejemplos de respuesta de error.

![Petición y respuesta de autenticación](img/swagger/03-respuestas-auth.png)

![Respuestas HTTP de autenticación](img/swagger/04-respuestas-auth.png)

![Ejemplos adicionales de errores HTTP](img/swagger/05-respuestas-auth.png)

### 5.3. Esquemas DTO

Detalle de los esquemas `RegisterRequestDTO` y `UsuarioResponseDTO`, donde se observa la separación entre los datos de entrada y salida, las restricciones de los campos y la protección de la contraseña.

![Esquemas de registro y usuario](img/swagger/06-schemas.png)

### 5.4. Swagger UI en Docker Compose

Se ha incorporado un servicio `swagger-ui` al entorno local de Docker Compose,
utilizando la imagen oficial de Swagger UI y montando el contrato OpenAPI
en modo de solo lectura.

La documentación interactiva está disponible en http://localhost:8081
y puede consultarse de forma independiente al backend.

Para iniciar únicamente este servicio:

```bash
docker compose up -d swagger-ui
```

![Swagger UI funcionando en el entorno local Docker](img/swagger/07-swagger-docker.png)