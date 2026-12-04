-- ==========================================
-- 04_seguridad/reportes-seguridad-rutas.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

GRANT EXECUTE ON FUNCTION fn_seguridad_ruta(VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;
