<div align="center">

<img src="img/logo.png" alt="Logo de ShareBeat" width="220">

</div>

# Diseño de Base de Datos — ShareBeat

**Módulo:** Proyecto Intermodular - 2º DAW

**Equipo de desarrollo:**
- Alejandro López Jiménez
- Laura Sierra Arrabal
- María Victoria Depaoli

**Repositorio:** https://github.com/vicky-dep/sharebeat

**Fecha de entrega:** 13 de diciembre de 2026

## 1. Introducción

ShareBeat es una aplicación web gratuita de radio colaborativa que permite a usuarios registrados crear salas, compartir una cola musical, votar canciones y escuchar música de forma sincronizada. No almacena ni distribuye archivos de audio propios, sino referencias a contenidos de YouTube y SoundCloud mediante las integraciones oficiales previstas.

El diseño mantiene la arquitectura de cuatro capas definida en la sesión 8:

| Capa | Tecnología |
|---|---|
| Presentación | Angular 20 y SCSS |
| Lógica de negocio | Java 21 y Spring Boot 3.5.7 |
| Persistencia | MySQL 8.4 LTS, Spring Data JPA e Hibernate |
| Infraestructura | Docker Compose |

El esquema SQL manual será la referencia para el futuro mapeo de entidades JPA. Se ha diseñado para dar soporte a los 14 requisitos funcionales de la [ERS](ERS.md), las 12 historias de usuario del [alcance del MVP](ESTIMATION_GANTT.md) y las decisiones de [arquitectura](ARCHITECTURE.md) y [gestión de riesgos](RISK_MANAGEMENT.md). La validación realizada en esta sesión corresponde al esquema de datos, no a la implementación completa de la aplicación.

### 1.1. Evolución del diseño

Inicialmente, el requisito RF-01 contemplaba únicamente el correo electrónico y la contraseña para el registro de usuarios. Durante el diseño de la base de datos se ha decidido incorporar también el nombre visible del usuario, con el objetivo de facilitar su identificación dentro de las salas y las colas colaborativas sin exponer su correo electrónico a otros participantes. Este nombre podrá modificarse posteriormente desde el perfil, conforme al RF-04.

Durante el diseño de la base de datos se ha optado por la eliminación física de las cuentas de usuario, simplificando la gestión de los datos personales y sus relaciones. Al eliminar una cuenta, se eliminarán automáticamente las salas creadas por el usuario, sus participaciones y sus votos mediante las restricciones de integridad referencial. Las canciones añadidas a salas de otros usuarios se conservarán sin mantener la referencia al usuario eliminado. Esta decisión permite dar soporte al requisito RF-05 sin incorporar mecanismos adicionales de desactivación de cuentas o transferencia de administración. La aplicación deberá solicitar confirmación, informar de la pérdida de las salas propias e impedir el acceso posterior con credenciales o tokens de la cuenta eliminada, respetando las obligaciones legales de conservación que resulten aplicables.

Durante el diseño del modelo de datos se ha decidido identificar al administrador de cada sala mediante la referencia a su usuario creador, evitando almacenar roles redundantes. Asimismo, se ha prescindido de un estado adicional de apertura o cierre de salas, dado que esta funcionalidad no forma parte del MVP. De esta manera, se simplifica el modelo manteniendo los requisitos de creación, acceso y configuración de privacidad establecidos en la ERS.

Durante el diseño de la base de datos se ha concretado que una misma canción no podrá incorporarse varias veces simultáneamente a la cola activa de una sala. Los participantes podrán votar una canción ya incorporada mientras esté pendiente y, una vez finalizada su reproducción, podrán añadirla nuevamente. Esta decisión simplifica la gestión de la cola colaborativa y las votaciones, evitando duplicidades y facilitando el cumplimiento de los requisitos RF-11 y RF-14. Cada nueva incorporación inicia una votación independiente.

Estos ajustes concretan RF-01 y RF-14 y las historias US01 y US12; deberán tenerse en cuenta al actualizar sus criterios de aceptación. No modifican el stack ni amplían el alcance a funcionalidades ajenas al MVP.

## 2. Diagrama E/R Extendido

### 2.1. Entidades y atributos

