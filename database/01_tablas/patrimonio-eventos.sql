-- ============================================================
/**
 * @file database/01_tablas/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Relaciones y restricciones de patrimonio eventos.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- ==========================================
-- 01_tablas/patrimonio-eventos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: evento
-- Spec: specs/territory-heritage/patrimonio-eventos/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Capítulo 6.1: identidad de evento dentro de un hito por nombre y fecha.
-- Tabla "evento"
-- ------------------------------------------------------------
/**
 * @brief Evento cultural identificado por hito, nombre y fecha.
 */
CREATE TABLE evento (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    nombre_evento VARCHAR(100) NOT NULL,
    fecha_inicio DATE NOT NULL,

    CONSTRAINT pk_evento PRIMARY KEY (
        nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, nombre_evento, fecha_inicio
    )
);
