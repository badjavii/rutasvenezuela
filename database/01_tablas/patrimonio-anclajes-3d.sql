-- ============================================================
/**
 * @file database/01_tablas/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Anclajes geoespaciales, hipervínculos y recursos tridimensionales.
 * @spec SDD-TP-04
 *
 * @tables
 * 1. punto_geoespacial
 * 2. punto_hipervinculo
 * 3. recurso_3d
 * 4. proyecta
 *
 * @note Las claves foráneas se incorporan en la fase 02.
 * Las comprobaciones entre relaciones se completan en la fase 03.
 * Los privilegios se definen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions para los objetos
 * compartidos y de extensiones.
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Punto de anclaje con posición y parámetros de visualización.
 * @restriction RR-15, RR-78, RR-80
 *
 * @details Clave compuesta por hito y posición. Los CHECK delimitan latitud, longitud,
 * altitud, ángulos, radio y escala; proyectar un recurso requiere otra relación.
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
    -- RR-78: Latitud en [-90, 90].
    CONSTRAINT ck_punto_geoespacial_latitud CHECK (latitud BETWEEN -90 AND 90),
    -- RR-78: Longitud en [-180, 180].
    CONSTRAINT ck_punto_geoespacial_longitud CHECK (longitud BETWEEN -180 AND 180),
    -- RR-80: Radio y escala positivos; altitud no negativa; ángulos en rangos aprobados.
    CONSTRAINT ck_punto_geoespacial_parametros CHECK (radio_activacion > 0 AND escala_visualizacion > 0 AND altitud_respecto_suelo >= 0 AND azimut >= 0 AND azimut < 360 AND rotacion >= 0 AND rotacion < 360 AND inclinacion BETWEEN -90 AND 90)
);

/**
 * @brief Hipervínculo del punto geoespacial.
 *
 * @details Normaliza los hipervínculos del anclaje; la clave incluye la posición, el hito y
 * el enlace, evitando duplicar un enlace para un mismo punto.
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

/**
 * @brief Metadatos de un recurso tridimensional reutilizable.
 * @restriction RR-81
 *
 * @details Identificador proporcionado por el administrador (sin IDENTITY); excepción a la
 * convención pendiente de ratificación según el comentario original. El CHECK exige tamaño
 * positivo.
 */
CREATE TABLE recurso_3d (
    id_recurso INTEGER NOT NULL,
    formato VARCHAR(100) NOT NULL,
    version VARCHAR(100) NOT NULL,
    tamano_mb NUMERIC(10,2) NOT NULL,
    ruta_almacenamiento TEXT NOT NULL,
    descripcion TEXT NOT NULL,

    CONSTRAINT pk_recurso_3d PRIMARY KEY (id_recurso),
    -- RR-81: Tamaño positivo.
    CONSTRAINT ck_recurso_3d_tamano CHECK (tamano_mb > 0)
);

/**
 * @brief Vincula un punto geoespacial con el recurso proyectado.
 * @restriction RR-3, RR-15
 *
 * @details La PK limita a un recurso por punto; el identificador es obligatorio. La
 * participación mínima se verifica mediante trigger.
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
