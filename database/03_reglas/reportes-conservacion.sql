-- ============================================================
/**
 * @file database/03_reglas/reportes-conservacion.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de reportes conservacion.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 * @spec SDD-TP-08
 */
-- ============================================================

-- ==========================================
-- RP-1: conservación e incidencias por territorio.
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------------------------
/**
 * @brief Calcula indicadores de conservación e incidencias en el territorio de competencia
 * (RP-1).
 * @spec SDD-TP-08
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @return JSONB. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: hito, competencia, incidencia, fn_territorio_incidencia.
 * Delega comprobaciones o cálculos en fn_ente_actual, fn_estado_incidencia_vigente,
 * fn_territorio_incidencia.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_ente_actual. Fija search_path a rutasvzla, pg_temp.
 * @note La fase 04 asigna rv_reader como propietario; las lecturas de competencia e
 * incidencia quedan sujetas a RLS.
 * @see fn_ente_actual
 * @see fn_estado_incidencia_vigente
 * @see fn_territorio_incidencia
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * return Resultado de tipo JSONB.
 * security Comprueba identidad o autorización mediante fn_ente_actual.
 */
CREATE FUNCTION fn_reporte_conservacion(p_estado VARCHAR,p_municipio VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_ente VARCHAR:=fn_ente_actual();
    v_disponibles BIGINT;
    v_en_restauracion BIGINT;
    v_clausurados BIGINT;
    v_cerrados BIGINT;
    v_activas BIGINT;
    v_criticas BIGINT;
    v_dias NUMERIC;
BEGIN
    -- Por pasos, sin subconsultas en el SELECT ni WITH. La función es de rv_reader: lee
    -- las tablas directamente para que la política RLS de competencia e incidencia aplique.
    -- Hitos del territorio de competencia, por estado operativo.
    SELECT count(*) FILTER (WHERE h.estado_operativo='disponible'),
           count(*) FILTER (WHERE h.estado_operativo='en restauración'),
           count(*) FILTER (WHERE h.estado_operativo='clausurado temporalmente'),
           count(*) FILTER (WHERE h.estado_operativo='cerrado permanentemente')
    INTO v_disponibles,v_en_restauracion,v_clausurados,v_cerrados
    FROM hito h JOIN competencia t USING(nombre_estado,nombre_municipio)
    WHERE t.rif_institucional=v_ente AND (p_estado IS NULL OR t.nombre_estado=p_estado)
        AND (p_municipio IS NULL OR t.nombre_municipio=p_municipio);
    -- Incidencias que afectan el territorio, con su estado vigente.
    SELECT count(*) FILTER (WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'),
           count(*) FILTER (WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'
                            AND i.nivel_severidad='crítico'),
           avg(i.fecha_cierre-i.fecha_hora_deteccion::date)
               FILTER (WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='resuelta')
    INTO v_activas,v_criticas,v_dias
    FROM incidencia i
    WHERE EXISTS (SELECT 1 FROM fn_territorio_incidencia(i.numero_reporte) a
                  JOIN competencia t USING(nombre_estado,nombre_municipio)
                  WHERE t.rif_institucional=v_ente AND (p_estado IS NULL OR t.nombre_estado=p_estado)
                      AND (p_municipio IS NULL OR t.nombre_municipio=p_municipio));
    RETURN jsonb_build_object(
        'disponibles',v_disponibles,
        'en_restauracion',v_en_restauracion,
        'clausurados_temporalmente',v_clausurados,
        'cerrados_permanentemente',v_cerrados,
        'incidencias_activas',v_activas,
        'incidencias_criticas',v_criticas,
        'dias_promedio_resolucion',v_dias);
END;
$$;

/**
 * @brief Enumera el territorio consultable por la institución para RP-1.
 * @spec SDD-TP-08
 * @return JSONB. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: competencia. Delega comprobaciones o cálculos en
 * fn_ente_actual. Agrega registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_ente_actual. Fija search_path a rutasvzla, pg_temp.
 * @note La fase 04 asigna rv_reader como propietario; las lecturas de competencia e
 * incidencia quedan sujetas a RLS.
 * @see fn_ente_actual
 *
 * @note Documentación previa conservada:
 * return JSONB de claves territoriales para filtrar RP-1.
 * security No acepta RIF del cliente ni devuelve otras instituciones.
 */
CREATE FUNCTION fn_consultar_territorio_conservacion() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_ente VARCHAR := fn_ente_actual();
    v_territorio JSONB;
BEGIN
    SELECT coalesce(jsonb_agg(jsonb_build_object('nombre_estado',c.nombre_estado,'nombre_municipio',c.nombre_municipio)
        ORDER BY c.nombre_estado,c.nombre_municipio),'[]'::jsonb)
    INTO v_territorio
    FROM competencia c WHERE c.rif_institucional=v_ente;
    RETURN v_territorio;
END;
$$;
