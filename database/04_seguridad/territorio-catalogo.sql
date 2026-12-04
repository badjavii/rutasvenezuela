-- ============================================================
/**
 * @file database/04_seguridad/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de territorio catalogo.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- HU-12, HU-33 y HU-34. Solo el rol de administrador ejecuta las rutinas.
REVOKE ALL ON PROCEDURE sp_registrar_estado(VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_estado(VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_estado(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_estado(VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_estado(VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_estado(VARCHAR) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_estados() FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_estados() TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_registrar_municipio(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_municipio(VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_municipio(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_municipio(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_municipio(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_municipio(VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_municipios(VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_municipios(VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_registrar_parroquia(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_parroquia(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_parroquia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_parroquia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_parroquia(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_parroquia(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_parroquias(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_parroquias(VARCHAR, VARCHAR) TO rol_administrador;
