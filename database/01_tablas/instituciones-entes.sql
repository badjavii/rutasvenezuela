-- ============================================================
/**
 * @file database/01_tablas/instituciones-entes.sql
 * @author Javier Otero
 * @brief Entes públicos, cuentas y competencia territorial.
 * @spec SDD-TP-03
 *
 * @tables
 * 1. ente_publico
 * 2. cuenta_ente_publico
 * 3. competencia
 *
 * @note Las claves foráneas se incorporan en la fase 02.
 * Las comprobaciones entre relaciones se completan en la fase 03.
 * Los privilegios se definen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions para los objetos compartidos
 * y de extensiones.
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Identifica a la institución y su nivel territorial.
 * @restriction RR-12, RR-16, RR-17, RR-82
 *
 * @details RIF natural; denominación obligatoria y única. CHECK del nivel territorial.
 * Cuenta, competencia mínima y alcance según nivel se verifican aparte.
 */
CREATE TABLE ente_publico (
    rif_institucional VARCHAR(30) NOT NULL,
    denominacion VARCHAR(100) NOT NULL,
    nivel_territorial VARCHAR(30) NOT NULL,
    funcionario_enlace VARCHAR(100) NOT NULL,
    decreto_adscripcion VARCHAR(100) NOT NULL,

    CONSTRAINT pk_ente_publico PRIMARY KEY (rif_institucional),
    -- RR-12: Denominación oficial única.
    CONSTRAINT uq_ente_publico_denominacion UNIQUE (denominacion),
    -- RR-82: Dominio de niveles territoriales.
    CONSTRAINT ck_ente_publico_nivel CHECK (nivel_territorial IN ('nacional', 'estadal', 'municipal'))
);

/**
 * @brief Asocia la cuenta lógica con el actor ente publico.
 * @restriction RR-4, RR-17, RR-61
 *
 * @details PK por ente; cuenta obligatoria y única en esta relación. Participación total y
 * exclusividad global se verifican aparte.
 */
CREATE TABLE cuenta_ente_publico (
    rif_institucional VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_cuenta_ente_publico PRIMARY KEY (rif_institucional),
    CONSTRAINT uq_cuenta_ente_publico_cuenta UNIQUE (id_cuenta)
);

/**
 * @brief Vincula la institución con sus municipios de competencia.
 * @restriction RR-16, RR-82
 *
 * @details PK por ente y municipio; permite varios municipios sin duplicados. Competencia
 * mínima y alcance según nivel requieren otras comprobaciones.
 *
 * @security Sustenta RLS selectivo de incidencias y RP-1.
 */
CREATE TABLE competencia (
    rif_institucional VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,

    CONSTRAINT pk_competencia PRIMARY KEY (rif_institucional, nombre_estado, nombre_municipio)
);
