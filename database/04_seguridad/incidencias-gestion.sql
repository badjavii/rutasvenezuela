-- ==========================================
-- 04_seguridad/incidencias-gestion.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

GRANT EXECUTE ON PROCEDURE sp_reportar_incidencia(TIMESTAMP,DATE,VARCHAR,TEXT,JSONB,JSONB) TO rol_visitante,rol_guia,rol_funcionario;
GRANT EXECUTE ON FUNCTION fn_consultar_incidencias() TO rol_funcionario;
GRANT EXECUTE ON PROCEDURE sp_verificar_incidencia(INTEGER,BOOLEAN,VARCHAR),sp_prorrogar_incidencia(INTEGER,DATE,TEXT),sp_cerrar_incidencia(INTEGER) TO rol_funcionario;
