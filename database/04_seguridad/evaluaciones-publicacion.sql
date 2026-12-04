-- ==========================================
-- 04_seguridad/evaluaciones-publicacion.sql
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

GRANT EXECUTE ON PROCEDURE sp_publicar_evaluacion_ruta(INTEGER,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT),sp_publicar_evaluacion_hito(INTEGER,VARCHAR,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT) TO rol_visitante;
