-- ============================================================
/**
 * @file database/04_seguridad/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de rutas recorridos.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/rutas-recorridos.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/rutas-recorridos/spec.md (sección 5: actúa rol_visitante)
-- HU-21. Solo el rol de visitante ejecuta las rutinas; dentro de cada una,
-- fn_visitante_actual() comprueba la cuenta y limita el recorrido al de ese visitante.
-- fn_verificar_recorrido_completo es interna: no recibe EXECUTE.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON PROCEDURE sp_iniciar_recorrido(VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_iniciar_recorrido(VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_visitante;
REVOKE ALL ON PROCEDURE sp_registrar_paso(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_paso(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
REVOKE ALL ON PROCEDURE sp_terminar_recorrido(INTEGER, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_terminar_recorrido(INTEGER, VARCHAR) TO rol_visitante;
REVOKE ALL ON FUNCTION fn_consultar_mis_recorridos() FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_mis_recorridos() TO rol_visitante;
REVOKE ALL ON FUNCTION fn_consultar_mi_recorrido(INTEGER) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_mi_recorrido(INTEGER) TO rol_visitante;
