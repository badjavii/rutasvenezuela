-- ============================================================
/**
 * @file database/04_seguridad/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de guias contrataciones.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/guias-contrataciones.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/guias-contrataciones/spec.md (sección 5: actúan
-- rol_administrador y rol_visitante). HU-29.1 a HU-29.4 y HU-28 las ejecuta solo el
-- administrador; VA-3, solo el visitante. Dentro de cada rutina,
-- fn_administrador_actual() o fn_visitante_actual() comprueba la cuenta.
-- fn_hash_contrasena_guia, sp_guardar_listas_guia, fn_verificar_zona_guia y
-- fn_verificar_contratacion_adscrita son internas: no reciben EXECUTE.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON PROCEDURE sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_guia(VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_guias() FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_guias() TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_guia(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_guia(VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, NUMERIC, TEXT, VARCHAR[], VARCHAR[], JSONB) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_guia(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_guia(VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_adscribir_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_quitar_adscripcion(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

REVOKE ALL ON FUNCTION fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_guias_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
REVOKE ALL ON PROCEDURE sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_contratar_guia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, DATE, INTEGER) TO rol_visitante;
