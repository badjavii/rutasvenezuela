-- ============================================================
/**
 * @file database/03_reglas/reportes-seguridad-rutas.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de reportes seguridad rutas.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 * @spec SDD-TP-09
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
 * @brief Calcula indicadores de seguridad de la ruta (VA-4).
 * @spec SDD-TP-09
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @return JSONB. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: evaluacion_experiencia, evalua_ruta, incidencia,
 * afecta_hito, conforma, afecta_tramo, se_ubica_en, esta_en, usa. Delega comprobaciones o
 * cálculos en fn_visitante_actual, fn_ruta_visible, fn_estado_incidencia_vigente. Agrega
 * registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Ruta no disponible.
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 * @see fn_estado_incidencia_vigente
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * param[in] p_ruta Valor de ruta utilizado en la operación.
 * return Resultado de tipo JSONB.
 * throws P0002: registro inexistente.
 * security Comprueba identidad o autorización mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_seguridad_ruta(p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR:=fn_visitante_actual();
    v_promedio NUMERIC;
    v_cantidad BIGINT;
    v_activas BIGINT;
    v_criticas BIGINT;
    v_detalle JSONB;
BEGIN
    IF NOT fn_ruta_visible(p_estado,p_municipio,p_ruta,v_visitante) THEN
        RAISE EXCEPTION 'Ruta no disponible' USING ERRCODE='no_data_found';
    END IF;
    -- Por pasos, sin subconsultas en el SELECT ni WITH.
    -- Valoraciones de la ruta: promedio del índice de seguridad y cantidad.
    SELECT avg(e.indice_seguridad),count(*) INTO v_promedio,v_cantidad
    FROM evaluacion_experiencia e JOIN evalua_ruta r USING(codigo_resena)
    WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=(p_estado,p_municipio,p_ruta);
    -- Incidencias vigentes activas que afectan un hito de la ruta, el tramo de uno de
    -- sus hitos (se_ubica_en) o el tramo de una de sus paradas (esta_en).
    SELECT count(*),count(*) FILTER(WHERE i.nivel_severidad='crítico'),
        coalesce(jsonb_agg(jsonb_build_object('numero_reporte',i.numero_reporte,'nivel_severidad',i.nivel_severidad,
            'narrativa_evento',i.narrativa_evento,'fecha_hora_deteccion',i.fecha_hora_deteccion)
            ORDER BY i.numero_reporte),'[]'::jsonb)
    INTO v_activas,v_criticas,v_detalle
    FROM incidencia i
    WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'
    AND (EXISTS (SELECT 1 FROM afecta_hito a JOIN conforma c
            ON (a.nombre_estado,a.nombre_municipio,a.nombre_parroquia,a.nombre_hito)=(c.estado_hito,c.municipio_hito,c.parroquia_hito,c.nombre_hito)
            WHERE a.numero_reporte=i.numero_reporte
              AND (c.estado_ruta,c.municipio_ruta,c.nombre_ruta)=(p_estado,p_municipio,p_ruta))
      OR EXISTS (SELECT 1 FROM afecta_tramo a
            JOIN se_ubica_en s ON (s.estado_tramo,s.municipio_tramo,s.nombre_via,s.numero_tramo)
                                 =(a.nombre_estado,a.nombre_municipio,a.nombre_via,a.numero_tramo)
            JOIN conforma c USING(estado_hito,municipio_hito,parroquia_hito,nombre_hito)
            WHERE a.numero_reporte=i.numero_reporte
              AND (c.estado_ruta,c.municipio_ruta,c.nombre_ruta)=(p_estado,p_municipio,p_ruta))
      OR EXISTS (SELECT 1 FROM afecta_tramo a
            JOIN esta_en e USING(nombre_estado,nombre_municipio,nombre_via,numero_tramo)
            JOIN usa u USING(codigo_terminal)
            WHERE a.numero_reporte=i.numero_reporte
              AND (u.nombre_estado,u.nombre_municipio,u.nombre_ruta)=(p_estado,p_municipio,p_ruta)));
    RETURN jsonb_build_object('nivel',CASE WHEN v_promedio<3 OR v_criticas>0 THEN 'rojo'
        WHEN (v_promedio>=4 OR v_cantidad=0) AND v_activas=0 THEN 'verde' ELSE 'amarillo' END,
        'promedio_seguridad',v_promedio,'cantidad_valoraciones',v_cantidad,'sin_valoraciones',v_cantidad=0,
        'incidencias_activas',v_detalle);
END;
$$;
