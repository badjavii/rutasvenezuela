-- ============================================================
/**
 * @file database/01_tablas/instituciones-entes.sql
 * @author Javier Otero
 * @brief Relaciones y restricciones de instituciones entes.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- ==========================================
-- 01_tablas/instituciones-entes.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: ente_publico, cuenta_ente_publico, competencia
-- Spec: specs/territory-heritage/instituciones-entes/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Tabla "ente_publico"
-- ------------------------------------------------------------
/**
 * @brief Identifica a la institución y su nivel territorial.
 */
CREATE TABLE ente_publico (
    rif_institucional VARCHAR(30) NOT NULL,
    denominacion VARCHAR(100) NOT NULL,
    nivel_territorial VARCHAR(30) NOT NULL,
    funcionario_enlace VARCHAR(100) NOT NULL,
    decreto_adscripcion VARCHAR(100) NOT NULL,

    CONSTRAINT pk_ente_publico PRIMARY KEY (rif_institucional),
    -- RR-12
    CONSTRAINT uq_ente_publico_denominacion UNIQUE (denominacion),
    -- RR-82
    CONSTRAINT ck_ente_publico_nivel CHECK (nivel_territorial IN ('nacional', 'estadal', 'municipal'))
);

-- RR-4: una cuenta por ente y una cuenta no se comparte entre entes.
-- Tabla "cuenta_ente_publico"
-- ------------------------------------------------------------
/**
 * @brief Asocia la cuenta lógica con el actor ente publico.
 */
CREATE TABLE cuenta_ente_publico (
    rif_institucional VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_cuenta_ente_publico PRIMARY KEY (rif_institucional),
    CONSTRAINT uq_cuenta_ente_publico_cuenta UNIQUE (id_cuenta)
);

-- Tabla "competencia"
-- ------------------------------------------------------------
/**
 * @brief Vincula la institución con sus municipios de competencia.
 */
CREATE TABLE competencia (
    rif_institucional VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,

    CONSTRAINT pk_competencia PRIMARY KEY (rif_institucional, nombre_estado, nombre_municipio)
);

