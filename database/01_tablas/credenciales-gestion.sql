-- ============================================================
/**
 * @file database/01_tablas/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Relaciones y restricciones de credenciales gestion.
 * @note Plantilla pendiente; no constituye implementación.
 */
-- ============================================================

-- 01_tablas/credenciales-gestion.sql · Responsable: Valeria Loreto
-- Tablas: credencial_digital, adquiere, ampara, reserva_hito, reserva_comercio, valida
-- Spec: specs/actors-commerce/credenciales-gestion/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

CREATE TABLE credencial_digital (
    codigo_credencial varchar(30) CONSTRAINT pk_credencial_digital PRIMARY KEY,
    fecha_hora_programada timestamp NOT NULL,
    monto_abonado numeric(12,2) NOT NULL,
    cantidad_beneficiarios integer NOT NULL,
    estado_credencial varchar(30) NOT NULL,
    -- RR-127
    CONSTRAINT ck_credencial_monto CHECK (monto_abonado >= 0 AND monto_abonado <> 'NaN'::numeric),
    CONSTRAINT ck_credencial_beneficiarios CHECK (cantidad_beneficiarios >= 1),
    CONSTRAINT ck_credencial_estado CHECK (estado_credencial IN ('emitido','canjeado','cancelado','vencido'))
);

-- RR-55
CREATE TABLE adquiere (
    codigo_credencial varchar(30) CONSTRAINT pk_adquiere PRIMARY KEY,
    cedula_pasaporte varchar(30) NOT NULL
);

-- RR-56
CREATE TABLE ampara (
    codigo_credencial varchar(30) CONSTRAINT pk_ampara PRIMARY KEY,
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL
);
CREATE INDEX ix_ampara_experiencia ON ampara (titulo, fecha_activacion);

-- RR-57, RR-58 y RR-59
CREATE TABLE reserva_hito (
    codigo_credencial varchar(30) CONSTRAINT pk_reserva_hito PRIMARY KEY,
    nombre_estado varchar(100) NOT NULL, nombre_municipio varchar(100) NOT NULL,
    nombre_parroquia varchar(100) NOT NULL, nombre_hito varchar(100) NOT NULL
);
CREATE TABLE reserva_comercio (
    codigo_credencial varchar(30) CONSTRAINT pk_reserva_comercio PRIMARY KEY,
    rif_juridico varchar(30) NOT NULL
);
CREATE TABLE valida (
    codigo_credencial varchar(30) CONSTRAINT pk_valida PRIMARY KEY,
    id_cuenta integer NOT NULL
);
CREATE INDEX ix_adquiere_visitante ON adquiere (cedula_pasaporte);
