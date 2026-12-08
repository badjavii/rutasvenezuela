-- ============================================================
/**
 * @file database/01_tablas/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Eventos culturales asociados a hitos patrimoniales.
 * @spec SDD-TP-05
 *
 * @tables
 * 1. evento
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
 * @brief Evento cultural identificado por hito, nombre y fecha.
 *
 * @details Clave natural por hito, nombre y fecha de inicio (capítulo 6.1); permite repetir
 * el nombre en otras fechas o hitos.
 */
CREATE TABLE evento (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    nombre_evento VARCHAR(100) NOT NULL,
    fecha_inicio DATE NOT NULL,

    CONSTRAINT pk_evento PRIMARY KEY (
        nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, nombre_evento, fecha_inicio
    )
);
