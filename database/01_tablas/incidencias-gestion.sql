-- ============================================================
/**
 * @file database/01_tablas/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Relaciones y restricciones de incidencias gestion.
 * @note Las claves foráneas se incorporan en la fase 02.
 */
-- ============================================================

-- ==========================================
-- 01_tablas/incidencias-gestion.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: incidencia, genera, afecta_hito, afecta_tramo, verifica, prorroga, cierra
-- Spec: specs/territory-heritage/incidencias-gestion/spec.md (sección 5)
-- CREATE TABLE con clave primaria, NOT NULL, UNIQUE y CHECK simples, sin claves foráneas.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Tabla "incidencia"
-- ------------------------------------------------------------
/**
 * @brief Reporte, severidad, estado y plazos de resolución.
 */
CREATE TABLE incidencia (
    numero_reporte INTEGER GENERATED ALWAYS AS IDENTITY NOT NULL,
    fecha_hora_deteccion TIMESTAMP NOT NULL,
    nivel_severidad VARCHAR(30) NOT NULL,
    narrativa_evento TEXT NOT NULL,
    estado_operativo VARCHAR(30) NOT NULL,
    fecha_estimada_resolucion DATE NOT NULL,
    fecha_cierre DATE,

    CONSTRAINT pk_incidencia PRIMARY KEY (numero_reporte),
    -- RR-83
    CONSTRAINT ck_incidencia_severidad CHECK (nivel_severidad IN ('bajo', 'medio', 'crítico')),
    -- RR-83
    CONSTRAINT ck_incidencia_estado CHECK (estado_operativo IN ('preliminar', 'activa', 'descartada', 'vencida', 'resuelta')),
    -- RR-89 (fecha)
    CONSTRAINT ck_incidencia_cierre CHECK ((fecha_cierre IS NOT NULL) = (estado_operativo = 'resuelta')),
    -- RR-93 (fechas de calendario)
    CONSTRAINT ck_incidencia_fechas CHECK (fecha_estimada_resolucion >= fecha_hora_deteccion::date AND (fecha_cierre IS NULL OR fecha_cierre >= fecha_hora_deteccion::date))
);

-- RR-5.
-- Tabla "genera"
-- ------------------------------------------------------------
/**
 * @brief Identifica la cuenta generadora de la incidencia.
 */
CREATE TABLE genera (
    numero_reporte INTEGER NOT NULL,
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_genera PRIMARY KEY (numero_reporte)
);

-- RR-6: un hito por reporte, o una secuencia de tramos (RR-84).
-- Tabla "afecta_hito"
-- ------------------------------------------------------------
/**
 * @brief Identifica el hito afectado.
 */
CREATE TABLE afecta_hito (
    numero_reporte INTEGER NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,

    CONSTRAINT pk_afecta_hito PRIMARY KEY (numero_reporte)
);

-- Tabla "afecta_tramo"
-- ------------------------------------------------------------
/**
 * @brief Relaciona la incidencia con los tramos afectados.
 */
CREATE TABLE afecta_tramo (
    numero_reporte INTEGER NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    numero_tramo INTEGER NOT NULL,

    CONSTRAINT pk_afecta_tramo PRIMARY KEY (numero_reporte, nombre_estado, nombre_municipio, nombre_via, numero_tramo)
);

-- RR-7.
-- Tabla "verifica"
-- ------------------------------------------------------------
/**
 * @brief Identifica al funcionario que verifica una incidencia.
 */
CREATE TABLE verifica (
    numero_reporte INTEGER NOT NULL,
    cedula_funcionario VARCHAR(30) NOT NULL,

    CONSTRAINT pk_verifica PRIMARY KEY (numero_reporte)
);

-- Tabla "prorroga"
-- ------------------------------------------------------------
/**
 * @brief Registra extensiones justificadas del plazo.
 */
CREATE TABLE prorroga (
    numero_reporte INTEGER NOT NULL,
    nueva_fecha DATE NOT NULL,
    justificacion TEXT NOT NULL,

    CONSTRAINT pk_prorroga PRIMARY KEY (numero_reporte, nueva_fecha)
);

-- RR-8.
-- Tabla "cierra"
-- ------------------------------------------------------------
/**
 * @brief Identifica al funcionario responsable del cierre.
 */
CREATE TABLE cierra (
    numero_reporte INTEGER NOT NULL,
    cedula_funcionario VARCHAR(30) NOT NULL,

    CONSTRAINT pk_cierra PRIMARY KEY (numero_reporte)
);

