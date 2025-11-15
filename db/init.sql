CREATE DATABASE IF NOT EXISTS testdb;
USE testdb;

CREATE TABLE IF NOT EXISTS integrantes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(255)
);

INSERT INTO integrantes (nombre) VALUES ('Luis Riquelme');

INSERT INTO integrantes (nombre) VALUES ('Martin Infante');
