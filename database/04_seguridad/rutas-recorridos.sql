-- ============================================================
/**
 * @file database/04_seguridad/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Permisos de ejecución de rutas recorridos.
 * @spec SDD-MR-05
 * @role PUBLIC, rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/rutas-recorridos.sql
-- Responsable: Sebastián Armas

-- Spec: specs/mobility-routes/rutas-recorridos/spec.md (sección 5: actúa rol_visitante)
-- HU-21. Solo el rol de visitante ejecuta las rutinas; dentro de cada una,
-- fn_visitante_actual() comprueba la cuenta y limita el recorrido al de ese visitante.
-- fn_verificar_recorrido_completo es interna: no recibe EXECUTE.

/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira ALL sobre sp_iniciar_recorrido de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_iniciar_recorrido
 */
REVOKE ALL ON PROCEDURE sp_iniciar_recorrido(VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_iniciar_recorrido a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note El rol no basta para autorizar un recorrido ajeno; las rutinas verifican su
 * identidad y las relaciones requeridas.
 * @see sp_iniciar_recorrido
 */
GRANT EXECUTE ON PROCEDURE sp_iniciar_recorrido(VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_visitante;
/**
 * @brief Retira ALL sobre sp_registrar_paso de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_registrar_paso
 */
REVOKE ALL ON PROCEDURE sp_registrar_paso(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_paso a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note El rol no basta para autorizar un recorrido ajeno; las rutinas verifican su
 * identidad y las relaciones requeridas.
 * @see sp_registrar_paso
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_paso(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;
/**
 * @brief Retira ALL sobre sp_terminar_recorrido de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_terminar_recorrido
 */
REVOKE ALL ON PROCEDURE sp_terminar_recorrido(INTEGER, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_terminar_recorrido a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note El rol no basta para autorizar un recorrido ajeno; las rutinas verifican su
 * identidad y las relaciones requeridas.
 * @see sp_terminar_recorrido
 */
GRANT EXECUTE ON PROCEDURE sp_terminar_recorrido(INTEGER, VARCHAR) TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_consultar_mis_recorridos de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_mis_recorridos
 */
REVOKE ALL ON FUNCTION fn_consultar_mis_recorridos() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_mis_recorridos a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note El rol no basta para autorizar un recorrido ajeno; las rutinas verifican su
 * identidad y las relaciones requeridas.
 * @see fn_consultar_mis_recorridos
 */
GRANT EXECUTE ON FUNCTION fn_consultar_mis_recorridos() TO rol_visitante;
/**
 * @brief Retira ALL sobre fn_consultar_mi_recorrido de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_mi_recorrido
 */
REVOKE ALL ON FUNCTION fn_consultar_mi_recorrido(INTEGER) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_mi_recorrido a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details Operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note El rol no basta para autorizar un recorrido ajeno; las rutinas verifican su
 * identidad y las relaciones requeridas.
 * @see fn_consultar_mi_recorrido
 */
GRANT EXECUTE ON FUNCTION fn_consultar_mi_recorrido(INTEGER) TO rol_visitante;
