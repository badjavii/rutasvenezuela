-- ============================================================
/**
 * @file database/04_seguridad/visitantes-administracion.sql
 *
 * @author Valeria Loreto
 *
 * @brief Restringe la consulta y el mantenimiento de perfiles y cuentas de
 * visitantes al administrador.
 *
 * @spec SDD-AC-01
 *
 * @role rol_administrador
 *
 * @privileges
 * rol_administrador:
 * 1. fn_visitantes_admin
 * 2. sp_guardar_visitante
 * 3. sp_eliminar_visitante
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. El
 * contexto de construcción debe resolver las firmas en rutasvzla.
 *
 * @details HU-09.1 a HU-09.4 corresponden a las operaciones administrativas.
 * Las rutinas comprueban fn_administrador_actual() antes de consultar datos
 * personales o modificar el perfil y su cuenta.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. La cuenta y el perfil se mantienen
 * mediante procedimientos; no se concede lectura directa de contraseñas ni
 * escritura directa de cuenta, visitante o cuenta_visitante.
 *
 * @note La fase 00 establece la revocación de EXECUTE por defecto para las
 * rutinas creadas por rv_owner; este archivo únicamente concede los permisos
 * enumerados.
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see database/03_reglas/visitantes-administracion.sql
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Consultar perfiles y cuentas de visitantes.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite recuperar identificadores de cuenta y datos personales
 * para administración. La consulta no devuelve hashes de contraseñas.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_visitantes_admin
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_visitantes_admin() TO rol_administrador;

/**
 * @brief Registrar, modificar o eliminar visitantes.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details sp_guardar_visitante mantiene el perfil, la cuenta y su
 * asociación; sp_eliminar_visitante comprueba la actividad vinculada antes de
 * eliminar. La contraseña se trata dentro de la rutina y no se habilita su
 * lectura directa.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_guardar_visitante
 *
 * @see sp_eliminar_visitante
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_visitante(integer,text,text,text,text,text,text,text,text,text),
    rutasvzla.sp_eliminar_visitante(integer) TO rol_administrador;