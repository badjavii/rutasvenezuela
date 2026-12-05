-- ============================================================
/**
 * @file database/03_reglas/reportes-afluencia.sql
 * @author Sebastián Armas
 * @brief Consulta de afluencia y calidad percibida por ruta.
 * @note Capacidad sin tablas propias: solo lee tablas de otras capacidades.
 */
-- ============================================================

-- 03_reglas/reportes-afluencia.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/reportes-afluencia/spec.md
-- RP-3, para el ente público o su funcionario. Las tablas que lee están en la sección 8
-- de la spec.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- RP-3: por cada ruta de los municipios de la competencia del ente (criterio 5), sin
-- las dinámicas privadas (criterio 6): recorridos iniciados (incluidos los que siguen
-- en curso), completados, abandonados y el porcentaje de finalización (criterio 1);
-- el promedio de calificación y de índice de seguridad de todas sus evaluaciones
-- (criterio 2); y el hito con más pasos en `transita` (criterio 4). El rango de fechas
-- se aplica a la hora de inicio del recorrido y a la fecha de emisión de la
-- evaluación (criterio 3).
-- ------------------------------------------------------------
/**
 * @brief Reporta la afluencia y la calidad percibida de las rutas de la competencia.
 * @param[in] p_estado Estado para filtrar, o NULL para todos los de la competencia.
 * @param[in] p_municipio Municipio para filtrar, o NULL para todos.
 * @param[in] p_desde Primer día del rango, o NULL sin límite.
 * @param[in] p_hasta Último día del rango, o NULL sin límite.
 * @return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, tipo_ruta VARCHAR, iniciados INTEGER, completados INTEGER, abandonados INTEGER, porcentaje_finalizacion NUMERIC, evaluaciones INTEGER, calificacion_promedio NUMERIC, seguridad_promedio NUMERIC, hito_mas_visitado VARCHAR, visitas_hito INTEGER).
 * @throws 42501: la cuenta no es del ente ni de un funcionario, según el rol.
 * @throws 22023: el rango de fechas está invertido.
 * @security Resuelve la identidad mediante fn_ente_actual o fn_funcionario_actual, según
 *           el rol de la sesión, como sp_reportar_incidencia. El funcionario ve la
 *           competencia del ente al que pertenece (`pertenece_a`).
 */
CREATE FUNCTION fn_reporte_afluencia(p_estado VARCHAR DEFAULT NULL, p_municipio VARCHAR DEFAULT NULL,
                                     p_desde DATE DEFAULT NULL, p_hasta DATE DEFAULT NULL)
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, tipo_ruta VARCHAR,
               iniciados INTEGER, completados INTEGER, abandonados INTEGER, porcentaje_finalizacion NUMERIC,
               evaluaciones INTEGER, calificacion_promedio NUMERIC, seguridad_promedio NUMERIC,
               hito_mas_visitado VARCHAR, visitas_hito INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_ente ente_publico.rif_institucional%TYPE;
