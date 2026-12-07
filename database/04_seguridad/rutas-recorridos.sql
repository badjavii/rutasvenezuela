-- ============================================================
/**
 * @file database/04_seguridad/rutas-recorridos.sql
 *
 * @author Sebastián Armas
 *
 * @brief Autoriza exclusivamente el contrato funcional de HU-21 al visitante.
 *
 * @spec SDD-MR-05
 *
 * @role PUBLIC, rol_visitante
 *
 * @privileges
 * rol_visitante:
 * 1. sp_iniciar_recorrido
 * 2. sp_registrar_paso
 * 3. sp_terminar_recorrido
 * 4. fn_consultar_mis_recorridos
 * 5. fn_consultar_mi_recorrido
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details Las rutinas resuelven al visitante de la cuenta transaccional
 * mediante fn_visitante_actual(). La identificación de un recorrido no basta
 * para autorizar operaciones sobre él; se exige su pertenencia al visitante
 * cuando corresponde.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. fn_verificar_recorrido_completo es
 * interna y no recibe EXECUTE aquí. Los triggers y restricciones de la fase
 * 03 conservan la autoridad sobre la secuencia, los pasos y el cierre.
 *
 * @note REVOKE ALL FROM PUBLIC retira la concesión pública de las firmas
 * indicadas, sin cancelar privilegios independientes o adquiridos por
 * membresía.
 *
 * @see specs/mobility-routes/rutas-recorridos/spec.md
 *
 * @see database/03_reglas/rutas-recorridos.sql
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la resolución de nombres en la sesión de construcción.
 *
 * @details Prioriza rutasvzla para las firmas no calificadas; los demás
 * esquemas conservan el orden indicado en la sentencia.
 *
 * @warning La capacidad de crear objetos en los esquemas de búsqueda debe
 * reservarse a roles de confianza. Este SET no modifica el search_path fijado
 * dentro de las rutinas.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Iniciar un recorrido del visitante.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La rutina vincula el recorrido al visitante de la sesión y a una
 * ruta permitida. La firma conserva el parámetro de salida del identificador
 * del recorrido.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see sp_iniciar_recorrido
 */
REVOKE ALL ON PROCEDURE sp_iniciar_recorrido(VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_iniciar_recorrido(VARCHAR, VARCHAR, VARCHAR, INTEGER) TO rol_visitante;

/**
 * @brief Registrar un paso por un hito.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Permite registrar pasos en un recorrido propio. Las reglas
 * verifican la pertenencia del hito y el intervalo temporal; el identificador
 * del recorrido no acredita propiedad por sí solo.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see sp_registrar_paso
 */
REVOKE ALL ON PROCEDURE sp_registrar_paso(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_paso(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;

/**
 * @brief Terminar un recorrido propio.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Permite registrar el cierre y estado final del recorrido del
 * visitante, sujeto a las comprobaciones de la rutina y a las restricciones
 * de integridad.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see sp_terminar_recorrido
 */
REVOKE ALL ON PROCEDURE sp_terminar_recorrido(INTEGER, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_terminar_recorrido(INTEGER, VARCHAR) TO rol_visitante;

/**
 * @brief Consultar el historial propio de recorridos.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La consulta limita sus resultados a los recorridos vinculados al
 * visitante actual.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_consultar_mis_recorridos
 */
REVOKE ALL ON FUNCTION fn_consultar_mis_recorridos() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_mis_recorridos() TO rol_visitante;

/**
 * @brief Consultar el detalle de un recorrido propio.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details La rutina comprueba la pertenencia del identificador al visitante
 * antes de proporcionar el detalle del recorrido.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_consultar_mi_recorrido
 */
REVOKE ALL ON FUNCTION fn_consultar_mi_recorrido(INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_mi_recorrido(INTEGER) TO rol_visitante;