```mermaid
erDiagram
    USUARIO {
        bigint id_usuario PK
        varchar email UK
        varchar nombre_usuario
        varchar password_hash
        datetime fecha_creacion
        datetime fecha_actualizacion "Opcional"
    }
    SALA {
        bigint id_sala PK
        bigint id_creador FK
        varchar codigo_invitacion UK
        varchar nombre
        enum privacidad
        datetime fecha_creacion
    }
    PARTICIPANTE_SALA {
        bigint id_participacion PK
        bigint id_sala FK
        bigint id_usuario FK
        boolean conectado
        datetime fecha_union
    }
    CANCION_REFERENCIA {
        bigint id_cancion PK
        enum proveedor
        varchar id_externo
        varchar titulo
        varchar artista_o_canal "Opcional"
        int duracion_segundos "Opcional"
        varchar url_origen
        varchar url_miniatura "Opcional"
        datetime fecha_registro
    }
    ENTRADA_COLA {
        bigint id_entrada PK
        bigint id_sala FK
        bigint id_cancion FK
        bigint id_anadido_por FK "Opcional"
        int orden_cola
        enum estado_entrada
        datetime fecha_anadida
    }
    VOTO_COLA {
        bigint id_voto PK
        bigint id_entrada FK
        bigint id_usuario FK
        datetime fecha_voto
    }
    ESTADO_REPRODUCCION {
        bigint id_sala PK, FK
        bigint id_entrada_actual FK "Opcional"
        enum estado_reproductor
        int posicion_ms
        datetime marca_tiempo_servidor
    }
    USUARIO ||--o{ SALA : crea
    SALA ||--o{ PARTICIPANTE_SALA : agrupa
    USUARIO ||--o{ PARTICIPANTE_SALA : participa
    SALA ||--o{ ENTRADA_COLA : contiene
    CANCION_REFERENCIA ||--o{ ENTRADA_COLA : referencia
    USUARIO |o--o{ ENTRADA_COLA : anade
    ENTRADA_COLA ||--o{ VOTO_COLA : recibe
    USUARIO ||--o{ VOTO_COLA : emite
    SALA ||--o| ESTADO_REPRODUCCION : mantiene
    ENTRADA_COLA |o--o| ESTADO_REPRODUCCION : reproduce
```

### 2.2. Cardinalidades y participación

| Relación | Cardinalidad | Participación |
|---|---|---|
| Usuario – Sala | 1:N | Usuario parcial (0..N salas); sala total (1 creador). |
| Sala – Participante | 1:N | Sala parcial (0..N); participación total (1 sala). |
| Usuario – Participante | 1:N | Usuario parcial (0..N); participación total (1 usuario). |
| Sala – Entrada | 1:N | Sala parcial (0..N); entrada total (1 sala). |
| Canción – Entrada | 1:N | Canción parcial (0..N); entrada total (1 canción). |
| Usuario – Entrada | 1:N opcional | Usuario parcial (0..N); entrada parcial (0..1 autor). |
| Entrada – Voto | 1:N | Entrada parcial (0..N); voto total (1 entrada). |
| Usuario – Voto | 1:N | Usuario parcial (0..N); voto total (1 usuario). |
| Sala – Estado | 1:1 opcional | Sala parcial (0..1 estado); estado total (1 sala). |
| Entrada – Estado | 1:1 opcional | Ambos parciales (0..1). Regla del dominio validada por el servicio. |

Las relaciones N:M entre usuarios y salas, salas y canciones, y usuarios y entradas se resuelven mediante `participantes_sala`, `entradas_cola` y `votos_cola`, respectivamente. El backend asociará al creador como participante e inicializará el estado de reproducción al crear la sala. El DDL permite que una sala aún no tenga estado; también permite que varios estados referencien una misma entrada, por lo que la cardinalidad lógica de la última relación y la pertenencia a la misma sala deberán garantizarse en el servicio.

### 2.3. Herencia

No se utiliza herencia de usuarios: el visitante no dispone de una cuenta autenticada y el administrador de sala es un usuario registrado que ha creado una sala concreta. No existen atributos exclusivos de una subclase ni un administrador global en el MVP. La administración se determina mediante `salas.id_creador`.

## 3. Transformación al Modelo Relacional y Normalización

### 3.1. Esquema relacional

