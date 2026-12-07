-- ============================================================
/**
 * @file database/04_seguridad/comercios-administracion.sql
 * @author Valeria Loreto
 * @brief Establece los permisos de consulta y mantenimiento
 * administrativo de comercios y sus cuentas.
 * @spec SDD-AC-02
 *
 * @role rol_administrador
 *
 * @privileges rol_administrador
 * 1. fn_comercios_admin(integer)
 * 2. sp_guardar_comercio(integer,text,text,text,integer,text,text,numeric,numeric,numeric,jsonb,text)
 * 3. sp_eliminar_comercio(integer)
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details Se separa la consulta de las operaciones de alta, edición y
 * eliminación. Las rutinas utilizan el identificador estable de la
 * cuenta para localizar el comercio durante el mantenimiento.
 *
 * @security El acceso administrativo a datos comerciales, sanitarios y
 * bancarios se realiza mediante las rutinas autorizadas. La fase 00
 * establece los privilegios predeterminados de los objetos de
 * rv_owner.
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/comercios-administracion.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Permite consultar los comercios y sus datos administrativos.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details fn_comercios_admin() devuelve los datos del comercio, su
 * cuenta, ubicación y horarios. El argumento integer identifica la
 * cuenta a consultar; NULL permite recuperar el listado sin ese
 * filtro.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos. La
 * firma no concede SELECT directo sobre los datos bancarios ni sobre
 * las relaciones de identidad.
 *
 * @see fn_comercios_admin
 *
 * @see fn_administrador_actual
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_comercios_admin(integer) TO rol_administrador;

/**
 * @brief Permite registrar, modificar y eliminar comercios.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details sp_guardar_comercio() concentra el alta y la edición del
 * perfil y la cuenta, incluidas las coordenadas y los horarios.
 * sp_eliminar_comercio() localiza el comercio mediante su cuenta,
 * bloquea el perfil y su asociación y solicita su eliminación junto
 * con la cuenta.
 *
 * @security La rutina comprueba la cuenta administrativa mediante
 * fn_administrador_actual() antes de consultar o modificar datos. Las
 * restricciones del gestor siguen determinando si la escritura o
 * eliminación es admisible. No se concede INSERT, UPDATE ni DELETE
 * sobre las tablas.
 *
 * @see sp_guardar_comercio
 *
 * @see sp_eliminar_comercio
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_guardar_comercio(integer,text,text,text,integer,text,text,numeric,numeric,numeric,jsonb,text),
    rutasvzla.sp_eliminar_comercio(integer) TO rol_administrador;