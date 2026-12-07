-- ============================================================
/**
 * @file database/tests/fixtures/valoraciones-ruta-prueba.sql
 *
 * @brief Prepara recorridos completados y valoraciones diferenciadas de
 * ruta e hito.
 *
 * @spec SDD-TP-01, SDD-AC-05
 *
 * @fixture Dos recorridos de V-1, dos evaluaciones de Ruta y una
 * evaluación de H1.
 *
 * @scenario Consultar las reseñas de una misma ruta sin incorporar
 * indebidamente la valoración de un hito.
 *
 * @expected V04-R-1 y V04-R-2 quedan respaldadas por recorridos
 * distintos; V04-H evalúa H1 y comparte el primer recorrido como
 * respaldo.
 *
 * @dependencies rutas-valoraciones-base.sql, que prepara V-1, Ruta y
 * los hitos H1 y H2.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner. Los nombres no calificados
 * requieren que el script consumidor resuelva las tablas en rutasvzla.
 *
 * @details El bucle genera dos recorridos con fechas relativas a
 * CURRENT_DATE, dos pasos y cierre como completado. Las reseñas de ruta
 * poseen valores y narrativas diferentes; una reseña adicional de hito
 * permite distinguir el objeto evaluado. No se invocan las rutinas
 * públicas de publicación ni se ejecutan aserciones en este fixture.
 *
 * @security Las inserciones directas se realizan como parte de la
 * preparación autorizada. No implican que los actores funcionales
 * puedan escribir directamente las tablas de evaluaciones.
 *
 * @transaction Las operaciones pertenecen a la transacción del script
 * consumidor. El fixture no abre ni confirma una transacción propia.
 * ROLLBACK revierte las filas y el DDL transaccional creados en ella,
 * pero no restaura los valores consumidos de las secuencias ni elimina
 * las variables del cliente psql.
 *
 * @note No es una carga de 05_datos ni un caso de prueba autónomo. Las
 * aserciones corresponden al script que incluye este archivo. No debe
 * reutilizarse sobre registros de prueba ya existentes sin preparar de
 * nuevo el contexto.
 *
 * @see database/tests/fixtures/rutas-valoraciones-base.sql
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
 *
 * @see database/03_reglas/evaluaciones-consulta.sql
 */
-- ============================================================

/**
 * @brief Generar los dos recorridos y las evaluaciones de prueba.
 *
 * @details El bucle n=1..2 calcula fechas de dos días y un día antes de
 * CURRENT_DATE, respectivamente. RETURNING recupera el identificador de
 * cada recorrido en viaje para reutilizarlo en realiza, sobre, transita
 * y respaldada_por.
 *
 * En ambas iteraciones el recorrido comienza a las 08:00, registra H1 a
 * las 08:15 y H2 a las 09:30, y finaliza a las 10:00 con estado
 * completado. El respaldo de las valoraciones se establece después de
 * cerrar el recorrido.
 *
 * Los códigos V04-R-1 y V04-R-2 se generan concatenando n; los pares
 * numéricos son (4,3) y (5,4). CASE selecciona una narrativa distinta
 * para cada viaje. evalua_ruta identifica la misma ruta en ambas
 * reseñas.
 *
 * La condición n=1 añade V04-H con valores (3,5), respaldada por el
 * primer viaje, y la dirige a H1 mediante evalua_hito. Este registro
 * permite verificar que una consulta de valoraciones de ruta no mezcla
 * las reseñas de otros objetos.
 *
 * @expected En un contexto limpio se insertan dos recorridos
 * completados, cuatro pasos y tres evaluaciones con sus respectivos
 * respaldos y destinos.
 *
 * @see respaldada_por
 *
 * @see evalua_ruta
 *
 * @see evalua_hito
 */
DO $$ DECLARE viaje integer; inicio date; n integer;
BEGIN
    FOR n IN 1..2 LOOP
        inicio := CURRENT_DATE - (3-n);
        INSERT INTO recorrido(fecha_hora_inicio) VALUES (inicio+time '08:00') RETURNING id_recorrido INTO viaje;
        INSERT INTO realiza VALUES (viaje,'V-1');
        INSERT INTO sobre VALUES (viaje,'Test EXP','M','Ruta');
        INSERT INTO transita VALUES (viaje,'Test EXP','M','P','H1',inicio+time '08:15'),
                                   (viaje,'Test EXP','M','P','H2',inicio+time '09:30');
        UPDATE recorrido SET fecha_hora_fin=inicio+time '10:00',estado_recorrido='completado' WHERE id_recorrido=viaje;
        INSERT INTO evaluacion_experiencia VALUES ('V04-R-'||n,3+n,2+n,
            CASE n WHEN 1 THEN 'La plaza estaba tranquila durante la mañana.'
                   ELSE 'En mi segunda visita encontré mejor señalización.' END,inicio,true);
        INSERT INTO respaldada_por VALUES ('V04-R-'||n,viaje);
        INSERT INTO evalua_ruta VALUES ('V04-R-'||n,'Test EXP','M','Ruta');
        IF n=1 THEN
            INSERT INTO evaluacion_experiencia VALUES ('V04-H',3,5,'Opinión del hito.',inicio,true);
            INSERT INTO respaldada_por VALUES ('V04-H',viaje);
            INSERT INTO evalua_hito VALUES ('V04-H','Test EXP','M','P','H1');
        END IF;
    END LOOP;
END $$;