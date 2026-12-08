-- ============================================================
/**
 * @file database/04_seguridad/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Define los privilegios de mantenimiento de la infraestructura
 * vial y las conexiones entre tramos.
 * @spec SDD-MR-03
 *
 * @role PUBLIC, rol_administrador
 *
 * @privileges rol_administrador
 * 1. sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[])
 * 2. fn_consultar_vias(VARCHAR, VARCHAR)
 * 3. sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[])
 * 4. sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR)
 * 5. sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN,
 * INTEGER)
 * 6. fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR)
 * 7. sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN,
 * BOOLEAN)
 * 8. sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR,
 * VARCHAR, VARCHAR, INTEGER)
 * 9. sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR,
 * VARCHAR, VARCHAR, INTEGER)
 * 10. sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados.
 *
 * @details HU-15.1 a HU-15.4 y HU-35.1 a HU-35.4. El contrato comprende
 * altas, consultas, modificaciones y bajas de vías y tramos, además de
 * su conectividad.
 *
 * @security Las rutinas comprueban la cuenta administrativa mediante
 * fn_administrador_actual(). La revocación pública y concesión por firma
 * delimitan el contrato funcional.
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note Las vistas y auxiliares de conectividad no reciben permisos
 * funcionales directos en este archivo. Los usos de esta infraestructura
 * por rutas y desvíos se autorizan en sus propias capacidades.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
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
 * @brief Autoriza el registro de una vía.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Recibe la clave territorial, tipo de vía, condición del
 * terreno, estado operativo, modos de transporte y arreglos de
 * indicadores de escalinata y desnivel para los tramos iniciales. La
 * escritura se realiza por el procedimiento.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_via
 */
REVOKE ALL ON PROCEDURE sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[]) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[]) TO rol_administrador;

/**
 * @brief Autoriza la consulta administrativa de vías.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Los argumentos de estado y municipio delimitan el catálogo
 * según los filtros admitidos por la función.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_vias
 */
REVOKE ALL ON FUNCTION fn_consultar_vias(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_vias(VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la modificación de una vía.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Permite modificar los componentes de la clave y atributos de
 * la vía, así como las asociaciones contempladas por la firma. Las
 * claves foráneas determinan la propagación de los cambios.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_modificar_via
 */
REVOKE ALL ON PROCEDURE sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[]) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[]) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de una vía.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details La clave natural identifica la vía solicitada. La eliminación
 * se somete a sus dependencias y restricciones de integridad.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_eliminar_via
 */
REVOKE ALL ON PROCEDURE sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza el registro de un tramo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details La firma identifica la vía y recibe los indicadores de
 * escalinata y desnivel. El número asignado al tramo se devuelve
 * mediante el parámetro OUT p_numero_tramo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_tramo
 */
REVOKE ALL ON PROCEDURE sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN, INTEGER) TO rol_administrador;

/**
 * @brief Autoriza la consulta de tramos de una vía.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Recupera los tramos asociados a la clave natural de la vía
 * solicitada y los datos previstos en el contrato de lectura.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_tramos
 */
REVOKE ALL ON FUNCTION fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la modificación de los atributos de un tramo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details La clave de vía y el número de tramo identifican el registro
 * a modificar. Los valores booleanos representan la presencia de
 * escalinata y desnivel.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_modificar_tramo
 */
REVOKE ALL ON PROCEDURE sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN, BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN, BOOLEAN) TO rol_administrador;

/**
 * @brief Autoriza el registro de una conexión entre tramos.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Recibe las dos claves completas de tramo. La rutina y las
 * restricciones validan la asociación vial solicitada.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_conectar_tramos
 */
REVOKE ALL ON PROCEDURE sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de una conexión entre tramos.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details Identifica los dos extremos del vínculo a retirar. No concede
 * acceso directo a la relación de conectividad ni solicita eliminar los
 * tramos.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_desconectar_tramos
 */
REVOKE ALL ON PROCEDURE sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de un tramo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details La firma identifica un tramo por su vía y número. Las
 * dependencias del tramo y las restricciones del gestor determinan si la
 * operación puede completarse.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_eliminar_tramo
 */
REVOKE ALL ON PROCEDURE sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;