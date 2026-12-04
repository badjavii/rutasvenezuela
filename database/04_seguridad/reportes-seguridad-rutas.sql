-- ============================================================
/**
 * @file database/04_seguridad/reportes-seguridad-rutas.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de reportes seguridad rutas.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/reportes-seguridad-rutas.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_seguridad_ruta(VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;
