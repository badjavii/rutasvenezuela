-- ============================================================
/**
 * @file database/04_seguridad/instituciones-entes.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de instituciones entes.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- HU-31. Solo el administrador accede al contrato de operaciones.
REVOKE ALL ON FUNCTION fn_hash_contrasena_ente(TEXT),fn_reemplazar_competencias(VARCHAR,JSONB) FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) TO rol_administrador;
