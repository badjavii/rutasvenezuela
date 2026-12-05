/**
 * @file comercios-administracion.sql
 * @author Valeria Loreto
 * @brief Permisos de administración de comercios por firma.
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_comercios_admin(integer) TO rol_administrador;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_comercio(integer,text,text,text,integer,text,text,numeric,numeric,numeric,jsonb,text),
    rutasvzla.sp_eliminar_comercio(integer) TO rol_administrador;
