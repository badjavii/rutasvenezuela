-- ==========================================
-- 01_tablas/evaluaciones-publicacion.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: evaluacion_experiencia, respaldada_por, evalua_hito, evalua_ruta
-- Spec: specs/territory-heritage/evaluaciones-publicacion/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Tabla "evaluacion_experiencia"
CREATE TABLE evaluacion_experiencia (
    codigo_resena VARCHAR(30) NOT NULL,
    calificacion INTEGER NOT NULL,
    indice_seguridad INTEGER NOT NULL,
    opinion_textual TEXT NOT NULL,
    fecha_emision DATE NOT NULL,
    recorrido_verificado BOOLEAN NOT NULL,

    CONSTRAINT pk_evaluacion_experiencia PRIMARY KEY (codigo_resena),
    -- RR-94
    CONSTRAINT ck_evaluacion_experiencia_calificacion CHECK (calificacion BETWEEN 1 AND 5 AND indice_seguridad BETWEEN 1 AND 5)
);

-- RR-9.
-- Tabla "respaldada_por"
CREATE TABLE respaldada_por (
    codigo_resena VARCHAR(30) NOT NULL,
    id_recorrido INTEGER NOT NULL,

    CONSTRAINT pk_respaldada_por PRIMARY KEY (codigo_resena)
);

-- RR-10.
-- Tabla "evalua_hito"
CREATE TABLE evalua_hito (
    codigo_resena VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,

    CONSTRAINT pk_evalua_hito PRIMARY KEY (codigo_resena)
);

-- RR-11.
-- Tabla "evalua_ruta"
CREATE TABLE evalua_ruta (
    codigo_resena VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,

    CONSTRAINT pk_evalua_ruta PRIMARY KEY (codigo_resena)
);

