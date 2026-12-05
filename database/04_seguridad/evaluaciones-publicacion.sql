-- ============================================================
/**
 * @file database/04_seguridad/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de evaluaciones publicacion.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/evaluaciones-publicacion.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_publicar_evaluacion_ruta(INTEGER,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT),sp_publicar_evaluacion_hito(INTEGER,VARCHAR,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT) TO rol_visitante;

-- HU-22: consultar recorridos propios, no tablas directamente.
GRANT EXECUTE ON FUNCTION fn_consultar_objetivos_evaluacion() TO rol_visitante;
