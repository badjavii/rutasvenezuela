-- ============================================================
/**
 * @file database/01_tablas/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Relaciones y restricciones de patrimonio anclajes 3d.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- ==========================================
-- 01_tablas/patrimonio-anclajes-3d.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: punto_geoespacial, punto_hipervinculo, recurso_3d, proyecta
-- Spec: specs/territory-heritage/patrimonio-anclajes-3d/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Tabla "punto_geoespacial"
-- ------------------------------------------------------------
/**
 * @brief Punto de anclaje con posición y parámetros de visualización.
 */
CREATE TABLE punto_geoespacial (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    altitud_respecto_suelo NUMERIC(10,2) NOT NULL,
    azimut NUMERIC(10,2) NOT NULL,
    inclinacion NUMERIC(10,2) NOT NULL,
    rotacion NUMERIC(10,2) NOT NULL,
    radio_activacion NUMERIC(10,2) NOT NULL,
    escala_visualizacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_punto_geoespacial PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo),
    -- RR-78
    CONSTRAINT ck_punto_geoespacial_latitud CHECK (latitud BETWEEN -90 AND 90),
    -- RR-78
    CONSTRAINT ck_punto_geoespacial_longitud CHECK (longitud BETWEEN -180 AND 180),
    -- RR-80
    CONSTRAINT ck_punto_geoespacial_parametros CHECK (radio_activacion > 0 AND escala_visualizacion > 0 AND altitud_respecto_suelo >= 0 AND azimut >= 0 AND azimut < 360 AND rotacion >= 0 AND rotacion < 360 AND inclinacion BETWEEN -90 AND 90)
);

-- Tabla "punto_hipervinculo"
-- ------------------------------------------------------------
/**
 * @brief Hipervínculo del punto geoespacial.
 */
CREATE TABLE punto_hipervinculo (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    altitud_respecto_suelo NUMERIC(10,2) NOT NULL,
    hipervinculo TEXT NOT NULL,

    CONSTRAINT pk_punto_hipervinculo PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo, hipervinculo)
);

-- El código del recurso lo proporciona el administrador y puede cambiarlo según HU de recursos.
-- INTEGER sin IDENTITY: excepción propuesta a la convención vigente, pendiente de ratificación.
-- Tabla "recurso_3d"
-- ------------------------------------------------------------
/**
 * @brief Metadatos de un recurso tridimensional reutilizable.
 */
CREATE TABLE recurso_3d (
    id_recurso INTEGER NOT NULL,
    formato VARCHAR(100) NOT NULL,
    version VARCHAR(100) NOT NULL,
    tamano_mb NUMERIC(10,2) NOT NULL,
    ruta_almacenamiento TEXT NOT NULL,
    descripcion TEXT NOT NULL,

    CONSTRAINT pk_recurso_3d PRIMARY KEY (id_recurso),
    -- RR-81
    CONSTRAINT ck_recurso_3d_tamano CHECK (tamano_mb > 0)
);

-- RR-3: exactamente un recurso por punto; la participación mínima RR-15 se verifica por trigger.
-- Tabla "proyecta"
-- ------------------------------------------------------------
/**
 * @brief Vincula un punto geoespacial con el recurso proyectado.
 */
CREATE TABLE proyecta (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    altitud_respecto_suelo NUMERIC(10,2) NOT NULL,
    id_recurso INTEGER NOT NULL,

    CONSTRAINT pk_proyecta PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
);

