-- ============================================================
/**
 * @file database/04_seguridad/reportes-afluencia.sql
 *
 * @author Sebastián Armas
 *
 * @brief Autoriza el reporte RP-3 de afluencia y calidad percibida a los
 * actores institucionales.
 *
 * @spec SDD-MR-07
 *
 * @role PUBLIC, rol_ente, rol_funcionario
 *
 * @privileges
 * rol_ente, rol_funcionario:
 * 1. fn_reporte_afluencia
 * 2. fn_competencia_afluencia
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details El ente consulta su competencia; el funcionario consulta la del
 * ente al que pertenece. Las funciones resuelven esa institución mediante
 * fn_ente_actual(), fn_funcionario_actual() y pertenece_a, según corresponda.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. La delimitación territorial se implementa
 * en las consultas. Este archivo no transfiere sus propietarios a rv_reader
 * ni crea políticas RLS para RP-3.
 *
 * @note REVOKE ALL FROM PUBLIC retira la concesión pública de las firmas
 * indicadas, sin cancelar privilegios independientes o adquiridos por
 * membresía.
 *
 * @see specs/mobility-routes/reportes-afluencia/spec.md
 *
 * @see database/03_reglas/reportes-afluencia.sql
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
 * @brief Consultar los indicadores de RP-3.
 *
 * @role PUBLIC, rol_ente, rol_funcionario
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_ente,
 * rol_funcionario).
 *
 * @details Permite obtener recorridos, finalización, valoraciones y el hito
 * más visitado por ruta del territorio autorizado. Los filtros de fecha y
 * municipio no amplían la competencia, y se excluyen las rutas dinámicas
 * privadas.
 *
 * @security La identidad institucional se resuelve según el rol y la
 * adscripción del funcionario.
 *
 * @see fn_reporte_afluencia
 */
REVOKE ALL ON FUNCTION fn_reporte_afluencia(VARCHAR, VARCHAR, DATE, DATE) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_reporte_afluencia(VARCHAR, VARCHAR, DATE, DATE) TO rol_ente, rol_funcionario;

/**
 * @brief Consultar el ámbito territorial de RP-3.
 *
 * @role PUBLIC, rol_ente, rol_funcionario
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a rol_ente,
 * rol_funcionario).
 *
 * @details Devuelve la denominación institucional y sus municipios de
 * competencia para construir los filtros. El funcionario obtiene el ámbito de
 * su institución, no el de una institución arbitraria.
 *
 * @security La identidad institucional se resuelve según el rol y la
 * adscripción del funcionario.
 *
 * @see fn_competencia_afluencia
 */
REVOKE ALL ON FUNCTION fn_competencia_afluencia() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_competencia_afluencia() TO rol_ente, rol_funcionario;