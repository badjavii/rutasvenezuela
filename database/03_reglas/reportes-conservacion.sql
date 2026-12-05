-- ============================================================
/**
 * @file database/03_reglas/reportes-conservacion.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de reportes conservacion.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

-- ==========================================
-- RP-1: conservación e incidencias por territorio.
-- Responsable: Javier Otero
-- ==========================================
SET search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------------------------
/**
 * @brief Calcula RP-1 restringido a la competencia institucional.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @security Comprueba identidad o autorización mediante fn_ente_actual.
 */
CREATE FUNCTION fn_reporte_conservacion(p_estado VARCHAR,p_municipio VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_ente VARCHAR:=fn_ente_actual();
BEGIN
    RETURN (WITH territorio AS (
        SELECT nombre_estado,nombre_municipio FROM competencia
        WHERE rif_institucional=v_ente AND (p_estado IS NULL OR nombre_estado=p_estado)
            AND (p_municipio IS NULL OR nombre_municipio=p_municipio)
    ), hitos AS (
        SELECT h.estado_operativo FROM hito h JOIN territorio t USING(nombre_estado,nombre_municipio)
    ), incidencias AS (
        SELECT i.numero_reporte,i.nivel_severidad,i.fecha_hora_deteccion,i.fecha_cierre,
            fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion) AS estado
        FROM incidencia i
        WHERE EXISTS (SELECT 1 FROM fn_territorio_incidencia(i.numero_reporte) a JOIN territorio t USING(nombre_estado,nombre_municipio))
    )
    SELECT jsonb_build_object(
        'disponibles',(SELECT count(*) FROM hitos WHERE estado_operativo='disponible'),
        'en_restauracion',(SELECT count(*) FROM hitos WHERE estado_operativo='en restauración'),
        'clausurados_temporalmente',(SELECT count(*) FROM hitos WHERE estado_operativo='clausurado temporalmente'),
        'cerrados_permanentemente',(SELECT count(*) FROM hitos WHERE estado_operativo='cerrado permanentemente'),
        'incidencias_activas',(SELECT count(*) FROM incidencias WHERE estado='activa'),
        'incidencias_criticas',(SELECT count(*) FROM incidencias WHERE estado='activa' AND nivel_severidad='crítico'),
        'dias_promedio_resolucion',(SELECT avg(fecha_cierre-fecha_hora_deteccion::date) FROM incidencias WHERE estado='resuelta')
    ));
END;
$$;

/**
 * @brief Recupera exclusivamente los municipios de competencia del ente actual.
 * @return JSONB de claves territoriales para filtrar RP-1.
 * @security No acepta RIF del cliente ni devuelve otras instituciones.
 */
CREATE FUNCTION fn_consultar_territorio_conservacion() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_ente VARCHAR := fn_ente_actual();
BEGIN
    RETURN (
        SELECT coalesce(jsonb_agg(jsonb_build_object('nombre_estado',c.nombre_estado,'nombre_municipio',c.nombre_municipio)
            ORDER BY c.nombre_estado,c.nombre_municipio),'[]'::jsonb)
        FROM competencia c WHERE c.rif_institucional=v_ente
    );
END;
$$;
