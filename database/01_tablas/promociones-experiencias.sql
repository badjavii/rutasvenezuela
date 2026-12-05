-- ============================================================
/**
 * @file database/01_tablas/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Relaciones y restricciones de promociones experiencias.
 * @note Plantilla pendiente; no constituye implementación.
 */
-- ============================================================

-- 01_tablas/promociones-experiencias.sql · Responsable: Valeria Loreto
-- Tablas: experiencia_turistica, promueve, dirige, transcurre, incluye, incluye_comercio
-- Spec: specs/actors-commerce/promociones-experiencias/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

CREATE TABLE experiencia_turistica (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    descripcion text NOT NULL,
    precio_total numeric(12,2) NOT NULL,
    cupo_maximo integer NOT NULL,
    porcentaje_descuento numeric(10,2) NOT NULL,
    fecha_vencimiento date NOT NULL,
    codigo_promocional varchar(30),
    CONSTRAINT pk_experiencia_turistica PRIMARY KEY (titulo, fecha_activacion),
    -- RR-122
    CONSTRAINT ck_experiencia_fechas CHECK (fecha_vencimiento > fecha_activacion),
    CONSTRAINT ck_experiencia_cupo CHECK (cupo_maximo >= 1),
    -- RR-123
    CONSTRAINT ck_experiencia_precio CHECK (precio_total > 0 AND precio_total <> 'NaN'::numeric),
    CONSTRAINT ck_experiencia_descuento CHECK (porcentaje_descuento BETWEEN 0 AND 100)
);

-- RR-52
CREATE TABLE promueve (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    rif_juridico varchar(30) NOT NULL,
    CONSTRAINT pk_promueve PRIMARY KEY (titulo, fecha_activacion)
);

-- RR-53
CREATE TABLE dirige (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    rtn varchar(30) NOT NULL,
    codigo_licencia varchar(30) NOT NULL,
    CONSTRAINT pk_dirige PRIMARY KEY (titulo, fecha_activacion)
);

-- RR-54
CREATE TABLE transcurre (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    nombre_estado varchar(100) NOT NULL,
    nombre_municipio varchar(100) NOT NULL,
    nombre_ruta varchar(100) NOT NULL,
    CONSTRAINT pk_transcurre PRIMARY KEY (titulo, fecha_activacion)
);

CREATE TABLE incluye (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    nombre_estado varchar(100) NOT NULL,
    nombre_municipio varchar(100) NOT NULL,
    nombre_parroquia varchar(100) NOT NULL,
    nombre_hito varchar(100) NOT NULL,
    CONSTRAINT pk_incluye PRIMARY KEY (titulo, fecha_activacion, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
);

CREATE TABLE incluye_comercio (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    rif_juridico varchar(30) NOT NULL,
    CONSTRAINT pk_incluye_comercio PRIMARY KEY (titulo, fecha_activacion, rif_juridico)
);
