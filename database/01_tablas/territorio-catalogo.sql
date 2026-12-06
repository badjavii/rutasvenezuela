-- ============================================================
/**
 * @file database/01_tablas/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Catálogo jerárquico de estados, municipios y parroquias.
 * @spec SDD-TP-07
 *
 * @tables
 * 1. estado
 * 2. municipio
 * 3. parroquia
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
 * @brief Entidad federal que agrupa municipios.
 *
 * @details Clave natural por nombre (HU-12.1, capítulo 6.1); referencia raíz de la
 * jerarquía territorial.
 */
CREATE TABLE estado (
    nombre_estado VARCHAR(100) NOT NULL,

    CONSTRAINT pk_estado PRIMARY KEY (nombre_estado)
);

/**
 * @brief División territorial identificada por estado y nombre.
 *
 * @details Clave compuesta por estado y municipio (HU-33.1); permite nombres iguales en
 * estados distintos. La FK al estado se agrega en fase 02.
 */
CREATE TABLE municipio (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,

    CONSTRAINT pk_municipio PRIMARY KEY (nombre_estado, nombre_municipio)
);

/**
 * @brief División de un municipio identificada por su clave territorial completa.
 *
 * @details Clave compuesta por estado, municipio y parroquia (HU-34.1); permite nombres
 * iguales en municipios distintos. La FK al municipio se agrega en fase 02.
 */
CREATE TABLE parroquia (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,

    CONSTRAINT pk_parroquia PRIMARY KEY (
        nombre_estado, nombre_municipio, nombre_parroquia
    )
);
