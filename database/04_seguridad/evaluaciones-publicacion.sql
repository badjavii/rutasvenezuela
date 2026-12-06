-- ============================================================
/**
 * @file database/04_seguridad/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de evaluaciones publicacion.
 * @spec SDD-TP-01
 * @role rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/evaluaciones-publicacion.sql
-- Responsable: Javier Otero

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la invocación de sp_publicar_evaluacion_ruta, sp_publicar_evaluacion_hito
 * a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_publicar_evaluacion_ruta
 * @see sp_publicar_evaluacion_hito
 */
GRANT EXECUTE ON PROCEDURE sp_publicar_evaluacion_ruta(INTEGER,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT),sp_publicar_evaluacion_hito(INTEGER,VARCHAR,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT) TO rol_visitante;

-- HU-22: consultar recorridos propios, no tablas directamente.
/**
 * @brief Autoriza la invocación de fn_consultar_objetivos_evaluacion a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_objetivos_evaluacion
 */
GRANT EXECUTE ON FUNCTION fn_consultar_objetivos_evaluacion() TO rol_visitante;
