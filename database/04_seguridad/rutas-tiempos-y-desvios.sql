-- ============================================================
/**
 * @file database/04_seguridad/rutas-tiempos-y-desvios.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de rutas tiempos y desvíos.
 * @spec SDD-MR-08
 * @role PUBLIC, rol_visitante, rol_guia
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/rutas-tiempos-y-desvios.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/rutas-tiempos-y-desvios/spec.md (sección 5: actúan
-- rol_visitante y rol_guia). VA-1 es del visitante; VA-2, del visitante o del guía.
-- Dentro de cada consulta, fn_visitante_actual() o fn_guia_actual() comprueban la
-- cuenta. fn_ruta_visible (rutas-gestion) es interna: no recibe EXECUTE.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre fn_tiempos_ruta de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_tiempos_ruta
 */
REVOKE ALL ON FUNCTION fn_tiempos_ruta(VARCHAR, VARCHAR, VARCHAR, DATE, DATE) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_tiempos_ruta a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_tiempos_ruta
 */
GRANT EXECUTE ON FUNCTION fn_tiempos_ruta(VARCHAR, VARCHAR, VARCHAR, DATE, DATE) TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_desvios_ruta de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_desvios_ruta
 */
REVOKE ALL ON FUNCTION fn_desvios_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_desvios_ruta a rol_visitante, rol_guia.
 * @role rol_visitante, rol_guia
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina. Operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_desvios_ruta
 */
GRANT EXECUTE ON FUNCTION fn_desvios_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_visitante, rol_guia;
