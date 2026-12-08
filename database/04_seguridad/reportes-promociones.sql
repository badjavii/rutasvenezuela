-- ============================================================
/**
 * @file database/04_seguridad/reportes-promociones.sql
 *
 * @author Valeria Loreto
 *
 * @brief Autoriza el reporte RP-2 de desempeño de las ediciones de
 * experiencias.
 *
 * @spec SDD-AC-06
 *
 * @role rol_comercio, rol_guia
 *
 * @privileges
 * rol_comercio, rol_guia:
 * 1. fn_desempeno_experiencias
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. El
 * contexto de construcción debe resolver las firmas en rutasvzla.
 *
 * @details La identidad se obtiene mediante fn_actor_experiencias(), sin
 * aceptar un RIF o una licencia de un tercero como parámetro. La consulta
 * limita las ediciones a las promovidas por el comercio o dirigidas por el
 * guía actual.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. La función agrega los estados efectivos
 * de las credenciales, beneficiarios canjeados y montos abonados. El permiso
 * no habilita la adquisición, cancelación o canje de credenciales.
 *
 * @note La fase 00 establece la revocación de EXECUTE por defecto para las
 * rutinas creadas por rv_owner; este archivo únicamente concede los permisos
 * enumerados.
 *
 * @see specs/actors-commerce/reportes-promociones/spec.md
 *
 * @see database/03_reglas/reportes-promociones.sql
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Consultar desempeño por edición (RP-2).
 *
 * @role rol_comercio, rol_guia
 *
 * @privilege EXECUTE
 *
 * @details Permite consultar cantidades de credenciales por estado efectivo,
 * cupos canjeados y montos abonados de las ediciones vinculadas al actor. No
 * permite leer credenciales individuales de otros actores ni modificar sus
 * estados mediante este permiso.
 *
 * @security La identidad se resuelve mediante fn_actor_experiencias() según
 * el rol actual.
 *
 * @see fn_desempeno_experiencias
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_desempeno_experiencias() TO rol_comercio, rol_guia;