BEGIN
    -- Comprobar la identidad del actor según el rol de la sesión.
    CASE current_setting('role', true)
        WHEN 'rol_ente' THEN
            v_ente := fn_ente_actual();
        WHEN 'rol_funcionario' THEN
            SELECT pa.rif_institucional INTO v_ente
            FROM pertenece_a pa
            WHERE pa.cedula_funcionario = fn_funcionario_actual();
        ELSE
            RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE = 'insufficient_privilege';
    END CASE;
    IF p_desde > p_hasta THEN
        RAISE EXCEPTION 'La fecha inicial del rango es posterior a la final.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    RETURN QUERY
        WITH rutas AS (
            SELECT r.nombre_estado AS re, r.nombre_municipio AS rm, r.nombre_ruta AS rn,
                   CASE WHEN d.nombre_ruta IS NULL THEN 'fija' ELSE 'dinámica' END AS tipo
            FROM ruta_turistica r
            JOIN competencia c ON c.nombre_estado = r.nombre_estado AND c.nombre_municipio = r.nombre_municipio
            LEFT JOIN ruta_dinamica d ON d.nombre_estado = r.nombre_estado AND d.nombre_municipio = r.nombre_municipio
                                     AND d.nombre_ruta = r.nombre_ruta
            WHERE c.rif_institucional = v_ente
              AND (p_estado IS NULL OR r.nombre_estado = p_estado)
              AND (p_municipio IS NULL OR r.nombre_municipio = p_municipio)
              AND d.visibilidad IS DISTINCT FROM 'privada'
        ), recorridos AS (
            SELECT s.nombre_estado AS re, s.nombre_municipio AS rm, s.nombre_ruta AS rn,
                   r.id_recorrido, r.estado_recorrido
            FROM recorrido r
            JOIN sobre s ON s.id_recorrido = r.id_recorrido
            WHERE (p_desde IS NULL OR r.fecha_hora_inicio::DATE >= p_desde)
              AND (p_hasta IS NULL OR r.fecha_hora_inicio::DATE <= p_hasta)
        ), afluencia AS (
            SELECT rc.re, rc.rm, rc.rn, count(*) AS ini,
                   count(*) FILTER (WHERE rc.estado_recorrido = 'completado') AS comp,
                   count(*) FILTER (WHERE rc.estado_recorrido = 'abandonado') AS aban
            FROM recorridos rc
            GROUP BY rc.re, rc.rm, rc.rn
        ), calidad AS (
            SELECT er.nombre_estado AS re, er.nombre_municipio AS rm, er.nombre_ruta AS rn, count(*) AS n,
                   avg(e.calificacion) AS cal, avg(e.indice_seguridad) AS seg
            FROM evalua_ruta er
            JOIN evaluacion_experiencia e ON e.codigo_resena = er.codigo_resena
            WHERE (p_desde IS NULL OR e.fecha_emision >= p_desde)
              AND (p_hasta IS NULL OR e.fecha_emision <= p_hasta)
            GROUP BY er.nombre_estado, er.nombre_municipio, er.nombre_ruta
        ), visitas AS (
            -- El hito con más pasos; si empatan, el de menor orden en la ruta.
            SELECT DISTINCT ON (rc.re, rc.rm, rc.rn) rc.re, rc.rm, rc.rn, t.nombre_hito AS hn, count(*) AS veces
            FROM recorridos rc
            JOIN transita t ON t.id_recorrido = rc.id_recorrido
            LEFT JOIN conforma co ON co.estado_ruta = rc.re AND co.municipio_ruta = rc.rm AND co.nombre_ruta = rc.rn
                                 AND co.estado_hito = t.nombre_estado AND co.municipio_hito = t.nombre_municipio
                                 AND co.parroquia_hito = t.nombre_parroquia AND co.nombre_hito = t.nombre_hito
            GROUP BY rc.re, rc.rm, rc.rn, t.nombre_estado, t.nombre_municipio, t.nombre_parroquia, t.nombre_hito, co.orden
            ORDER BY rc.re, rc.rm, rc.rn, count(*) DESC, co.orden NULLS LAST, t.nombre_hito
        )
        SELECT ru.re, ru.rm, ru.rn, ru.tipo::VARCHAR,
               COALESCE(a.ini, 0)::INTEGER, COALESCE(a.comp, 0)::INTEGER, COALESCE(a.aban, 0)::INTEGER,
               CASE WHEN a.ini > 0 THEN round(100.0 * a.comp / a.ini, 2) END,
               COALESCE(q.n, 0)::INTEGER, round(q.cal, 2), round(q.seg, 2),
               v.hn, v.veces::INTEGER
        FROM rutas ru
        LEFT JOIN afluencia a ON (a.re, a.rm, a.rn) = (ru.re, ru.rm, ru.rn)
        LEFT JOIN calidad q ON (q.re, q.rm, q.rn) = (ru.re, ru.rm, ru.rn)
        LEFT JOIN visitas v ON (v.re, v.rm, v.rn) = (ru.re, ru.rm, ru.rn)
        ORDER BY ru.re, ru.rm, ru.rn;
END;
$$;

-- ------------------------------------------
-- V21: el reporte dice a nombre de qué institución se consulta y ofrece como filtro los
-- municipios de su competencia (criterio 5). Misma identidad que fn_reporte_afluencia:
-- el ente o el ente al que pertenece el funcionario.
-- ------------------------------------------------------------
/**
 * @brief Devuelve la denominación del ente y los municipios de su competencia.
 * @return Resultado de tipo TABLE (denominacion VARCHAR, nombre_estado VARCHAR, nombre_municipio VARCHAR).
 * @throws 42501: la cuenta no es del ente ni de un funcionario, según el rol.
 * @security Resuelve la identidad mediante fn_ente_actual o fn_funcionario_actual, según
 *           el rol de la sesión.
 */
CREATE FUNCTION fn_competencia_afluencia()
RETURNS TABLE (denominacion VARCHAR, nombre_estado VARCHAR, nombre_municipio VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_ente ente_publico.rif_institucional%TYPE;
BEGIN
    -- Comprobar la identidad del actor según el rol de la sesión.
    CASE current_setting('role', true)
        WHEN 'rol_ente' THEN
            v_ente := fn_ente_actual();
        WHEN 'rol_funcionario' THEN
            SELECT pa.rif_institucional INTO v_ente
            FROM pertenece_a pa
            WHERE pa.cedula_funcionario = fn_funcionario_actual();
        ELSE
            RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE = 'insufficient_privilege';
    END CASE;
    RETURN QUERY
        SELECT e.denominacion, c.nombre_estado, c.nombre_municipio
        FROM ente_publico e
        JOIN competencia c ON c.rif_institucional = e.rif_institucional
        WHERE e.rif_institucional = v_ente
        ORDER BY c.nombre_estado, c.nombre_municipio;
END;
$$;
