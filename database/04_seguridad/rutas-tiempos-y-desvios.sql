-- ============================================================
/**
 * @file database/04_seguridad/rutas-tiempos-y-desvios.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de rutas tiempos y desvíos.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/rutas-tiempos-y-desvios.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/rutas-tiempos-y-desvios/spec.md (sección 5: actúan
-- rol_visitante y rol_guia). VA-1 es del visitante; VA-2, del visitante o del guía.
-- Dentro de cada consulta, fn_visitante_actual() o fn_guia_actual() comprueban la
-- cuenta. fn_ruta_visible (rutas-gestion) es interna: no recibe EXECUTE.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON FUNCTION fn_tiempos_ruta(VARCHAR, VARCHAR, VARCHAR, DATE, DATE) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_tiempos_ruta(VARCHAR, VARCHAR, VARCHAR, DATE, DATE) TO rol_visitante;
REVOKE ALL ON FUNCTION fn_desvios_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante y rol_guia para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_desvios_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_visitante, rol_guia;
