-- HU-06. V04 comparte el catálogo de rutas fijas y dinámicas públicas con Promociones.
CREATE FUNCTION rutasvzla.fn_valoraciones_ruta(p_estado varchar,p_municipio varchar,p_ruta varchar)
RETURNS TABLE (codigo_resena varchar,autor text,calificacion integer,indice_seguridad integer,
    fecha_emision date,opinion_textual text,recorrido_verificado boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- El catálogo comprueba la identidad del visitante, incluso cuando no hay reseñas.
    IF NOT EXISTS (SELECT FROM fn_rutas_para_promociones() r
        WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=(p_estado,p_municipio,p_ruta)) THEN
        RAISE EXCEPTION 'La ruta no está disponible' USING ERRCODE='P0002';
    END IF;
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
