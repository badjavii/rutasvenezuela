-- HU-31. Solo el administrador accede al contrato de operaciones.
REVOKE ALL ON FUNCTION fn_hash_contrasena_ente(TEXT),fn_reemplazar_competencias(VARCHAR,JSONB) FROM PUBLIC;
REVOKE ALL ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) TO rol_administrador;
GRANT EXECUTE ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) TO rol_administrador;
