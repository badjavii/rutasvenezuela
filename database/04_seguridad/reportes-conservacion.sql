-- ============================================================
/**
 * @file database/04_seguridad/reportes-conservacion.sql
 *
 * @author Javier Otero
 *
 * @brief Autoriza al ente público a consultar RP-1 y su catálogo de filtros
 * territoriales.
 *
 * @spec SDD-TP-08
 *
 * @role rol_ente
 *
 * @privileges
 * rol_ente:
 * 1. fn_reporte_conservacion
 * 2. fn_consultar_territorio_conservacion
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details Las funciones resuelven la institución mediante fn_ente_actual();
 * no reciben un RIF de la institución como argumento. Los filtros
 * territoriales no amplían la competencia del ente.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. rls-selectivo.sql transfiere ambas
 * funciones a rv_reader. SECURITY DEFINER ejecuta entonces con los
 * privilegios de ese propietario, sujeto a las políticas SELECT de
 * competencia e incidencia. El actor no adquiere membresía en rv_reader.
 *
 * @note La fase 00 establece la revocación de EXECUTE por defecto para las
 * rutinas creadas por rv_owner; este archivo únicamente concede los permisos
 * enumerados.
 *
 * @see specs/territory-heritage/reportes-conservacion/spec.md
 *
 * @see database/03_reglas/reportes-conservacion.sql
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
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Consultar indicadores de conservación e incidencias (RP-1).
 *
 * @role rol_ente
 *
 * @privilege EXECUTE
 *
 * @details Permite agregar estados operativos de hitos, incidencias vigentes
 * y días promedio de resolución en el territorio autorizado. Los argumentos
 * territoriales actúan como filtros adicionales. Tras la transferencia de
 * propiedad, las lecturas de competencia e incidencia quedan sujetas a RLS.
 *
 * @security La institución se resuelve mediante fn_ente_actual().
 *
 * @see fn_reporte_conservacion
 */
GRANT EXECUTE ON FUNCTION fn_reporte_conservacion(VARCHAR,VARCHAR) TO rol_ente;

/**
 * @brief Consultar los municipios de competencia para RP-1.
 *
 * @role rol_ente
 *
 * @privilege EXECUTE
 *
 * @details Devuelve las claves territoriales del ente actual para los
 * filtros. La política competencia_lectura restringe la lectura cuando la
 * función ejecuta como rv_reader.
 *
 * @security La institución se resuelve mediante fn_ente_actual().
 *
 * @see fn_consultar_territorio_conservacion
 */
GRANT EXECUTE ON FUNCTION fn_consultar_territorio_conservacion() TO rol_ente;