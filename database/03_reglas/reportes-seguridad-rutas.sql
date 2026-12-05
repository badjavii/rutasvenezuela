-- ============================================================
/**
 * @file database/03_reglas/reportes-seguridad-rutas.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de reportes seguridad rutas.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

-- ==========================================
-- VA-4: semáforo de seguridad de rutas.
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- Sin valoraciones: propuesta de la spec pendiente de ratificación
-- (verde sin incidencias, amarillo con no críticas, rojo con crítica).
-- ------------------------------------------------------------
/**
 * @brief Calcula el semáforo VA-4 para una ruta visible.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_seguridad_ruta(p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_visitante VARCHAR:=fn_visitante_actual();
BEGIN
    IF NOT fn_ruta_visible(p_estado,p_municipio,p_ruta,v_visitante) THEN
        RAISE EXCEPTION 'Ruta no disponible' USING ERRCODE='no_data_found';
    END IF;
    RETURN (WITH hitos AS (
        SELECT estado_hito,municipio_hito,parroquia_hito,nombre_hito
        FROM conforma WHERE (estado_ruta,municipio_ruta,nombre_ruta)=(p_estado,p_municipio,p_ruta)
    ), tramos AS (
        SELECT s.estado_tramo AS nombre_estado,s.municipio_tramo AS nombre_municipio,s.nombre_via,s.numero_tramo
        FROM se_ubica_en s JOIN hitos h USING(estado_hito,municipio_hito,parroquia_hito,nombre_hito)
        UNION
        SELECT e.nombre_estado,e.nombre_municipio,e.nombre_via,e.numero_tramo
        FROM usa u JOIN esta_en e USING(codigo_terminal)
        WHERE (u.nombre_estado,u.nombre_municipio,u.nombre_ruta)=(p_estado,p_municipio,p_ruta)
    ), activas AS (
        SELECT i.numero_reporte,i.nivel_severidad,i.narrativa_evento,i.fecha_hora_deteccion
        FROM incidencia i
        WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'
        AND (EXISTS (SELECT 1 FROM afecta_hito a JOIN hitos h
            ON (a.nombre_estado,a.nombre_municipio,a.nombre_parroquia,a.nombre_hito)=(h.estado_hito,h.municipio_hito,h.parroquia_hito,h.nombre_hito)
            WHERE a.numero_reporte=i.numero_reporte)
          OR EXISTS (SELECT 1 FROM afecta_tramo a JOIN tramos t USING(nombre_estado,nombre_municipio,nombre_via,numero_tramo)
            WHERE a.numero_reporte=i.numero_reporte))
    ), valoraciones AS (
        SELECT avg(e.indice_seguridad) AS promedio,count(*) AS cantidad
        FROM evaluacion_experiencia e JOIN evalua_ruta r USING(codigo_resena)
        WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=(p_estado,p_municipio,p_ruta)
    ), resumen AS (
        SELECT count(*) AS cantidad, count(*) FILTER(WHERE nivel_severidad='crítico') AS criticas,
            coalesce(jsonb_agg(to_jsonb(a) ORDER BY numero_reporte),'[]'::jsonb) AS detalle FROM activas a
    )
    SELECT jsonb_build_object('nivel',CASE WHEN v.promedio<3 OR a.criticas>0 THEN 'rojo'
        WHEN (v.promedio>=4 OR v.cantidad=0) AND a.cantidad=0 THEN 'verde' ELSE 'amarillo' END,
        'promedio_seguridad',v.promedio,'cantidad_valoraciones',v.cantidad,'sin_valoraciones',v.cantidad=0,
        'incidencias_activas',a.detalle) FROM valoraciones v CROSS JOIN resumen a);
END;
$$;
