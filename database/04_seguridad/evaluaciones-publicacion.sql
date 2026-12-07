-- ============================================================
/**
 * @file database/04_seguridad/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Define los privilegios para consultar objetivos y publicar
 * evaluaciones de rutas e hitos.
 * @spec SDD-TP-01
 *
 * @role rol_visitante
 *
 * @privileges rol_visitante
 * 1. sp_publicar_evaluacion_ruta(INTEGER,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT)
 * 2. sp_publicar_evaluacion_hito(INTEGER,VARCHAR,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT)
 * 3. fn_consultar_objetivos_evaluacion()
 *
 * @pre Las rutinas de la fase 03 y los roles del esquema deben
 * existir.
 *
 * @details Implementa la frontera de ejecución de HU-22. La
 * publicación se realiza a partir de un recorrido y la consulta
 * recupera sus objetivos de evaluación.
 *
 * @security La identidad del visitante se resuelve en las rutinas. La
 * pertenencia del recorrido y las reglas de integridad de la
 * evaluación se comprueban en la fase 03; no se conceden escrituras
 * directas.
 *
 * EXECUTE habilita la invocación de la firma indicada. No concede
 * privilegios directos sobre las tablas ni reemplaza las
 * comprobaciones internas de identidad, pertenencia o competencia.
 *
 * @see database/00_esquema.sql
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Prioriza rutasvzla y pg_catalog para resolver las firmas
 * sin calificar.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la publicación de evaluaciones sobre rutas e hitos.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details Ambos procedimientos reciben el recorrido, la clave natural
 * del objetivo, la calificación, el índice de seguridad y la opinión.
 * La firma de hito incluye además la parroquia. El código de reseña se
 * devuelve mediante un parámetro OUT, excluido de la firma de
 * identidad.
 *
 * @security fn_nueva_evaluacion() verifica la pertenencia del
 * recorrido y que haya terminado; fn_verificar_evaluacion() comprueba
 * las condiciones de integridad del objetivo asociado. El permiso
 * EXECUTE no sustituye esas comprobaciones.
 *
 * @see sp_publicar_evaluacion_ruta
 *
 * @see sp_publicar_evaluacion_hito
 *
 * @see fn_nueva_evaluacion
 *
 * @see fn_verificar_evaluacion
 */
GRANT EXECUTE ON PROCEDURE sp_publicar_evaluacion_ruta(INTEGER,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT),sp_publicar_evaluacion_hito(INTEGER,VARCHAR,VARCHAR,VARCHAR,VARCHAR,INTEGER,INTEGER,TEXT) TO rol_visitante;

/**
 * @brief Autoriza la consulta de los recorridos y objetivos propios
 * para HU-22.
 *
 * @role rol_visitante
 *
 * @privilege EXECUTE
 *
 * @details La función construye un resultado JSONB con los recorridos,
 * sus rutas e hitos y la información de elegibilidad y reseñas
 * existentes que utiliza el formulario de publicación.
 *
 * @security La rutina resuelve la identidad mediante
 * fn_visitante_actual(); el rol por sí solo no acredita la identidad
 * de la cuenta. No habilita la lectura directa de recorridos de
 * terceros ni autoriza por sí sola la publicación.
 *
 * @see fn_consultar_objetivos_evaluacion
 */
GRANT EXECUTE ON FUNCTION fn_consultar_objetivos_evaluacion() TO rol_visitante;