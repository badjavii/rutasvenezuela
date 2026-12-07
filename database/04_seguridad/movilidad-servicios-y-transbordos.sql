-- ============================================================
/**
 * @file database/04_seguridad/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Autoriza las consultas de servicios comerciales y paradas de
 * transbordo durante una ruta turística.
 * @spec SDD-MR-06
 *
 * @role PUBLIC, rol_visitante
 *
 * @privileges rol_visitante
 * 1. fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
 * NUMERIC, NUMERIC)
 * 2. fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados.
 *
 * @details HU-04 y HU-05. Las consultas recuperan servicios cercanos y
 * estimaciones de llegada, o paradas de la ruta con conectividad e
 * incidencias. No constituyen operaciones de mantenimiento.
 *
 * @security Las funciones SECURITY DEFINER comprueban la identidad del
 * visitante y la visibilidad de la ruta mediante fn_visitante_actual() y
 * fn_ruta_visible().
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note fn_distancia_m, fn_distancia_servicio y fn_puntos_ruta son
 * auxiliares internos, al igual que fn_ruta_visible de rutas-gestion.
 * Las vistas v_punto_ruta*, v_comercio_* y v_parada_* no reciben SELECT
 * en este archivo.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/movilidad-servicios-y-transbordos.sql
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Resuelve las firmas sin calificación de esquema mediante
 * rutasvzla, public, extensions. No modifica el search_path definido
 * dentro de las rutinas.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Autoriza la consulta de servicios comerciales próximos a una
 * ruta.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_visitante)
 *
 * @details La firma incluye la clave de la ruta, categoría comercial,
 * modo de transporte y coordenadas actuales opcionales. La función
 * estima distancias y tiempos y recupera horarios de los comercios
 * seleccionados.
 *
 * @security Se comprueba la visibilidad de la ruta incluso si el modo de
 * desplazamiento se proporciona explícitamente. Las vistas auxiliares
 * permanecen fuera del contrato de acceso directo.
 *
 * @see fn_servicios_en_ruta
 */
REVOKE ALL ON FUNCTION fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, NUMERIC) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_servicios_en_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, NUMERIC, NUMERIC) TO rol_visitante;

/**
 * @brief Autoriza la consulta de paradas y disponibilidad de transbordo.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_visitante)
 *
 * @details Recibe la clave natural de la ruta y devuelve sus paradas
 * ordenadas, datos viales, conectividad e incidencias relacionadas. La
 * disponibilidad se calcula según el estado de la vía.
 *
 * @security La función verifica la identidad y visibilidad de la ruta
 * antes de recuperar las paradas. El permiso no habilita la modificación
 * de vías, tramos, paradas o incidencias.
 *
 * @see fn_paradas_transbordo
 */
REVOKE ALL ON FUNCTION fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_paradas_transbordo(VARCHAR, VARCHAR, VARCHAR) TO rol_visitante;