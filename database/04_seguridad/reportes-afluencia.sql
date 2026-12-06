-- ============================================================
/**
 * @file database/04_seguridad/reportes-afluencia.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de reportes de afluencia.
 * @spec SDD-MR-07
 * @role PUBLIC, rol_ente, rol_funcionario
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/reportes-afluencia.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/reportes-afluencia/spec.md (sección 5: actúan rol_ente
-- y rol_funcionario). RP-3. Dentro de la consulta, fn_ente_actual() o
-- fn_funcionario_actual() comprueban la cuenta según el rol.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre fn_reporte_afluencia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_reporte_afluencia
 */
REVOKE ALL ON FUNCTION fn_reporte_afluencia(VARCHAR, VARCHAR, DATE, DATE) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_reporte_afluencia a rol_ente, rol_funcionario.
 * @role rol_ente, rol_funcionario
 * @privilege EXECUTE
 * @details consultas institucionales según la competencia comprobada por la rutina; gestión
 * institucional por el funcionario y su competencia cuando la rutina la exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_reporte_afluencia
 */
GRANT EXECUTE ON FUNCTION fn_reporte_afluencia(VARCHAR, VARCHAR, DATE, DATE) TO rol_ente, rol_funcionario;
/**
 * @brief Retira ALL sobre fn_competencia_afluencia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_competencia_afluencia
 */
REVOKE ALL ON FUNCTION fn_competencia_afluencia() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_competencia_afluencia a rol_ente, rol_funcionario.
 * @role rol_ente, rol_funcionario
 * @privilege EXECUTE
 * @details consultas institucionales según la competencia comprobada por la rutina; gestión
 * institucional por el funcionario y su competencia cuando la rutina la exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_competencia_afluencia
 */
GRANT EXECUTE ON FUNCTION fn_competencia_afluencia() TO rol_ente, rol_funcionario;
