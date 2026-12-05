-- ============================================================
/**
 * @file database/04_seguridad/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de incidencias gestion.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/incidencias-gestion.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- Autorizar rol_visitante,rol_guia,rol_funcionario para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_reportar_incidencia(TIMESTAMP,DATE,VARCHAR,TEXT,JSONB,JSONB) TO rol_visitante,rol_guia,rol_funcionario;
-- Autorizar rol_funcionario para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_incidencias() TO rol_funcionario;
-- Autorizar rol_funcionario para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_verificar_incidencia(INTEGER,BOOLEAN,VARCHAR),sp_prorrogar_incidencia(INTEGER,DATE,TEXT),sp_cerrar_incidencia(INTEGER) TO rol_funcionario;

-- Consultas protegidas para los formularios de reporte y gestión.
GRANT EXECUTE ON FUNCTION fn_consultar_objetivos_incidencia() TO rol_visitante,rol_guia,rol_funcionario;
GRANT EXECUTE ON FUNCTION fn_detalle_incidencias_gestion() TO rol_funcionario;