| Tabla | Clave primaria | Claves alternativas | Claves foráneas |
|---|---|---|---|
| `usuarios` | id_usuario | email | — |
| `salas` | id_sala | codigo_invitacion | id_creador → usuarios |
| `participantes_sala` | id_participacion | (id_sala, id_usuario) | id_sala → salas; id_usuario → usuarios |
| `canciones_referencia` | id_cancion | (proveedor, id_externo) | — |
| `entradas_cola` | id_entrada | — | id_sala → salas; id_cancion → canciones_referencia; id_anadido_por → usuarios |
| `votos_cola` | id_voto | (id_entrada, id_usuario) | id_entrada → entradas_cola; id_usuario → usuarios |
| `estado_reproduccion` | id_sala | — | id_sala → salas; id_entrada_actual → entradas_cola |

Las entidades se transforman en tablas. En las relaciones 1:N, la clave primaria del lado uno se incorpora como clave foránea en el lado muchos. Las tablas asociativas conservan atributos propios de la relación. Se emplean identificadores simples autoincrementales para facilitar el mapeo JPA, sin renunciar a las restricciones de unicidad compuestas. En `estado_reproduccion`, la clave primaria es también foránea, garantizando un máximo de un estado por sala.

### 3.2. Justificación de la normalización

El modelo de datos de ShareBeat se ha diseñado desde el inicio teniendo en cuenta los principios de normalización, evitando grupos repetitivos, dependencias parciales y dependencias transitivas. A continuación, se verifica el cumplimiento de las tres primeras formas normales sobre el modelo relacional resultante.

**Primera forma normal (1FN).** Cada atributo contiene un valor atómico y cada fila se identifica mediante una clave primaria. Los participantes, canciones de una cola y votos se representan mediante filas independientes, no mediante listas almacenadas en una columna.

**Segunda forma normal (2FN).** Se cumple la 1FN y los atributos no clave dependen de la totalidad de cada clave candidata. Las claves alternativas compuestas también se consideran: `conectado` y `fecha_union` dependen de la pareja sala-usuario; `fecha_voto` depende de la pareja entrada-usuario; los metadatos de una canción dependen de la combinación proveedor-identificador externo, no de uno de ellos aisladamente.

**Tercera forma normal (3FN).** Se cumple la 2FN y, según las dependencias funcionales del dominio, no se almacenan atributos no clave que dependan transitivamente de otros atributos no clave. Los datos personales se mantienen en `usuarios`, los metadatos musicales en `canciones_referencia` y los datos de participación y voto en sus respectivas tablas. Por ejemplo, `entradas_cola` referencia una canción mediante `id_cancion`, sin duplicar título, artista ni URL. Tampoco se almacena el total de votos, que se obtiene mediante `COUNT(*)`. El orden de cola y los estados operativos se mantienen como datos de negocio; su coherencia entre tablas corresponde al servicio transaccional.

### 3.3. Integridad referencial

| Tabla dependiente | Clave foránea | ON DELETE |
|---|---|---|
| salas | id_creador | CASCADE |
| participantes_sala | id_sala, id_usuario | CASCADE |
| entradas_cola | id_sala | CASCADE |
| entradas_cola | id_cancion | RESTRICT |
| entradas_cola | id_anadido_por | SET NULL |
| votos_cola | id_entrada, id_usuario | CASCADE |
| estado_reproduccion | id_sala | CASCADE |
| estado_reproduccion | id_entrada_actual | SET NULL |

Todas las claves foráneas utilizan `ON UPDATE CASCADE`. La eliminación de cuentas conserva las aportaciones en salas ajenas sin identificar a su autor; las referencias musicales se conservan mientras sean necesarias y no se eliminan automáticamente al borrar una sala.

### 3.4. Reglas de negocio previstas en Spring Boot

- Validar el registro, almacenar únicamente hashes BCrypt con coste mínimo 10 y comprobar la existencia de la cuenta en las operaciones protegidas.
- Autorizar el acceso a salas según su privacidad y el código de invitación; reservar la administración al creador.
- Gestionar las conexiones mediante WebSockets, incluyendo desconexiones, reconexiones y reinicio del servidor. `conectado` comienza en 0.
- Validar las referencias musicales externas antes de incorporarlas. Los identificadores externos distinguen mayúsculas y minúsculas; una duración desconocida se almacena como NULL.
- Serializar las modificaciones de la cola por sala mediante transacciones y bloqueo apropiado, evitando duplicados activos y pérdidas de incorporaciones concurrentes.
- Admitir votos únicamente de participantes sobre canciones pendientes; priorizar por número de votos y desempatar por antigüedad (identificador de entrada si coincide la fecha). No interrumpir la reproducción actual por una votación.
- Inicializar el estado de reproducción, comprobar que la entrada actual pertenece a la misma sala y mantener coherentes los estados y posiciones en una transacción. Si se elimina la entrada actual, restablecer el reproductor a DETENIDO y la posición a cero.
- Actualizar la posición y marca temporal ante eventos relevantes, no cada segundo. Durante la reproducción, estimar la posición actual a partir del tiempo transcurrido; durante la pausa, conservar la posición. Difundir los cambios mediante WebSockets.
- Tras eliminar una cuenta, invalidar su acceso, cerrar sus conexiones y recalcular las colas afectadas.

