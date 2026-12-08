-- ============================================================
/**
 * @file database/04_seguridad/funcionarios-administracion.sql
 * @author Valeria Loreto
 * @brief Define las concesiones para administrar funcionarios, sus
 * cuentas y su adscripción institucional.
 * @spec SDD-AC-01
 *
 * @role rol_administrador
 *
 * @privileges rol_administrador
 * 1. fn_instituciones_para_funcionarios()
 * 2. fn_funcionarios_admin(text)
 * 3. sp_guardar_funcionario(integer,text,text,text,text,text)
 * 4. sp_eliminar_funcionario(integer)
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details Corresponde a HU-26. Se distingue la consulta de
 * instituciones y perfiles de las operaciones que mantienen la cuenta
 * y la asociación pertenece_a.
 *
 * @security La autorización administrativa se comprueba dentro de cada
 * rutina. El rol no obtiene acceso directo a las contraseñas ni a las
 * tablas de identidad por estas concesiones.
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/funcionarios-administracion.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Permite consultar instituciones y funcionarios para su
 * administración.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details fn_instituciones_para_funcionarios() devuelve el RIF y
 * denominación de los entes. fn_funcionarios_admin(text) consulta
 * perfiles, cuentas y adscripciones; NULL omite el filtro
 * institucional.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos.
 *
 * @see fn_instituciones_para_funcionarios
 *
 * @see fn_funcionarios_admin
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_instituciones_para_funcionarios(), rutasvzla.fn_funcionarios_admin(text)
    TO rol_administrador;

/**
 * @brief Permite guardar o eliminar el perfil y la cuenta de un
 * funcionario.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details sp_guardar_funcionario() registra o modifica el perfil, su
 * cuenta y adscripción. sp_eliminar_funcionario() localiza y bloquea
 * el perfil, asociación y cuenta; rechaza la eliminación si existen
 * verificaciones o cierres de incidencias registrados.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos. Se
 * conserva el control de integridad y las restricciones sobre el
 * historial institucional.
 *
 * @see sp_guardar_funcionario
 *
 * @see sp_eliminar_funcionario
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_funcionario(integer,text,text,text,text,text),
    rutasvzla.sp_eliminar_funcionario(integer) TO rol_administrador;