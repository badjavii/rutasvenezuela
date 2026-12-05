-- ============================================================
/**
 * @file database/05_datos/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Cinco evaluaciones de demostración respaldadas por tres recorridos.
 * @note Cada viaje completo respalda ruta e hito; el abandonado solo hito.
 * RR-94 a RR-100: conservar historial, fecha y verificación coherentes.
 */
-- ============================================================
SET LOCAL search_path TO rutasvzla, pg_catalog;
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
        -- Una evaluación del hito efectivamente transitado.
        v_indice := v_indice+1;
        v_codigo := 'DEMO-J-'||v_indice;
        INSERT INTO evaluacion_experiencia VALUES(v_codigo,4,4,'Opinión ficticia del hito',v_viaje.fecha_hora_fin::date,v_viaje.estado_recorrido='completado');
        INSERT INTO respaldada_por VALUES(v_codigo,v_viaje.id_recorrido);
        INSERT INTO evalua_hito VALUES(v_codigo,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración');

        -- Una reseña de ruta solo para viajes completos.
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
