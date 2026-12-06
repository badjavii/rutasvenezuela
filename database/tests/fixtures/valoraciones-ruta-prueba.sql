/**
 * @file database/tests/fixtures/valoraciones-ruta-prueba.sql
 * @brief Prepara valoraciones de ruta para escenarios de consulta.
 * @spec SDD-TP-01, SDD-AC-05
 * @fixture Prepara valoraciones de ruta para escenarios de consulta.
 * @scenario Preparación compartida por los scripts que incluyen este archivo.
 * @expected Las reseñas de prueba quedan disponibles para las aserciones del consumidor.
 * @pre Ejecutar en el contexto del script consumidor, respetando su rol y transacción.
 */

-- Dos recorridos de V-1 por Ruta (rutas-valoraciones-base.sql), cada uno con su reseña.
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