### 3.5. Índices

| Índice explícito | Columnas | Finalidad |
|---|---|---|
| idx_salas_creador | id_creador | Salas propias |
| idx_salas_privacidad | privacidad | Filtrado por privacidad |
| idx_participantes_sala_conectado | id_sala, conectado | Participantes conectados |
| idx_participantes_usuario | id_usuario | Participaciones del usuario |
| idx_canciones_titulo | titulo | Búsquedas por título compatibles con el índice |
| idx_entradas_sala_estado_orden | id_sala, estado_entrada, orden_cola | Consulta ordenada de la cola |
| idx_entradas_cancion | id_cancion | Referencias musicales |
| idx_entradas_anadido_por | id_anadido_por | Aportaciones del usuario |
| idx_votos_usuario | id_usuario | Votos del usuario |
| idx_estado_entrada_actual | id_entrada_actual | Entrada en reproducción |

Los índices de las claves primarias y restricciones UNIQUE complementan los diez índices explícitos. Su existencia se ha verificado en MySQL. La eficacia de los índices se evaluará posteriormente mediante EXPLAIN y datos representativos (al menos 1000 filas de prueba), conforme a la estrategia de arquitectura.

### 3.6. Trazabilidad con la ERS

| Requisito | Historia | Soporte del modelo y lógica prevista |
|---|---|---|
| RF-01 Registro | US01 | usuarios: email único, nombre y hash obligatorios. |
| RF-02 Inicio de sesión | US02 | usuarios: búsqueda por email y comprobación de hash. |
| RF-03 Cierre de sesión | US02 | Gestión de autenticación en aplicación; sin tabla de sesiones prevista. |
| RF-04 Perfil | US03 | usuarios: consulta y modificación de datos propios. |
| RF-05 Eliminación | US04 | usuarios y acciones CASCADE/SET NULL. |
| RF-06 Creación de salas | US05 | salas: creador y código único. |
| RF-07 Invitación | US06 | salas y participantes_sala: código y autorización. |
| RF-08 Privacidad | US07 | salas: ENUM privacidad. |
| RF-09 Participantes | US08 | participantes_sala: presencia y WebSockets. |
| RF-10 Selección musical | US09 | canciones_referencia: proveedor, identificador y metadatos. |
| RF-11 Cola compartida | US10 | entradas_cola: canción, sala, autor y orden. |
| RF-12 Actualización de cola | US10 | entradas_cola y votos_cola; eventos WebSocket. |
| RF-13 Sincronización | US11 | estado_reproduccion y entradas_cola; posición y marca temporal (RT-03). |
| RF-14 Votaciones | US12 | votos_cola: unicidad entrada-usuario y priorización. |

El diseño contempla los 14 RF sin afirmar que estén implementados. Apoya RNF-01 mediante índices, RNF-02 mediante persistencia del hash, RNF-03 mediante eliminación de datos personales, RNF-05 mediante compatibilidad con MySQL en Docker y RNF-06 mediante persistencia de cola y presencia. RNF-04 y RNF-07 corresponden principalmente a la interfaz y las pruebas de compatibilidad. Las métricas de rendimiento, seguridad y tiempo real deberán verificarse durante el desarrollo.

## 4. Diccionario de Datos

Todos los identificadores son BIGINT UNSIGNED. Las fechas utilizan DATETIME(6); las fechas de creación, unión, registro, incorporación y voto tienen por defecto CURRENT_TIMESTAMP(6). Las tablas utilizan InnoDB y utf8mb4_unicode_ci, salvo la intercalación específica de id_externo. PK = clave primaria; FK = clave foránea; AI = AUTO_INCREMENT; NN = NOT NULL; UQ = UNIQUE.

