-- ============================================================
/**
 * @file database/04_seguridad/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de movilidad paradas.
 * @spec SDD-MR-02
 * @role PUBLIC, rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/movilidad-paradas.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/movilidad-paradas/spec.md (sección 5: actúa rol_administrador)
-- HU-16.1 a HU-16.4. Solo el rol de administrador ejecuta las rutinas; dentro de cada
-- una, fn_administrador_actual() comprueba la cuenta.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre sp_registrar_parada de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_registrar_parada
 */
REVOKE ALL ON PROCEDURE sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_parada a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_parada
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_paradas de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_paradas
 */
REVOKE ALL ON FUNCTION fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_paradas a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_paradas
 */
GRANT EXECUTE ON FUNCTION fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_parada de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_parada
 */
REVOKE ALL ON FUNCTION fn_consultar_parada(VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_parada a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_parada
 */
GRANT EXECUTE ON FUNCTION fn_consultar_parada(VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_parada de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_modificar_parada
 */
REVOKE ALL ON PROCEDURE sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_parada a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_parada
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_agregar_hito_cercano de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_agregar_hito_cercano
 */
REVOKE ALL ON PROCEDURE sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_agregar_hito_cercano a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_agregar_hito_cercano
 */
GRANT EXECUTE ON PROCEDURE sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_quitar_hito_cercano de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_quitar_hito_cercano
 */
REVOKE ALL ON PROCEDURE sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_quitar_hito_cercano a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_quitar_hito_cercano
 */
GRANT EXECUTE ON PROCEDURE sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_parada de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_eliminar_parada
 */
REVOKE ALL ON PROCEDURE sp_eliminar_parada(VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_parada a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_parada
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_parada(VARCHAR) TO rol_administrador;
