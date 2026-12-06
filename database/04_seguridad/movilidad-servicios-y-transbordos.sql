-- ============================================================
/**
 * @file database/04_seguridad/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de movilidad servicios y transbordos.
 * @spec SDD-MR-06
 * @role PUBLIC, rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/movilidad-servicios-y-transbordos.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md (sección 5:
-- actúa rol_visitante). HU-04 y HU-05. Dentro de cada consulta, fn_visitante_actual()
-- comprueba la cuenta. fn_distancia_m, fn_distancia_servicio y fn_puntos_ruta son
-- internas, como fn_ruta_visible (rutas-gestion): no reciben EXECUTE. Las vistas
-- v_punto_ruta*, v_comercio_* y v_parada_* tampoco reciben SELECT: solo las leen
-- las funciones SECURITY DEFINER.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre fn_servicios_en_ruta de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_servicios_en_ruta
 */
REVOKE ALL ON FUNCTION fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, NUMERIC) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_servicios_en_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_servicios_en_ruta
 */
GRANT EXECUTE ON FUNCTION fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, NUMERIC) TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_paradas_transbordo de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_paradas_transbordo
 */
REVOKE ALL ON FUNCTION fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_paradas_transbordo a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_paradas_transbordo
 */
GRANT EXECUTE ON FUNCTION fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
