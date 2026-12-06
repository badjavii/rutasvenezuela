-- ============================================================
/**
 * @file database/04_seguridad/reportes-seguridad-rutas.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de reportes seguridad rutas.
 * @spec SDD-TP-09
 * @role rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/reportes-seguridad-rutas.sql
-- Responsable: Javier Otero

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la invocación de fn_seguridad_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_seguridad_ruta
 */
GRANT EXECUTE ON FUNCTION fn_seguridad_ruta(VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;
