-- =====================================================
-- ShareBeat - Creación de la base de datos
-- MySQL 8.4 LTS
-- =====================================================

SET NAMES utf8mb4;
SET time_zone = '+00:00';

-- =====================================================
-- 1. Eliminación de tablas
-- Orden inverso de dependencias
-- =====================================================

DROP TABLE IF EXISTS votos_cola;
DROP TABLE IF EXISTS estado_reproduccion;
DROP TABLE IF EXISTS entradas_cola;
DROP TABLE IF EXISTS participantes_sala;
DROP TABLE IF EXISTS salas;
DROP TABLE IF EXISTS canciones_referencia;
DROP TABLE IF EXISTS usuarios;

-- =====================================================
-- 2. Creación de tablas
-- =====================================================

-- USUARIOS

CREATE TABLE usuarios (
    id_usuario BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    email VARCHAR(255) NOT NULL,
    nombre_usuario VARCHAR(80) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    fecha_creacion DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),
    fecha_actualizacion DATETIME(6) DEFAULT NULL
        ON UPDATE CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_usuarios
        PRIMARY KEY (id_usuario),

    CONSTRAINT uq_usuarios_email
        UNIQUE (email),

    CONSTRAINT chk_usuarios_email_non_empty
        CHECK (CHAR_LENGTH(TRIM(email)) > 0),

    CONSTRAINT chk_usuarios_nombre_non_empty
        CHECK (CHAR_LENGTH(TRIM(nombre_usuario)) >= 2)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- SALAS

