-- ============================================================
/**
 * @file database/04_seguridad/reportes-seguridad-rutas.sql
 *
 * @author Javier Otero
 *
 * @brief Autoriza al visitante a consultar el semáforo de seguridad de rutas
 * (VA-4).
 *
 * @spec SDD-TP-09
 *
 * @role rol_visitante
 *
 * @privileges
 * rol_visitante:
 * 1. fn_seguridad_ruta
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. La
 * construcción se ejecuta con autoridad suficiente para administrar los
 * privilegios.
 *
 * @details La función reúne valoraciones e incidencias activas de una ruta.
 * El diseño exige resolver la identidad mediante fn_visitante_actual() y
 * comprobar su visibilidad en fn_ruta_visible().
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. La concesión no valida por sí misma la
 * compatibilidad de la llamada interna a fn_ruta_visible(). Se conserva la
 * implementación existente y queda pendiente verificar la incompatibilidad
 * observada en la fase 03.
 *
 * @note La fase 00 establece la revocación de EXECUTE por defecto para las
 * rutinas creadas por rv_owner; este archivo únicamente concede los permisos
 * enumerados.
 *
 * @see specs/territory-heritage/reportes-seguridad-rutas/spec.md
 *
 * @see database/03_reglas/reportes-seguridad-rutas.sql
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
 * @brief Consultar el semáforo de seguridad de una ruta.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details La función recibe la clave natural de la ruta y construye
 * indicadores agregados de seguridad e incidencias activas. La autorización
 * de la ruta corresponde al cuerpo de la función, no a GRANT EXECUTE.
 *
 * @security La identidad del visitante se resuelve dentro de la rutina o de
 * sus auxiliares.
 *
 * @see fn_seguridad_ruta
 */
GRANT EXECUTE ON FUNCTION fn_seguridad_ruta(VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;