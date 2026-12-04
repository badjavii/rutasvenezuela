-- ============================================================
/**
 * @file database/01_tablas/actores-comercios.sql
 * @author Valeria Loreto
 * @brief Relaciones y restricciones de actores comercios.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- 01_tablas/actores-comercios.sql · Responsable: Valeria Loreto
-- Tablas: comercio, cuenta_comercio, ubicado, disponible
-- Spec: specs/actors-commerce/actores-comercios/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------------------------
/**
 * @brief Identificación y atributos del comercio.
 */
CREATE TABLE comercio (
    rif_juridico VARCHAR(30) NOT NULL,
    -- RR-60
    razon_social VARCHAR(100) NOT NULL,
    categoria_comercial VARCHAR(30) NOT NULL,
    aforo INTEGER NOT NULL,
    permiso_sanitario VARCHAR(100) NOT NULL,
    cuenta_bancaria VARCHAR(30) NOT NULL,

    CONSTRAINT pk_comercio PRIMARY KEY (rif_juridico),
    -- RR-60
    CONSTRAINT uq_comercio_razon_social UNIQUE (razon_social),
    -- RR-121
    CONSTRAINT ck_comercio_categoria CHECK (
        categoria_comercial IN ('gastronómico', 'sanitario', 'alquiler de equipos')
    ),
    -- RR-121
    CONSTRAINT ck_comercio_aforo CHECK (aforo > 0)
);

-- RR-47
-- ------------------------------------------------------------
/**
 * @brief Asocia la cuenta lógica con el actor comercio.
 */
CREATE TABLE cuenta_comercio (
    rif_juridico VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_cuenta_comercio PRIMARY KEY (rif_juridico),
    CONSTRAINT uq_cuenta_comercio_cuenta UNIQUE (id_cuenta)
);

-- RR-48
-- ------------------------------------------------------------
/**
 * @brief Ubicación asociada al comercio.
 */
CREATE TABLE ubicado (
    rif_juridico VARCHAR(30) NOT NULL,
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_ubicado PRIMARY KEY (rif_juridico)
);

-- ------------------------------------------------------------
/**
 * @brief Horarios de disponibilidad del comercio.
 */
CREATE TABLE disponible (
    rif_juridico VARCHAR(30) NOT NULL,
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_disponible PRIMARY KEY (rif_juridico, dia_semana, hora_apertura, hora_cierre)
);
