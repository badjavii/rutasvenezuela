/**
 * @file funcionarios-administracion.sql
 * @author Valeria Loreto
 * @brief Permisos por firma para las operaciones administrativas de HU-26.
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_instituciones_para_funcionarios(), rutasvzla.fn_funcionarios_admin(text)
    TO rol_administrador;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_funcionario(integer,text,text,text,text,text),
    rutasvzla.sp_eliminar_funcionario(integer) TO rol_administrador;
