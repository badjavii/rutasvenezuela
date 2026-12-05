-- ============================================================
/**
 * @file database/04_seguridad/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de rutas gestion.
 * @security Concesión de privilegios a roles por firma; sin acceso directo a tablas.
 */
-- ============================================================

-- ==========================================
-- 04_seguridad/rutas-gestion.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/rutas-gestion/spec.md (sección 5: actúan rol_administrador
-- y rol_visitante). HU-17.1 a HU-17.4 las ejecuta solo el administrador; HU-03 y
-- HU-25.1 a HU-25.4, solo el visitante. Dentro de cada rutina, fn_administrador_actual()
-- o fn_visitante_actual() comprueba la cuenta. sp_guardar_secuencia_ruta,
-- sp_guardar_ruta_turistica, fn_secuencia_ruta y fn_historial_ruta son internas: no
-- reciben EXECUTE.

SET search_path TO rutasvzla, public, extensions;

REVOKE ALL ON PROCEDURE sp_registrar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_rutas_fijas() FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_rutas_fijas() TO rol_administrador;
REVOKE ALL ON FUNCTION fn_elementos_ruta_fija() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_elementos_ruta_fija() TO rol_administrador;
REVOKE ALL ON FUNCTION fn_consultar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_modificar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_ruta_fija(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_administrador;
REVOKE ALL ON PROCEDURE sp_eliminar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_administrador para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_ruta_fija(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

REVOKE ALL ON FUNCTION fn_listar_rutas(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_listar_rutas(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
REVOKE ALL ON FUNCTION fn_categorias_explorar() FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_categorias_explorar() TO rol_visitante;
REVOKE ALL ON FUNCTION fn_territorios_explorar() FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_territorios_explorar() TO rol_visitante;
REVOKE ALL ON FUNCTION fn_detalle_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_detalle_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
REVOKE ALL ON PROCEDURE sp_registrar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_registrar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_visitante;
REVOKE ALL ON FUNCTION fn_consultar_mis_rutas() FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_mis_rutas() TO rol_visitante;
REVOKE ALL ON FUNCTION fn_hitos_ruta_dinamica() FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_hitos_ruta_dinamica() TO rol_visitante;
REVOKE ALL ON FUNCTION fn_consultar_mi_ruta(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON FUNCTION fn_consultar_mi_ruta(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
REVOKE ALL ON PROCEDURE sp_modificar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_modificar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER, TIME, VARCHAR, JSONB) TO rol_visitante;
REVOKE ALL ON PROCEDURE sp_eliminar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
-- Autorizar rol_visitante para invocar las rutinas indicadas.
GRANT EXECUTE ON PROCEDURE sp_eliminar_ruta_dinamica(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
