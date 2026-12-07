-- ============================================================
/**
 * @file database/04_seguridad/evaluaciones-consulta.sql
 * @brief Habilita la consulta de valoraciones de una ruta turística
 * para el visitante.
 * @spec SDD-AC-05
 *
 * @role rol_visitante
 *
 * @privileges rol_visitante
 * 1. fn_valoraciones_ruta(varchar,varchar,varchar)
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details La función consulta las evaluaciones asociadas a una ruta
 * identificada por estado, municipio y nombre.
 *
 * @security La visibilidad de la ruta se comprueba dentro de la
 * función mediante la identidad del visitante. No se concede acceso
 * general a las relaciones de evaluaciones o visitantes.
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/evaluaciones-consulta.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Permite consultar las valoraciones de una ruta visible.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details La firma recibe los tres componentes de la clave natural de
 * la ruta. Devuelve el código de reseña, nombre del autor,
 * calificación, índice de seguridad, fecha, opinión y condición de
 * recorrido verificado.
 *
 * @security fn_visitante_actual() y fn_ruta_visible() comprueban la
 * identidad y la visibilidad antes de recuperar las valoraciones. La
 * concesión no autoriza consultas directas de datos personales ni
 * permite publicar evaluaciones.
 *
 * @see fn_valoraciones_ruta
 *
 * @see fn_visitante_actual
 *
 * @see fn_ruta_visible
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_valoraciones_ruta(varchar,varchar,varchar) TO rol_visitante;