### 4.1. `usuarios`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_usuario` | `BIGINT UNSIGNED` | PK, AI | Identificador |
| `email` | `VARCHAR(255)` | NN, UQ, no vacío | Correo de acceso |
| `nombre_usuario` | `VARCHAR(80)` | NN, longitud mínima 2 tras TRIM | Nombre visible |
| `password_hash` | `VARCHAR(255)` | NN | Hash de contraseña |
| `fecha_creacion` | `DATETIME(6)` | NN, fecha actual | Alta |
| `fecha_actualizacion` | `DATETIME(6)` | NULL, ON UPDATE CURRENT_TIMESTAMP(6) | Última modificación |

### 4.2. `salas`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_sala` | `BIGINT UNSIGNED` | PK, AI | Identificador |
| `id_creador` | `BIGINT UNSIGNED` | NN, FK | Administrador |
| `codigo_invitacion` | `VARCHAR(64)` | NN, UQ | Código de acceso |
| `nombre` | `VARCHAR(120)` | NN, no vacío | Nombre de sala |
| `privacidad` | `ENUM` | NN, PUBLICA por defecto | PUBLICA / PRIVADA |
| `fecha_creacion` | `DATETIME(6)` | NN, fecha actual | Creación |

### 4.3. `participantes_sala`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_participacion` | `BIGINT UNSIGNED` | PK, AI | Identificador |
| `id_sala` | `BIGINT UNSIGNED` | NN, FK | Sala |
| `id_usuario` | `BIGINT UNSIGNED` | NN, FK | Participante |
| `conectado` | `TINYINT(1)` | NN, CHECK 0 o 1, default 0 | Presencia |
| `fecha_union` | `DATETIME(6)` | NN, fecha actual | Incorporación |

Restricción compuesta: `UNIQUE (id_sala, id_usuario)`.

### 4.4. `canciones_referencia`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_cancion` | `BIGINT UNSIGNED` | PK, AI | Identificador interno |
| `proveedor` | `ENUM` | NN | YOUTUBE / SOUNDCLOUD |
| `id_externo` | `VARCHAR(128)` | NN, utf8mb4_bin | Identificador externo |
| `titulo` | `VARCHAR(255)` | NN, no vacío | Título |
| `artista_o_canal` | `VARCHAR(255)` | NULL | Autor o canal |
| `duracion_segundos` | `INT UNSIGNED` | NULL | Duración conocida |
| `url_origen` | `VARCHAR(500)` | NN, no vacía | Referencia externa |
| `url_miniatura` | `VARCHAR(500)` | NULL | Imagen externa |
| `fecha_registro` | `DATETIME(6)` | NN, fecha actual | Registro de referencia |

Restricción compuesta: `UNIQUE (proveedor, id_externo)`.

### 4.5. `entradas_cola`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_entrada` | `BIGINT UNSIGNED` | PK, AI | Identificador de incorporación |
| `id_sala` | `BIGINT UNSIGNED` | NN, FK | Sala |
| `id_cancion` | `BIGINT UNSIGNED` | NN, FK | Canción |
| `id_anadido_por` | `BIGINT UNSIGNED` | NULL, FK | Autor de la aportación |
| `orden_cola` | `INT` | NN, CHECK >= 1 | Posición |
| `estado_entrada` | `ENUM` | NN, PENDIENTE por defecto | PENDIENTE / REPRODUCIENDO / REPRODUCIDA |
| `fecha_anadida` | `DATETIME(6)` | NN, fecha actual | Incorporación |

### 4.6. `votos_cola`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_voto` | `BIGINT UNSIGNED` | PK, AI | Identificador |
| `id_entrada` | `BIGINT UNSIGNED` | NN, FK | Entrada votada |
| `id_usuario` | `BIGINT UNSIGNED` | NN, FK | Usuario votante |
| `fecha_voto` | `DATETIME(6)` | NN, fecha actual | Emisión del voto |

Restricción compuesta: `UNIQUE (id_entrada, id_usuario)`.

### 4.7. `estado_reproduccion`

| Columna | Tipo SQL | Restricciones | Descripción |
|---|---|---|---|
| `id_sala` | `BIGINT UNSIGNED` | PK, FK | Sala asociada |
| `id_entrada_actual` | `BIGINT UNSIGNED` | NULL, FK | Entrada actual |
| `estado_reproductor` | `ENUM` | NN, DETENIDO por defecto | PAUSADO / REPRODUCIENDO / DETENIDO |
| `posicion_ms` | `INT` | NN, CHECK >= 0, default 0 | Posición en milisegundos |
| `marca_tiempo_servidor` | `DATETIME(6)` | NN, fecha actual inicial | Instante de referencia; actualizado por el servicio |

