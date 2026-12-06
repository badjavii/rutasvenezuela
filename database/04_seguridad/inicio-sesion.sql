-- ============================================================
/**
 * @file database/04_seguridad/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Privilegios del inicio de sesión: solo rol_autenticacion.
 * @spec SDD-AC-01
 * @role PUBLIC, rol_autenticacion
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/inicio-sesion.sql · Responsable: Sebastián Armas
-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 8, inicio de sesión)
-- Ningún rol lee ni escribe sesion_web directamente.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre TABLE sesion_web de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 */
REVOKE ALL ON TABLE sesion_web FROM PUBLIC;

/**
 * @brief Retira ALL sobre fn_iniciar_sesion de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_iniciar_sesion
 */
REVOKE ALL ON FUNCTION fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_iniciar_sesion a rol_autenticacion.
 * @role rol_autenticacion
 * @privilege EXECUTE
 * @details autenticación previa a la sesión de actor, sin concederle un rol funcional.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La cuenta técnica app_rv_auth asume rol_autenticacion; las sesiones y hashes no se
 * exponen mediante acceso directo.
 * @see fn_iniciar_sesion
 */
GRANT EXECUTE ON FUNCTION fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR) TO rol_autenticacion;
/**
 * @brief Retira ALL sobre fn_validar_sesion de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_validar_sesion
 */
REVOKE ALL ON FUNCTION fn_validar_sesion(UUID) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_validar_sesion a rol_autenticacion.
 * @role rol_autenticacion
 * @privilege EXECUTE
 * @details autenticación previa a la sesión de actor, sin concederle un rol funcional.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La cuenta técnica app_rv_auth asume rol_autenticacion; las sesiones y hashes no se
 * exponen mediante acceso directo.
 * @see fn_validar_sesion
 */
GRANT EXECUTE ON FUNCTION fn_validar_sesion(UUID) TO rol_autenticacion;
/**
 * @brief Retira ALL sobre sp_cerrar_sesion de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_cerrar_sesion
 */
REVOKE ALL ON PROCEDURE sp_cerrar_sesion(UUID) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_cerrar_sesion a rol_autenticacion.
 * @role rol_autenticacion
 * @privilege EXECUTE
 * @details autenticación previa a la sesión de actor, sin concederle un rol funcional.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La cuenta técnica app_rv_auth asume rol_autenticacion; las sesiones y hashes no se
 * exponen mediante acceso directo.
 * @see sp_cerrar_sesion
 */
GRANT EXECUTE ON PROCEDURE sp_cerrar_sesion(UUID) TO rol_autenticacion;
