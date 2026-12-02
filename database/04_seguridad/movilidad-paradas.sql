-- ==========================================
-- 04_seguridad/movilidad-paradas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/movilidad-paradas/spec.md (sección 5: actúa rol_administrador)
-- HU-16.1 a HU-16.4. Solo el rol de administrador ejecuta las rutinas; dentro de cada
-- una, fn_administrador_actual() comprueba la cuenta.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON PROCEDURE sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_parada(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_paradas(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_parada(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_parada(VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_parada(VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INTEGER, INTEGER, VARCHAR[], NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, INTEGER, VARCHAR[], TIME[], TIME[]) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_agregar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_quitar_hito_cercano(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_parada(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_parada(VARCHAR) TO rol_administrador;
