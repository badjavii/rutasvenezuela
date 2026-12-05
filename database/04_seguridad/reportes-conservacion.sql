-- ============================================================
/**
 * @file database/04_seguridad/reportes-conservacion.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de reportes conservacion.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/reportes-conservacion.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- Autorizar rol_ente para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_reporte_conservacion(VARCHAR,VARCHAR) TO rol_ente;

-- Filtros territoriales de RP-1, limitados al ente actual.
GRANT EXECUTE ON FUNCTION fn_consultar_territorio_conservacion() TO rol_ente;
