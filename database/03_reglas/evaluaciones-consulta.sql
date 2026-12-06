/**
 * @file database/03_reglas/evaluaciones-consulta.sql
 * @brief Reglas y consultas de evaluaciones consulta.
 * @spec SDD-AC-05
 */

-- HU-06. Usa la misma visibilidad de rutas que las consultas de V04 (fn_ruta_visible).
/**
 * @brief Devuelve valoraciones de una ruta visible para el visitante.
 * @spec SDD-AC-05
 * @param p_estado Nombre del estado (varchar).
 * @param p_municipio Nombre del municipio (varchar).
 * @param p_ruta Nombre de la ruta turística (varchar).
 * @return TABLE (codigo_resena varchar,autor text,calificacion integer,indice_seguridad
 * integer, fecha_emision date,opinion_textual text,recorrido_verificado boolean). Resultado
 * según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: evalua_ruta, evaluacion_experiencia, respaldada_por,
 * realiza, visitante. Delega comprobaciones o cálculos en fn_ruta_visible,
 * fn_visitante_actual.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_ruta_visible
 * @see fn_visitante_actual
 */
CREATE FUNCTION rutasvzla.fn_valoraciones_ruta(p_estado varchar,p_municipio varchar,p_ruta varchar)
RETURNS TABLE (codigo_resena varchar,autor text,calificacion integer,indice_seguridad integer,
    fecha_emision date,opinion_textual text,recorrido_verificado boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprueba la identidad del visitante y que la ruta sea suya, fija o pública, incluso
    -- cuando no hay reseñas. Si no la puede ver, fn_ruta_visible responde no_data_found.
    PERFORM fn_ruta_visible(p_estado,p_municipio,p_ruta,fn_visitante_actual(),NULL,NULL);
    RETURN QUERY
        SELECT e.codigo_resena,concat_ws(' ',v.nombres,v.apellidos),e.calificacion,e.indice_seguridad,
            e.fecha_emision,e.opinion_textual,e.recorrido_verificado
        FROM evalua_ruta objetivo
        JOIN evaluacion_experiencia e ON e.codigo_resena=objetivo.codigo_resena
        JOIN respaldada_por b ON b.codigo_resena=e.codigo_resena
        JOIN realiza a ON a.id_recorrido=b.id_recorrido
        JOIN visitante v ON v.cedula_pasaporte=a.cedula_pasaporte
        WHERE (objetivo.nombre_estado,objetivo.nombre_municipio,objetivo.nombre_ruta)=(p_estado,p_municipio,p_ruta);
END;
$$;
