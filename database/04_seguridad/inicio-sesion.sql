-- ============================================================
/**
 * @file database/04_seguridad/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Privilegios del inicio de sesión: solo rol_autenticacion.
 */
-- ============================================================

-- 04_seguridad/inicio-sesion.sql · Responsable: Sebastián Armas
-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 8, inicio de sesión)
-- Ningún rol lee ni escribe sesion_web directamente.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON TABLE sesion_web FROM PUBLIC;

REVOKE ALL ON FUNCTION fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR) FROM PUBLIC;
-- Autorizar rol_autenticacion para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR) TO rol_autenticacion;
REVOKE ALL ON FUNCTION fn_validar_sesion(UUID) FROM PUBLIC;
-- Autorizar rol_autenticacion para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_validar_sesion(UUID) TO rol_autenticacion;
REVOKE ALL ON PROCEDURE sp_cerrar_sesion(UUID) FROM PUBLIC;
-- Autorizar rol_autenticacion para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_cerrar_sesion(UUID) TO rol_autenticacion;
