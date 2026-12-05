-- ============================================================
/**
 * @file database/01_tablas/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Relaciones y restricciones de patrimonio hitos.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- ==========================================
-- 01_tablas/patrimonio-hitos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: hito, categoria, clasifica, ubicacion_geografica, registra, horario, abre, se_ubica_en
-- Spec: specs/territory-heritage/patrimonio-hitos/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Hito: clave natural, altura dentro de estructura opcional (cap. 6.1).
-- Tabla "hito"
-- ------------------------------------------------------------
/**
 * @brief Hito patrimonial dentro de una parroquia, con descripción y estado.
 */
CREATE TABLE hito (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    descripcion TEXT NOT NULL,
    libre_acceso BOOLEAN NOT NULL,
    estado_operativo VARCHAR(30) NOT NULL,
    altura_dentro_estructura NUMERIC(10,2),

    CONSTRAINT pk_hito PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
    -- RR-74
    CONSTRAINT ck_hito_estado CHECK (
        estado_operativo IN ('disponible', 'en restauración', 'clausurado temporalmente', 'cerrado permanentemente')
    )
);

-- Tabla "categoria"
-- ------------------------------------------------------------
/**
 * @brief Catálogo de categorías patrimoniales.
 */
CREATE TABLE categoria (
    denominacion VARCHAR(100) NOT NULL,

    CONSTRAINT pk_categoria PRIMARY KEY (denominacion)
);

-- Tabla "clasifica"
-- ------------------------------------------------------------
/**
 * @brief Asocia hitos y categorías.
 */
CREATE TABLE clasifica (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    denominacion VARCHAR(100) NOT NULL,

    CONSTRAINT pk_clasifica PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, denominacion)
);

-- Catálogo compartido: diferentes hitos o paradas pueden compartir coordenadas.
-- Tabla "ubicacion_geografica"
-- ------------------------------------------------------------
/**
 * @brief Catálogo reutilizable de coordenadas y elevación.
 */
CREATE TABLE ubicacion_geografica (
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_ubicacion_geografica PRIMARY KEY (latitud, longitud, elevacion),
    -- RR-78
    CONSTRAINT ck_ubicacion_geografica_latitud CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_ubicacion_geografica_longitud CHECK (longitud BETWEEN -180 AND 180)
);

-- Tabla "registra"
-- ------------------------------------------------------------
/**
 * @brief Vincula el hito con su ubicación.
 */
CREATE TABLE registra (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    -- RR-1
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_registra PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
);

-- Catálogo compartido con FUNCIONA de movilidad-paradas.
-- Tabla "horario"
-- ------------------------------------------------------------
/**
 * @brief Catálogo reutilizable de intervalos semanales.
 */
CREATE TABLE horario (
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_horario PRIMARY KEY (dia_semana, hora_apertura, hora_cierre),
    -- RR-76
    CONSTRAINT ck_horario_dia CHECK (dia_semana IN ('lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo')),
    CONSTRAINT ck_horario_intervalo CHECK (hora_cierre > hora_apertura)
);

-- Tabla "abre"
-- ------------------------------------------------------------
/**
 * @brief Asocia el horario de apertura con el hito.
 */
CREATE TABLE abre (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_abre PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, dia_semana, hora_apertura, hora_cierre)
);

-- Opcional: si el hito no tiene tramo no se crea una fila (HU-10.1).
-- Tabla "se_ubica_en"
-- ------------------------------------------------------------
/**
 * @brief Relaciona el hito con un tramo.
 */
CREATE TABLE se_ubica_en (
    estado_hito VARCHAR(100) NOT NULL,
    municipio_hito VARCHAR(100) NOT NULL,
    parroquia_hito VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    -- RR-2
    estado_tramo VARCHAR(100) NOT NULL,
    municipio_tramo VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    numero_tramo INTEGER NOT NULL,

    CONSTRAINT pk_se_ubica_en PRIMARY KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
);
