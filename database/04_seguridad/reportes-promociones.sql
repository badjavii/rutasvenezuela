-- ============================================================
/**
 * @file database/04_seguridad/reportes-promociones.sql
 * @author Valeria Loreto
 * @brief Autoriza la consulta de RP-2 por firma.
 * @spec SDD-AC-06
 * @role rol_comercio, rol_guia
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Autoriza la invocación de fn_desempeno_experiencias a rol_comercio, rol_guia.
 * @role rol_comercio, rol_guia
 * @privilege EXECUTE
 * @details operaciones del comercio dentro de su ámbito autorizado; operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note RP-2 identifica las experiencias del promotor o guía mediante la cuenta de sesión.
 * @see fn_desempeno_experiencias
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_desempeno_experiencias() TO rol_comercio, rol_guia;