CREATE TABLE salas (
    id_sala BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_creador BIGINT UNSIGNED NOT NULL,
    codigo_invitacion VARCHAR(64) NOT NULL,
    nombre VARCHAR(120) NOT NULL,
    privacidad ENUM('PUBLICA', 'PRIVADA')
        NOT NULL DEFAULT 'PUBLICA',
    fecha_creacion DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_salas
        PRIMARY KEY (id_sala),

    CONSTRAINT uq_salas_codigo
        UNIQUE (codigo_invitacion),

    CONSTRAINT chk_salas_nombre_non_empty
        CHECK (CHAR_LENGTH(TRIM(nombre)) >= 1),

    CONSTRAINT fk_salas_creador
        FOREIGN KEY (id_creador)
        REFERENCES usuarios (id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- PARTICIPANTES DE SALA

CREATE TABLE participantes_sala (
    id_participacion BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_sala BIGINT UNSIGNED NOT NULL,
    id_usuario BIGINT UNSIGNED NOT NULL,
    conectado TINYINT(1) NOT NULL DEFAULT 0,
    fecha_union DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_participantes_sala
        PRIMARY KEY (id_participacion),

    CONSTRAINT uq_participantes_sala_usuario
        UNIQUE (id_sala, id_usuario),

    CONSTRAINT chk_participantes_conectado
        CHECK (conectado IN (0, 1)),

    CONSTRAINT fk_participantes_sala
        FOREIGN KEY (id_sala)
        REFERENCES salas (id_sala)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_participantes_usuario
        FOREIGN KEY (id_usuario)
        REFERENCES usuarios (id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- CANCIONES DE REFERENCIA

CREATE TABLE canciones_referencia (
    id_cancion BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    proveedor ENUM('YOUTUBE', 'SOUNDCLOUD') NOT NULL,
    id_externo VARCHAR(128) COLLATE utf8mb4_bin NOT NULL,
    titulo VARCHAR(255) NOT NULL,
    artista_o_canal VARCHAR(255) DEFAULT NULL,
    duracion_segundos INT UNSIGNED DEFAULT NULL,
    url_origen VARCHAR(500) NOT NULL,
    url_miniatura VARCHAR(500) DEFAULT NULL,
    fecha_registro DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_canciones_referencia
        PRIMARY KEY (id_cancion),

    CONSTRAINT uq_canciones_proveedor_externo
        UNIQUE (proveedor, id_externo),

    CONSTRAINT chk_canciones_titulo_non_empty
        CHECK (CHAR_LENGTH(TRIM(titulo)) > 0),

    CONSTRAINT chk_canciones_url_non_empty
        CHECK (CHAR_LENGTH(TRIM(url_origen)) > 0)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ENTRADAS DE COLA

CREATE TABLE entradas_cola (
    id_entrada BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_sala BIGINT UNSIGNED NOT NULL,
    id_cancion BIGINT UNSIGNED NOT NULL,
    id_anadido_por BIGINT UNSIGNED DEFAULT NULL,
    orden_cola INT NOT NULL,
    estado_entrada ENUM(
        'PENDIENTE',
        'REPRODUCIENDO',
        'REPRODUCIDA'
    ) NOT NULL DEFAULT 'PENDIENTE',
    fecha_anadida DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_entradas_cola
        PRIMARY KEY (id_entrada),

    CONSTRAINT chk_entradas_orden
        CHECK (orden_cola >= 1),

    CONSTRAINT fk_entradas_sala
        FOREIGN KEY (id_sala)
        REFERENCES salas (id_sala)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_entradas_cancion
        FOREIGN KEY (id_cancion)
        REFERENCES canciones_referencia (id_cancion)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT fk_entradas_usuario
        FOREIGN KEY (id_anadido_por)
        REFERENCES usuarios (id_usuario)
        ON DELETE SET NULL
        ON UPDATE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- VOTOS DE LA COLA

CREATE TABLE votos_cola (
    id_voto BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_entrada BIGINT UNSIGNED NOT NULL,
    id_usuario BIGINT UNSIGNED NOT NULL,
    fecha_voto DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_votos_cola
        PRIMARY KEY (id_voto),

    CONSTRAINT uq_votos_entrada_usuario
        UNIQUE (id_entrada, id_usuario),

    CONSTRAINT fk_votos_entrada
        FOREIGN KEY (id_entrada)
        REFERENCES entradas_cola (id_entrada)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_votos_usuario
        FOREIGN KEY (id_usuario)
        REFERENCES usuarios (id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ESTADO DE REPRODUCCIÓN

CREATE TABLE estado_reproduccion (
    id_sala BIGINT UNSIGNED NOT NULL,
    id_entrada_actual BIGINT UNSIGNED DEFAULT NULL,
    estado_reproductor ENUM(
        'PAUSADO',
        'REPRODUCIENDO',
        'DETENIDO'
    ) NOT NULL DEFAULT 'DETENIDO',
    posicion_ms INT NOT NULL DEFAULT 0,
    marca_tiempo_servidor DATETIME(6) NOT NULL
        DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_estado_reproduccion
        PRIMARY KEY (id_sala),

    CONSTRAINT chk_estado_posicion
        CHECK (posicion_ms >= 0),

    CONSTRAINT fk_estado_sala
        FOREIGN KEY (id_sala)
        REFERENCES salas (id_sala)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT fk_estado_entrada_actual
        FOREIGN KEY (id_entrada_actual)
        REFERENCES entradas_cola (id_entrada)
        ON DELETE SET NULL
        ON UPDATE CASCADE

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- =====================================================
-- 3. Creación de índices
-- =====================================================

-- Salas

CREATE INDEX idx_salas_creador
    ON salas (id_creador);

CREATE INDEX idx_salas_privacidad
    ON salas (privacidad);

-- Participantes

CREATE INDEX idx_participantes_sala_conectado
    ON participantes_sala (id_sala, conectado);

CREATE INDEX idx_participantes_usuario
    ON participantes_sala (id_usuario);

-- Canciones

CREATE INDEX idx_canciones_titulo
    ON canciones_referencia (titulo);

-- Entradas de cola

CREATE INDEX idx_entradas_sala_estado_orden
    ON entradas_cola (id_sala, estado_entrada, orden_cola);

CREATE INDEX idx_entradas_cancion
    ON entradas_cola (id_cancion);

CREATE INDEX idx_entradas_anadido_por
    ON entradas_cola (id_anadido_por);

-- Votos

CREATE INDEX idx_votos_usuario
    ON votos_cola (id_usuario);

-- Estado de reproducción

CREATE INDEX idx_estado_entrada_actual
    ON estado_reproduccion (id_entrada_actual);