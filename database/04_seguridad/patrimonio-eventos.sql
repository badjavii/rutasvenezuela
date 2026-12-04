-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de patrimonio eventos.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- HU-24. Solo el rol de administrador ejecuta estas rutinas.
REVOKE ALL ON PROCEDURE sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, VARCHAR, DATE) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, VARCHAR, DATE) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
