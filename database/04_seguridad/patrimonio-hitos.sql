-- ==========================================
-- 04_seguridad/patrimonio-hitos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Solo el administrador puede invocar estas operaciones públicas.
SET search_path TO rutasvzla, pg_catalog;

GRANT EXECUTE ON PROCEDURE sp_registrar_categoria(VARCHAR) TO rol_administrador;
GRANT EXECUTE ON PROCEDURE sp_modificar_categoria(VARCHAR,VARCHAR) TO rol_administrador;
GRANT EXECUTE ON PROCEDURE sp_eliminar_categoria(VARCHAR) TO rol_administrador;
GRANT EXECUTE ON PROCEDURE sp_registrar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,BOOLEAN,VARCHAR,NUMERIC,NUMERIC,NUMERIC,NUMERIC,VARCHAR[],JSONB,JSONB) TO rol_administrador;
GRANT EXECUTE ON PROCEDURE sp_modificar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,BOOLEAN,VARCHAR,NUMERIC,NUMERIC,NUMERIC,NUMERIC,VARCHAR[],JSONB,JSONB) TO rol_administrador;
GRANT EXECUTE ON PROCEDURE sp_eliminar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;
GRANT EXECUTE ON FUNCTION fn_consultar_categorias() TO rol_administrador;
GRANT EXECUTE ON FUNCTION fn_consultar_hitos() TO rol_administrador;
GRANT EXECUTE ON FUNCTION fn_consultar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;
GRANT EXECUTE ON FUNCTION fn_ficha_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;
