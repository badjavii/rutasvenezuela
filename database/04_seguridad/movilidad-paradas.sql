-- ============================================================
/**
 * @file database/04_seguridad/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Define los privilegios para administrar las paradas de
 * transporte y sus asociaciones.
 * @spec SDD-MR-02
 *
 * @role PUBLIC, rol_administrador
 *
 * @privileges rol_administrador
 * 1. sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR,
 * VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC,
 * VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[])
 * 2. fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR)
 * 3. fn_consultar_parada(VARCHAR)
 * 4. sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC,
 * VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC,
 * NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[],
 * TIME[])
 * 5. sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * VARCHAR)
 * 6. sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
 * 7. sp_eliminar_parada(VARCHAR)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados.
 *
 * @details HU-16.1 a HU-16.4. Se autorizan las operaciones de registro,
 * consulta, modificación y eliminación, así como el mantenimiento de
 * asociaciones con hitos cercanos.
 *
 * @security Cada rutina funcional verifica la cuenta administrativa
 * mediante fn_administrador_actual(). Las revocaciones a PUBLIC se
 * realizan por firma antes de conceder EXECUTE al administrador.
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note Este contrato no habilita consultas de transbordo del visitante,
 * que se autorizan en movilidad-servicios-y-transbordos.sql.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/movilidad-paradas.sql
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Resuelve las firmas sin calificación de esquema mediante
 * rutasvzla, public, extensions. No modifica el search_path definido
 * dentro de las rutinas.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Autoriza el registro de una parada de transporte.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details La firma permite proporcionar los atributos de la parada, sus
 * servicios, coordenadas, tramo asociado y franjas horarias. El
 * procedimiento coordina las escrituras necesarias para registrar la
 * parada y sus relaciones.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_parada
 */
REVOKE ALL ON PROCEDURE sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) TO rol_administrador;

/**
 * @brief Autoriza la consulta del catálogo de paradas.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Los tres argumentos corresponden al estado, municipio y vía.
 * Permiten delimitar el catálogo administrativo de paradas conforme a
 * los filtros de la función.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_paradas
 */
REVOKE ALL ON FUNCTION fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la consulta detallada de una parada.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details El código de terminal identifica la parada cuyos datos y
 * asociaciones se recuperan para su mantenimiento.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_parada
 */
REVOKE ALL ON FUNCTION fn_consultar_parada(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_parada(VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la modificación de una parada.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details La firma distingue el identificador original de los nuevos
 * datos y permite actualizar los atributos y asociaciones gestionados
 * por el procedimiento.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_modificar_parada
 */
REVOKE ALL ON PROCEDURE sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) TO rol_administrador;

/**
 * @brief Autoriza la asociación de un hito cercano a una parada.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Recibe el identificador de la parada y los cuatro componentes
 * de la clave natural del hito. La relación se registra mediante el
 * procedimiento, no mediante INSERT directo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_agregar_hito_cercano
 */
REVOKE ALL ON PROCEDURE sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de una asociación de proximidad.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Identifica la asociación entre parada e hito. La operación
 * retira el vínculo, no solicita la eliminación de las entidades
 * relacionadas.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_quitar_hito_cercano
 */
REVOKE ALL ON PROCEDURE sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la eliminación administrativa de una parada.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details El código de terminal identifica el registro. Las
 * dependencias referenciales y reglas de negocio determinan si puede
 * eliminarse.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_eliminar_parada
 */
REVOKE ALL ON PROCEDURE sp_eliminar_parada(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_parada(VARCHAR) TO rol_administrador;