## 5. Evidencia de Implementación SQL

### 5.1. Script de creación

El script completo se encuentra en [`DB/init.sql`](../DB/init.sql). Incluye DROP TABLE IF EXISTS en orden inverso de dependencias, CREATE TABLE, claves primarias y foráneas, restricciones NOT NULL, UNIQUE y CHECK, tipos ENUM nativos de MySQL, acciones referenciales e índices explícitos. Se ejecuta sobre una base de datos previamente seleccionada.

**Precaución:** el script elimina las tablas existentes. Debe ejecutarse únicamente sobre una base de datos de pruebas o una instalación inicial autorizada; no constituye una migración no destructiva.

### 5.2. Entorno y ejecución

Se creó un contenedor temporal independiente con MySQL 8.4.13, sin publicar puertos ni modificar Docker Compose o la base de datos original de ShareBeat. Desde la raíz del repositorio:

```bash
docker run -d --name sharebeat-db-test \
  -e MYSQL_ROOT_PASSWORD=test123 \
  -e MYSQL_DATABASE=sharebeat_test mysql:8.4

docker logs --tail 20 sharebeat-db-test
```

Tras confirmar que MySQL estaba preparado para recibir conexiones:

```bash
docker exec -i sharebeat-db-test mysql -u root -ptest123 sharebeat_test < DB/init.sql && echo "Script ejecutado correctamente"

docker exec -it sharebeat-db-test mysql -u root -ptest123 sharebeat_test -e "SELECT VERSION(); 

SHOW TABLES;"
```

![Ejecución correcta del script y creación de las siete tablas](img/db/01-ejecucion.png)

Se crearon las siete tablas sin errores. Se ejecutó el script una segunda vez, también sin errores, verificando su capacidad de reconstruir el esquema. La contraseña utilizada era exclusiva del entorno temporal; la advertencia del cliente MySQL no impidió la ejecución.

### 5.3. Comprobación de índices

```sql
SELECT TABLE_NAME, INDEX_NAME,
       GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX) AS COLUMNAS
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = 'sharebeat_test'
GROUP BY TABLE_NAME, INDEX_NAME
ORDER BY TABLE_NAME, INDEX_NAME;
```

![Índices existentes en MySQL](img/db/02-indices.png)

Se comprobaron 22 índices: 7 claves primarias, 5 restricciones de unicidad y 10 índices explícitos. Esta comprobación acredita su creación, no su rendimiento bajo carga.

### 5.4. Validación de restricciones

Se introdujeron datos ficticios en las siete tablas: dos usuarios, una sala creada por el usuario 1, dos participaciones, una referencia musical, una entrada añadida por el usuario 2, un voto del usuario 2 y un estado de reproducción. Los valores de contraseña eran simulados, puesto que no se estaba probando la autenticación.

| Prueba | Resultado observado |
|---|---|
| Repetir el voto (entrada 1, usuario 2) | ERROR 1062: UNIQUE |
| Insertar una entrada con orden 0 | ERROR 3819: CHECK |
| Insertar una participación con usuario 999 | ERROR 1452: FOREIGN KEY |
| Insertar un usuario con email NULL | ERROR 1048: NOT NULL |

![Rechazo de operaciones que vulneran las restricciones](img/db/03-restricciones.png)

Las cuatro operaciones inválidas fueron rechazadas correctamente.

### 5.5. Eliminación de cuentas e integridad referencial

Primero se eliminó al participante que había añadido una canción y emitido un voto:

```sql
DELETE FROM usuarios WHERE id_usuario = 2;
SELECT * FROM usuarios;
SELECT * FROM participantes_sala;
SELECT * FROM votos_cola;
SELECT id_entrada, id_sala, id_cancion, id_anadido_por
FROM entradas_cola;
```

![Eliminación de participante y conservación de su aportación](img/db/04-eliminacion-usuario.png)

Se comprobó la eliminación de la cuenta, participación y voto mediante CASCADE. La entrada musical se conservó con id_anadido_por igual a NULL mediante SET NULL.

A continuación, se eliminó al creador de la sala:

