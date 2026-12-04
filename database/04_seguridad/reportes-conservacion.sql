-- ==========================================
-- 04_seguridad/reportes-conservacion.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

GRANT EXECUTE ON FUNCTION fn_reporte_conservacion(VARCHAR,VARCHAR) TO rol_ente;
