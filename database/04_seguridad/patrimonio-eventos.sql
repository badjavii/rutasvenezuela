-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de patrimonio eventos.
 * @spec SDD-TP-05
 * @role PUBLIC, rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- HU-24. Solo el rol de administrador ejecuta estas rutinas.
/**
 * @brief Retira ALL sobre sp_registrar_evento de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_registrar_evento
 */
REVOKE ALL ON PROCEDURE sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_evento a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_evento
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_evento de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_modificar_evento
 */
REVOKE ALL ON PROCEDURE sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, VARCHAR, DATE) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_evento a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_evento
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, VARCHAR, DATE) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_evento de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_eliminar_evento
 */
REVOKE ALL ON PROCEDURE sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_evento a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_evento
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_evento(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_eventos de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_eventos
 */
REVOKE ALL ON FUNCTION fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_eventos a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_eventos
 */
GRANT EXECUTE ON FUNCTION fn_consultar_eventos(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
