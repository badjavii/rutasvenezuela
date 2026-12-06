-- ============================================================
/**
 * @file database/04_seguridad/comercios-administracion.sql
 * @author Valeria Loreto
 * @brief Permisos de administración de comercios por firma.
 * @spec SDD-AC-02
 * @role rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Autoriza la invocación de fn_comercios_admin a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_comercios_admin
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_comercios_admin(integer) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_guardar_comercio, sp_eliminar_comercio a
 * rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_guardar_comercio
 * @see sp_eliminar_comercio
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_comercio(integer,text,text,text,integer,text,text,numeric,numeric,numeric,jsonb,text),
    rutasvzla.sp_eliminar_comercio(integer) TO rol_administrador;
