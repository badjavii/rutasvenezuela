-- ============================================================
/**
 * @file database/04_seguridad/visitantes-administracion.sql
 * @author Valeria Loreto
 * @brief Permisos de administración de visitantes por firma. HU-09.
 * @spec SDD-AC-01
 * @role rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Autoriza la invocación de fn_visitantes_admin a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_visitantes_admin
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_visitantes_admin() TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_guardar_visitante, sp_eliminar_visitante a
 * rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_guardar_visitante
 * @see sp_eliminar_visitante
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_visitante(integer,text,text,text,text,text,text,text,text,text),
    rutasvzla.sp_eliminar_visitante(integer) TO rol_administrador;
