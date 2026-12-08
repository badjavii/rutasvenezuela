-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Establece el contrato administrativo para registrar, consultar,
 * modificar y eliminar eventos culturales.
 * @spec SDD-TP-05
 *
 * @role PUBLIC, rol_administrador
 *
 * @privileges rol_administrador
 * 1. sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * DATE)
 * 2. sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * DATE, VARCHAR, DATE)
 * 3. sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * DATE)
 * 4. fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados. La sesión de construcción debe resolver las firmas no
 * calificadas en rutasvzla.
 *
 * @details HU-24.1 a HU-24.4. El evento se identifica mediante el hito,
 * nombre y fecha de inicio. El contrato no incorpora fecha de fin ni
 * horario.
 *
 * @security Las rutinas verifican fn_administrador_actual(). Se retira
 * el acceso de PUBLIC y se concede EXECUTE al administrador por firma.
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note Las restricciones de clave y referencia al hito se aplican en el
 * gestor. Este archivo no concede acceso directo a evento ni autoriza el
 * mantenimiento por parte del visitante.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/patrimonio-eventos.sql
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Autoriza el registro de un evento cultural.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details HU-24.1. Recibe los cuatro componentes de la clave natural
 * del hito, el nombre del evento y su fecha de inicio. La clave del
 * evento impide duplicados dentro del mismo hito y fecha.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_evento
 */
REVOKE ALL ON PROCEDURE sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) TO rol_administrador;

/**
 * @brief Autoriza la modificación de un evento cultural.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details HU-24.3. Identifica el evento por su clave original y permite
 * cambiar su nombre o fecha de inicio, sin cambiar el hito asociado.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_modificar_evento
 */
REVOKE ALL ON PROCEDURE sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, VARCHAR, DATE) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, VARCHAR, DATE) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de un evento cultural.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details HU-24.4. La clave completa identifica el evento a retirar; no
 * solicita eliminar el hito al que pertenece.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_eliminar_evento
 */
REVOKE ALL ON PROCEDURE sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) TO rol_administrador;

/**
 * @brief Autoriza la consulta del cronograma de eventos de un hito.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_administrador)
 *
 * @details HU-24.2. Los cuatro componentes de la clave del hito
 * delimitan la consulta. La función devuelve los eventos ordenados por
 * fecha de inicio y nombre.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_eventos
 */
REVOKE ALL ON FUNCTION fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;