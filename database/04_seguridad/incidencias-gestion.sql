-- ============================================================
/**
 * @file database/04_seguridad/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de incidencias gestion.
 * @spec SDD-TP-02
 * @role rol_visitante, rol_guia, rol_funcionario
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/incidencias-gestion.sql
-- Responsable: Javier Otero

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la invocación de sp_reportar_incidencia a rol_visitante, rol_guia,
 * rol_funcionario.
 * @role rol_visitante, rol_guia, rol_funcionario
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina; operaciones del guía
 * dentro de su ámbito autorizado; gestión institucional por el funcionario y su competencia
 * cuando la rutina la exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_reportar_incidencia
 */
GRANT EXECUTE ON PROCEDURE sp_reportar_incidencia(TIMESTAMP,DATE,VARCHAR,TEXT,JSONB,JSONB) TO rol_visitante,rol_guia,rol_funcionario;
/**
 * @brief Autoriza la invocación de fn_consultar_incidencias a rol_funcionario.
 * @role rol_funcionario
 * @privilege EXECUTE
 * @details gestión institucional por el funcionario y su competencia cuando la rutina la
 * exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La fase RLS asigna rv_reader como propietario de las funciones de consulta.
 * @see fn_consultar_incidencias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_incidencias() TO rol_funcionario;
/**
 * @brief Autoriza la invocación de sp_verificar_incidencia, sp_prorrogar_incidencia,
 * sp_cerrar_incidencia a rol_funcionario.
 * @role rol_funcionario
 * @privilege EXECUTE
 * @details gestión institucional por el funcionario y su competencia cuando la rutina la
 * exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_verificar_incidencia
 * @see sp_prorrogar_incidencia
 * @see sp_cerrar_incidencia
 */
GRANT EXECUTE ON PROCEDURE sp_verificar_incidencia(INTEGER,BOOLEAN,VARCHAR),sp_prorrogar_incidencia(INTEGER,DATE,TEXT),sp_cerrar_incidencia(INTEGER) TO rol_funcionario;

-- Consultas protegidas para los formularios de reporte y gestión.
/**
 * @brief Autoriza la invocación de fn_consultar_objetivos_incidencia a rol_visitante,
 * rol_guia, rol_funcionario.
 * @role rol_visitante, rol_guia, rol_funcionario
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina; operaciones del guía
 * dentro de su ámbito autorizado; gestión institucional por el funcionario y su competencia
 * cuando la rutina la exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_objetivos_incidencia
 */
GRANT EXECUTE ON FUNCTION fn_consultar_objetivos_incidencia() TO rol_visitante,rol_guia,rol_funcionario;
/**
 * @brief Autoriza la invocación de fn_detalle_incidencias_gestion a rol_funcionario.
 * @role rol_funcionario
 * @privilege EXECUTE
 * @details gestión institucional por el funcionario y su competencia cuando la rutina la
 * exige.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La fase RLS asigna rv_reader como propietario de las funciones de consulta.
 * @see fn_detalle_incidencias_gestion
 */
GRANT EXECUTE ON FUNCTION fn_detalle_incidencias_gestion() TO rol_funcionario;
