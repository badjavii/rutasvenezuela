-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de patrimonio anclajes 3d.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/patrimonio-anclajes-3d.sql
-- Responsable: Javier Otero
-- ==========================================
-- Administración: rol_administrador. Proximidad HU-02: rol_visitante.
SET search_path TO rutasvzla, pg_catalog;

-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_recurso_3d(INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_recurso_3d(INTEGER,INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_recurso_3d(INTEGER) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,JSONB,INTEGER,TEXT[]) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC,JSONB,INTEGER,TEXT[]) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_recursos_3d() TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_usos_recurso_3d(INTEGER) TO rol_administrador;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_anclajes(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;

-- HU-02: consultar recursos cercanos sin acceso directo a las tablas.
REVOKE ALL ON FUNCTION fn_distancia_horizontal_m(NUMERIC,NUMERIC,NUMERIC,NUMERIC) FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC) TO rol_visitante;
