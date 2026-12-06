-- ============================================================
/**
 * @file database/04_seguridad/evaluaciones-consulta.sql
 * @brief Controla los privilegios de acceso a las rutinas de evaluaciones consulta.
 * @spec SDD-AC-05
 * @role rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Autoriza la invocación de fn_valoraciones_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_valoraciones_ruta
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_valoraciones_ruta(varchar,varchar,varchar) TO rol_visitante;
