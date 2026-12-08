-- ============================================================
/**
 * @file database/04_seguridad/rutas-tiempos-y-desvios.sql
 *
 * @author Sebastián Armas
 *
 * @brief Diferencia el acceso a tiempos reales de recorrido (VA-1) del acceso
 * a alternativas por incidencia (VA-2).
 *
 * @spec SDD-MR-08
 *
 * @role PUBLIC, rol_visitante, rol_guia
 *
 * @privileges
 * rol_visitante:
 * 1. fn_tiempos_ruta
 *
 * rol_visitante, rol_guia:
 * 1. fn_desvios_ruta
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details VA-1 corresponde al visitante; VA-2 al visitante o al guía. Las
 * consultas resuelven la identidad mediante fn_visitante_actual() o
 * fn_guia_actual() y aplican las condiciones de acceso a la ruta de su
 * contrato.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. fn_ruta_visible y las vistas auxiliares
 * de tiempos y desvíos no reciben permisos directos en este archivo. El
 * acceso se realiza a través de las funciones funcionales.
 *
 * @note REVOKE ALL FROM PUBLIC retira la concesión pública de las firmas
 * indicadas, sin cancelar privilegios independientes o adquiridos por
 * membresía.
 *
 * @see specs/mobility-routes/rutas-tiempos-y-desvios/spec.md
 *
 * @see database/03_reglas/rutas-tiempos-y-desvios.sql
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
 * @brief Consultar tiempos reales de una ruta (VA-1).
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante).
 *
 * @details Autoriza al visitante a consultar estadísticas de recorridos
 * terminados, con filtros de fecha y comprobación de visibilidad de la ruta.
 * No concede lectura directa del historial de otros visitantes.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_tiempos_ruta
 */
REVOKE ALL ON FUNCTION fn_tiempos_ruta(VARCHAR, VARCHAR, VARCHAR, DATE, DATE) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_tiempos_ruta(VARCHAR, VARCHAR, VARCHAR, DATE, DATE) TO rol_visitante;

/**
 * @brief Consultar alternativas por incidencias (VA-2).
 *
 * @role PUBLIC, rol_visitante, rol_guia
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_visitante,
 * rol_guia).
 *
 * @details Permite al visitante y al guía consultar tramos alternativos y las
 * condiciones de descarte según la ruta y el modo de desplazamiento. La
 * rutina comprueba el acceso conforme al rol; no concede mantenimiento de la
 * red vial.
 *
 * @security La identidad y las condiciones de acceso se verifican dentro del
 * contrato de consulta.
 *
 * @see fn_desvios_ruta
 */
REVOKE ALL ON FUNCTION fn_desvios_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_desvios_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_visitante, rol_guia;