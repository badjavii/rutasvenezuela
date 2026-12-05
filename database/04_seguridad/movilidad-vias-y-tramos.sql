-- ============================================================
/**
 * @file database/04_seguridad/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de movilidad vias y tramos.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/movilidad-vias-y-tramos.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/movilidad-vias-y-tramos/spec.md (sección 5: actúa rol_administrador)
-- HU-15.1 a HU-15.4 y HU-35.1 a HU-35.4. Solo el rol de administrador ejecuta las
-- rutinas; dentro de cada una, fn_administrador_actual() comprueba la cuenta.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON PROCEDURE sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[]) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[], BOOLEAN[], BOOLEAN[]) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_vias(VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_vias(VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[]) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_via(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR[]) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_via(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

REVOKE ALL ON PROCEDURE sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN, INTEGER) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_tramo(VARCHAR, VARCHAR, VARCHAR, BOOLEAN, BOOLEAN, INTEGER) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_tramos(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN, BOOLEAN) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER, BOOLEAN, BOOLEAN) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_conectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_desconectar_tramos(VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_tramo(VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_administrador;
