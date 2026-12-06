-- ============================================================
/**
 * @file database/04_seguridad/reportes-conservacion.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de reportes conservacion.
 * @spec SDD-TP-08
 * @role rol_ente
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/reportes-conservacion.sql
-- Responsable: Javier Otero

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la invocación de fn_reporte_conservacion a rol_ente.
 * @role rol_ente
 * @privilege EXECUTE
 * @details consultas institucionales según la competencia comprobada por la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note En fase RLS, rv_reader pasa a ser propietario de estas funciones; el actor no
 * adquiere membresía en rv_reader.
 * @see fn_reporte_conservacion
 */
GRANT EXECUTE ON FUNCTION fn_reporte_conservacion(VARCHAR,VARCHAR) TO rol_ente;

-- Filtros territoriales de RP-1, limitados al ente actual.
/**
 * @brief Autoriza la invocación de fn_consultar_territorio_conservacion a rol_ente.
 * @role rol_ente
 * @privilege EXECUTE
 * @details consultas institucionales según la competencia comprobada por la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note En fase RLS, rv_reader pasa a ser propietario de estas funciones; el actor no
 * adquiere membresía en rv_reader.
 * @see fn_consultar_territorio_conservacion
 */
GRANT EXECUTE ON FUNCTION fn_consultar_territorio_conservacion() TO rol_ente;
