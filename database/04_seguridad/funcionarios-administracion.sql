-- ============================================================
/**
 * @file database/04_seguridad/funcionarios-administracion.sql
 * @author Valeria Loreto
 * @brief Permisos por firma para las operaciones administrativas de HU-26.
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
 * @brief Autoriza la invocación de fn_instituciones_para_funcionarios, fn_funcionarios_admin
 * a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_instituciones_para_funcionarios
 * @see fn_funcionarios_admin
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_instituciones_para_funcionarios(), rutasvzla.fn_funcionarios_admin(text)
    TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_guardar_funcionario, sp_eliminar_funcionario a
 * rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_guardar_funcionario
 * @see sp_eliminar_funcionario
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_funcionario(integer,text,text,text,text,text),
    rutasvzla.sp_eliminar_funcionario(integer) TO rol_administrador;
