CREATE TABLE IF NOT EXISTS system_status (
    id BIGINT NOT NULL PRIMARY KEY,
    message VARCHAR(255) NOT NULL
);

INSERT INTO system_status (id, message)
VALUES (1, 'Conexión con MySQL operativa')
ON DUPLICATE KEY UPDATE message = 'Conexión con MySQL operativa';