```sql
DELETE FROM usuarios WHERE id_usuario = 1;
SELECT * FROM usuarios;
SELECT * FROM salas;
SELECT * FROM participantes_sala;
SELECT * FROM entradas_cola;
SELECT * FROM estado_reproduccion;
SELECT * FROM votos_cola;
SELECT * FROM canciones_referencia;
```

![Eliminación en cascada de la sala y sus elementos](img/db/05-eliminacion-cascada.png)

Se comprobó que desaparecieron la sala, su participación restante, la entrada musical y el estado de reproducción. La tabla de votos ya estaba vacía por la prueba anterior. La referencia musical se conservó, tal como estaba previsto.

### 5.6. Resultado de la validación

Las pruebas previstas del esquema SQL se completaron satisfactoriamente: creación, reejecución, existencia de índices, restricciones representativas y acciones de eliminación. No se han probado aún la totalidad de las reglas de negocio, la autenticación, las integraciones externas, la sincronización musical ni el rendimiento bajo carga.

Finalmente, se eliminó el contenedor temporal y su volumen anónimo:

```bash
docker rm -f -v sharebeat-db-test
docker ps
```

Se comprobó que los contenedores originales de ShareBeat continuaban activos y que MySQL permanecía en estado healthy. El script y las evidencias quedan preparados para su versionado en Git junto con este documento.

## Anexo: Diagrama UML de persistencia

El siguiente diagrama representa las entidades Java previstas para Spring Data JPA. Las asociaciones se expresan mediante referencias a objetos, en lugar de duplicar sus identificadores como atributos. Se utiliza Long para los identificadores dentro del rango positivo representable en Java, Integer para posiciones y Long para duración, Boolean para presencia y LocalDateTime para DATETIME(6), con convención UTC. La clave compartida del estado podrá mapearse mediante @MapsId. Los ENUM de Java se mapearán por nombre, no por ordinal. Las clases todavía no están implementadas.

```mermaid
classDiagram
    class Usuario {
        -Long idUsuario
        -String email
        -String nombreUsuario
        -String passwordHash
        -LocalDateTime fechaCreacion
        -LocalDateTime fechaActualizacion
    }
    class Sala {
        -Long idSala
        -String codigoInvitacion
        -String nombre
        -Privacidad privacidad
        -LocalDateTime fechaCreacion
    }
    class ParticipanteSala {
        -Long idParticipacion
        -Boolean conectado
        -LocalDateTime fechaUnion
    }
    class CancionReferencia {
        -Long idCancion
        -Proveedor proveedor
        -String idExterno
        -String titulo
        -String artistaOCanal
        -Long duracionSegundos
        -String urlOrigen
        -String urlMiniatura
        -LocalDateTime fechaRegistro
    }
    class EntradaCola {
        -Long idEntrada
        -Integer ordenCola
        -EstadoEntrada estadoEntrada
        -LocalDateTime fechaAnadida
    }
    class VotoCola {
        -Long idVoto
        -LocalDateTime fechaVoto
    }
    class EstadoReproduccion {
        -Long idSala
        -EstadoReproductor estadoReproductor
        -Integer posicionMs
        -LocalDateTime marcaTiempoServidor
    }
    Sala "0..*" --> "1" Usuario : creador
    ParticipanteSala "0..*" --> "1" Sala : sala
    ParticipanteSala "0..*" --> "1" Usuario : usuario
    EntradaCola "0..*" --> "1" Sala : sala
    EntradaCola "0..*" --> "1" CancionReferencia : cancion
    EntradaCola "0..*" --> "0..1" Usuario : anadidoPor
    VotoCola "0..*" --> "1" EntradaCola : entrada
    VotoCola "0..*" --> "1" Usuario : usuario
    EstadoReproduccion "0..1" --> "1" Sala : sala
    EstadoReproduccion "0..1" --> "0..1" EntradaCola : entradaActual
```

| Enumeración Java | Valores |
|---|---|
| Privacidad | PUBLICA, PRIVADA |
| Proveedor | YOUTUBE, SOUNDCLOUD |
| EstadoEntrada | PENDIENTE, REPRODUCIENDO, REPRODUCIDA |
| EstadoReproductor | PAUSADO, REPRODUCIENDO, DETENIDO |

La duración se representa mediante Long para admitir el rango completo de INT UNSIGNED. La asociación con la entrada actual refleja la cardinalidad lógica del dominio, cuya validación corresponde al servicio.