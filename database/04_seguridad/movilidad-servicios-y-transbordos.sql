-- ============================================================
/**
 * @file database/04_seguridad/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de movilidad servicios y transbordos.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/movilidad-servicios-y-transbordos.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md (sección 5:
-- actúa rol_visitante). HU-04 y HU-05. Dentro de cada consulta, fn_visitante_actual()
-- comprueba la cuenta. fn_distancia_m, fn_distancia_servicio y fn_puntos_ruta son
-- internas, como fn_ruta_visible (rutas-gestion): no reciben EXECUTE. Las vistas
-- v_punto_ruta*, v_comercio_* y v_parada_* tampoco reciben SELECT: solo las leen
-- las funciones SECURITY DEFINER.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON FUNCTION fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, NUMERIC) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, NUMERIC) TO rol_visitante;
REVOKE ALL ON FUNCTION fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
