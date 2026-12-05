-- ============================================================
/**
 * @file database/04_seguridad/reportes-afluencia.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de reportes de afluencia.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/reportes-afluencia.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/reportes-afluencia/spec.md (sección 5: actúan rol_ente
-- y rol_funcionario). RP-3. Dentro de la consulta, fn_ente_actual() o
-- fn_funcionario_actual() comprueban la cuenta según el rol.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON FUNCTION fn_reporte_afluencia(VARCHAR, VARCHAR, DATE, DATE) FROM PUBLIC;
-- Autorizar rol_ente y rol_funcionario para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_reporte_afluencia(VARCHAR, VARCHAR, DATE, DATE) TO rol_ente, rol_funcionario;
REVOKE ALL ON FUNCTION fn_competencia_afluencia() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_competencia_afluencia() TO rol_ente, rol_funcionario;
