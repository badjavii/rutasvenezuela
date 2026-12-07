-- ============================================================
/**
 * @file database/05_datos/evaluaciones-publicacion.sql
 *
 * @author Javier Otero
 *
 * @brief Genera evaluaciones de hitos y rutas respaldadas por
 * recorridos.
 *
 * @spec SDD-TP-01
 *
 * @dataset Cinco reseñas en la carga prevista: tres de hito y dos de
 * ruta.
 *
 * @source Calificaciones, índices de seguridad y opiniones ficticios;
 * fecha de emisión derivada del fin del recorrido.
 *
 * @dependencies demo-dependencias-javier.sql (tres recorridos de
 * DEMO-J-V), rutas-gestion.sql y patrimonio-hitos.sql.
 *
 * @tables evaluacion_experiencia, respaldada_por, evalua_hito,
 * evalua_ruta
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details Cada recorrido de la selección respalda una evaluación del
 * hito inicial. Solo los completados respaldan adicionalmente una
 * evaluación de ruta. La distinción permite demostrar el valor de
 * recorrido_verificado.
 *
 * @security La carga directa de datos no equivale a publicar una reseña
 * mediante una rutina de usuario; se realiza con privilegios de
 * construcción y conserva las restricciones del gestor.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note La cantidad de cinco reseñas supone los tres recorridos
 * originales. Los códigos DEMO-J se generan en orden de inicio y no se
 * manejan conflictos de reinserción.
 *
 * @see specs/territory-heritage/evaluaciones-publicacion/spec.md
 *
 * @see database/05_datos/demo-dependencias-javier.sql
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la carga de datos.
 *
 * @details Prioriza rutasvzla para resolver los objetos no calificados.
 * Los demás esquemas conservan el orden indicado: rutasvzla,
 * pg_catalog. SET LOCAL limita la configuración a la transacción de
 * construcción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza. Esta sentencia no modifica el search_path fijado dentro de
 * las rutinas.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Selección de recorridos y generación de códigos.
 *
 * @details JOIN con realiza y sobre limita la carga a DEMO-J-V y al
 * nombre de la Ruta histórica de Caracas. El orden por inicio define la
 * numeración incremental de las reseñas.
 *
 * El conjunto se obtiene del historial existente; no se limita por un
 * número fijo de recorridos. Los códigos se incrementan según las
 * evaluaciones efectivamente insertadas.
 *
 * @see recorrido
 *
 * @see realiza
 *
 * @see sobre
 */
DO $$
DECLARE
    v_viaje RECORD;
    v_codigo VARCHAR(30);
    v_indice INTEGER := 0;
BEGIN
    FOR v_viaje IN
        SELECT r.* FROM recorrido r JOIN realiza a USING(id_recorrido)
        JOIN sobre s USING(id_recorrido)
        WHERE a.cedula_pasaporte='DEMO-J-V' AND s.nombre_ruta='Ruta histórica de Caracas'
        ORDER BY r.fecha_hora_inicio
    LOOP

        /**
         * @brief Evaluación de hito por recorrido.
         *
         * @details Cada recorrido aporta calificación 4 e índice de
         * seguridad 4, con fecha de emisión igual al día del fin.
         * recorrido_verificado es verdadero únicamente si el recorrido
         * fue completado. Las asociaciones respaldada_por y evalua_hito
         * identifican el recorrido y el hito inicial.
         *
         * Se conserva la fecha civil del fin y la expresión booleana
         * que distingue recorrido completado de abandonado. El INSERT
         * de respaldo precede a la asociación con el objetivo evaluado.
         *
         * @see evaluacion_experiencia
         *
         * @see respaldada_por
         *
         * @see evalua_hito
         */
        v_indice := v_indice+1;
        v_codigo := 'DEMO-J-'||v_indice;
        INSERT INTO evaluacion_experiencia VALUES(v_codigo,4,4,'Opinión ficticia del hito',v_viaje.fecha_hora_fin::date,v_viaje.estado_recorrido='completado');
        INSERT INTO respaldada_por VALUES(v_codigo,v_viaje.id_recorrido);
        INSERT INTO evalua_hito VALUES(v_codigo,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración');

        /**
         * @brief Evaluación adicional de ruta.
         *
         * @details Solo un recorrido completado recibe la reseña de
         * ruta, con calificación 5, índice de seguridad 4 y
         * verificación verdadera. La selección prevista produce dos
         * reseñas de ruta; el abandonado no aporta ninguna.
         *
         * El incremento adicional del índice mantiene códigos
         * diferentes para ambos objetivos. El número final depende de
         * los recorridos seleccionados y de sus estados.
         *
         * @see evalua_ruta
         */
        IF v_viaje.estado_recorrido='completado' THEN
            v_indice := v_indice+1;
            v_codigo := 'DEMO-J-'||v_indice;
            INSERT INTO evaluacion_experiencia VALUES(v_codigo,5,4,'Opinión ficticia de la ruta',v_viaje.fecha_hora_fin::date,true);
            INSERT INTO respaldada_por VALUES(v_codigo,v_viaje.id_recorrido);
            INSERT INTO evalua_ruta VALUES(v_codigo,'Distrito Capital','Libertador','Ruta histórica de Caracas');
        END IF;
    END LOOP;
END;
$$;