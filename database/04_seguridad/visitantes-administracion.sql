/**
 * @file visitantes-administracion.sql
 * @author Valeria Loreto
 * @brief Permisos de administración de visitantes por firma. HU-09.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_visitantes_admin() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_visitante(integer,text,text,text,text,text,text,text,text,text),
    rutasvzla.sp_eliminar_visitante(integer) TO rol_administrador;
