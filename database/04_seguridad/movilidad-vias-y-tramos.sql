-- ============================================================
/**
 * @file database/04_seguridad/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de movilidad vias y tramos.
 * @spec SDD-MR-03
 * @role PUBLIC, rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/movilidad-vias-y-tramos.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/movilidad-vias-y-tramos/spec.md (sección 5: actúa rol_administrador)
-- HU-15.1 a HU-15.4 y HU-35.1 a HU-35.4. Solo el rol de administrador ejecuta las
-- rutinas; dentro de cada una, fn_administrador_actual() comprueba la cuenta.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre sp_registrar_via de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_registrar_via
 */
REVOKE ALL ON PROCEDURE sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[]) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_via a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_via
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[]) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_vias de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_vias
 */
REVOKE ALL ON FUNCTION fn_consultar_vias(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_vias a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_vias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_vias(VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_via de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_modificar_via
 */
REVOKE ALL ON PROCEDURE sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[]) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_via a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_via
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[]) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_via de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_eliminar_via
 */
REVOKE ALL ON PROCEDURE sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_via a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_via
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Retira ALL sobre sp_registrar_tramo de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_registrar_tramo
 */
REVOKE ALL ON PROCEDURE sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN, INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_tramo a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_tramo
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN, INTEGER) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_tramos de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_tramos
 */
REVOKE ALL ON FUNCTION fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_tramos a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_tramos
 */
GRANT EXECUTE ON FUNCTION fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_tramo de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_modificar_tramo
 */
REVOKE ALL ON PROCEDURE sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN, BOOLEAN) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_tramo a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_tramo
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN, BOOLEAN) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_conectar_tramos de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_conectar_tramos
 */
REVOKE ALL ON PROCEDURE sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_conectar_tramos a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_conectar_tramos
 */
GRANT EXECUTE ON PROCEDURE sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_desconectar_tramos de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_desconectar_tramos
 */
REVOKE ALL ON PROCEDURE sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_desconectar_tramos a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_desconectar_tramos
 */
GRANT EXECUTE ON PROCEDURE sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_tramo de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_eliminar_tramo
 */
REVOKE ALL ON PROCEDURE sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_tramo a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_tramo
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;
