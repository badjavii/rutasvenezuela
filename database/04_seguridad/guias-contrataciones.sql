-- ============================================================
/**
 * @file database/04_seguridad/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de guias contrataciones.
 * @spec SDD-MR-01
 * @role PUBLIC, rol_administrador, rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/guias-contrataciones.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/guias-contrataciones/spec.md (sección 5: actúan
-- rol_administrador y rol_visitante). HU-29.1 a HU-29.4 y HU-28 las ejecuta solo el
-- administrador; VA-3, solo el visitante. Dentro de cada rutina,
-- fn_administrador_actual() o fn_visitante_actual() comprueba la cuenta.
-- fn_hash_contrasena_guia, sp_guardar_listas_guia, fn_verificar_zona_guia y
-- fn_verificar_contratacion_adscrita son internas: no reciben EXECUTE.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre sp_registrar_guia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_registrar_guia
 */
REVOKE ALL ON PROCEDURE sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_guia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_guia
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_guias de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_guias
 */
REVOKE ALL ON FUNCTION fn_consultar_guias() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_guias a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_guias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_guias() TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_guia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_guia
 */
REVOKE ALL ON FUNCTION fn_consultar_guia(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_guia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_guia
 */
GRANT EXECUTE ON FUNCTION fn_consultar_guia(VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_guia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_modificar_guia
 */
REVOKE ALL ON PROCEDURE sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_guia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_guia
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_guia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_eliminar_guia
 */
REVOKE ALL ON PROCEDURE sp_eliminar_guia(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_guia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_guia
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_guia(VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_adscribir_guia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_adscribir_guia
 */
REVOKE ALL ON PROCEDURE sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_adscribir_guia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_adscribir_guia
 */
GRANT EXECUTE ON PROCEDURE sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_quitar_adscripcion de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_quitar_adscripcion
 */
REVOKE ALL ON PROCEDURE sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_quitar_adscripcion a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_quitar_adscripcion
 */
GRANT EXECUTE ON PROCEDURE sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Retira ALL sobre fn_consultar_guias_ruta de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_guias_ruta
 */
REVOKE ALL ON FUNCTION fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_guias_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_guias_ruta
 */
GRANT EXECUTE ON FUNCTION fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
/**
 * @brief Retira ALL sobre sp_contratar_guia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_contratar_guia
 */
REVOKE ALL ON PROCEDURE sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_contratar_guia a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_contratar_guia
 */
GRANT EXECUTE ON PROCEDURE sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER) TO rol_visitante;
