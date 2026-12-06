-- ============================================================
/**
 * @file database/03_reglas/reportes-afluencia.sql
 * @author Sebastián Armas
 * @brief Consulta de afluencia y calidad percibida por ruta.
 * @note Capacidad sin tablas propias: solo lee tablas de otras capacidades.
 * @spec SDD-MR-07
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
 * @brief Calcula indicadores de afluencia y calidad percibida por ruta (RP-3).
 * @spec SDD-MR-07
 * @param p_estado Nombre del estado (VARCHAR DEFAULT NULL).
 * @param p_municipio Nombre del municipio (VARCHAR DEFAULT NULL).
 * @param p_desde desde (DATE DEFAULT NULL).
 * @param p_hasta hasta (DATE DEFAULT NULL).
 * @return TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR,
 * tipo_ruta VARCHAR, iniciados INTEGER, completados INTEGER, abandonados INTEGER,
 * porcentaje_finalizacion NUMERIC, evaluaciones INTEGER, calificacion_promedio NUMERIC,
 * seguridad_promedio NUMERIC, hito_mas_visitado VARCHAR, visitas_hito INTEGER). Resultado
 * según los parámetros de la rutina.
 * @details Orígenes consultados: ruta_turistica, competencia, ruta_dinamica, pertenece_a,
 * recorrido, sobre, evalua_ruta, evaluacion_experiencia, transita, conforma. Delega
 * comprobaciones o cálculos en fn_ente_actual, fn_funcionario_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_ente_actual, fn_funcionario_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception insufficient_privilege Rol no autorizado.
 * @exception invalid_parameter_value La fecha inicial del rango es posterior a la final..
 * @see fn_ente_actual
 * @see fn_funcionario_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado para filtrar, o NULL para todos los de la competencia.
 * param[in] p_municipio Municipio para filtrar, o NULL para todos.
 * param[in] p_desde Primer día del rango, o NULL sin límite.
 * param[in] p_hasta Último día del rango, o NULL sin límite.
 * return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR,
 * nombre_ruta VARCHAR, tipo_ruta VARCHAR, iniciados INTEGER, completados INTEGER, abandonados
 * INTEGER, porcentaje_finalizacion NUMERIC, evaluaciones INTEGER, calificacion_promedio
 * NUMERIC, seguridad_promedio NUMERIC, hito_mas_visitado VARCHAR, visitas_hito INTEGER).
 * throws 42501: la cuenta no es del ente ni de un funcionario, según el rol.
 * throws 22023: el rango de fechas está invertido.
 * security Resuelve la identidad mediante fn_ente_actual o fn_funcionario_actual, según
 * el rol de la sesión, como sp_reportar_incidencia. El funcionario ve la
 * competencia del ente al que pertenece (`pertenece_a`).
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
    -- Las rutas de la competencia del ente, sin las dinámicas privadas.
    c_rutas CURSOR FOR
        SELECT ru.nombre_estado AS re, ru.nombre_municipio AS rm, ru.nombre_ruta AS rn,
               CASE WHEN d.nombre_ruta IS NULL THEN 'fija' ELSE 'dinámica' END::VARCHAR AS tipo
        FROM ruta_turistica ru
        JOIN competencia c ON c.nombre_estado = ru.nombre_estado AND c.nombre_municipio = ru.nombre_municipio
        LEFT JOIN ruta_dinamica d ON d.nombre_estado = ru.nombre_estado AND d.nombre_municipio = ru.nombre_municipio
                                 AND d.nombre_ruta = ru.nombre_ruta
        WHERE c.rif_institucional = v_ente
          AND (p_estado IS NULL OR ru.nombre_estado = p_estado)
          AND (p_municipio IS NULL OR ru.nombre_municipio = p_municipio)
          AND d.visibilidad IS DISTINCT FROM 'privada'
        ORDER BY ru.nombre_estado, ru.nombre_municipio, ru.nombre_ruta;
    r RECORD;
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
    -- Un renglón por ruta con un cursor explícito: para cada ruta, cada dato del reporte
    -- se calcula con su propio SELECT … INTO, sin subconsultas en el SELECT ni en el FROM.
    FOR r IN c_rutas LOOP
        nombre_estado := r.re;
        nombre_municipio := r.rm;
        nombre_ruta := r.rn;
        tipo_ruta := r.tipo;
        -- Criterio 1: recorridos iniciados en el rango, completados y abandonados.
        SELECT count(*), count(*) FILTER (WHERE rc.estado_recorrido = 'completado'),
               count(*) FILTER (WHERE rc.estado_recorrido = 'abandonado')
        INTO iniciados, completados, abandonados
        FROM recorrido rc
        JOIN sobre so ON so.id_recorrido = rc.id_recorrido
        WHERE so.nombre_estado = r.re AND so.nombre_municipio = r.rm AND so.nombre_ruta = r.rn
          AND (p_desde IS NULL OR rc.fecha_hora_inicio::DATE >= p_desde)
          AND (p_hasta IS NULL OR rc.fecha_hora_inicio::DATE <= p_hasta);
        porcentaje_finalizacion := CASE WHEN iniciados > 0 THEN round(100.0 * completados / iniciados, 2) END;
        -- Criterio 2: promedio de calificación y de índice de seguridad.
        SELECT count(*), round(avg(e.calificacion), 2), round(avg(e.indice_seguridad), 2)
        INTO evaluaciones, calificacion_promedio, seguridad_promedio
        FROM evalua_ruta er
        JOIN evaluacion_experiencia e ON e.codigo_resena = er.codigo_resena
        WHERE er.nombre_estado = r.re AND er.nombre_municipio = r.rm AND er.nombre_ruta = r.rn
          AND (p_desde IS NULL OR e.fecha_emision >= p_desde)
          AND (p_hasta IS NULL OR e.fecha_emision <= p_hasta);
        -- Criterio 4: el hito con más pasos; si empatan, el de menor orden en la ruta.
        hito_mas_visitado := NULL;
        visitas_hito := NULL;
        SELECT t.nombre_hito, count(*)
        INTO hito_mas_visitado, visitas_hito
        FROM recorrido rc
        JOIN sobre so ON so.id_recorrido = rc.id_recorrido
        JOIN transita t ON t.id_recorrido = rc.id_recorrido
        LEFT JOIN conforma co ON co.estado_ruta = so.nombre_estado AND co.municipio_ruta = so.nombre_municipio
                             AND co.nombre_ruta = so.nombre_ruta
                             AND co.estado_hito = t.nombre_estado AND co.municipio_hito = t.nombre_municipio
                             AND co.parroquia_hito = t.nombre_parroquia AND co.nombre_hito = t.nombre_hito
        WHERE so.nombre_estado = r.re AND so.nombre_municipio = r.rm AND so.nombre_ruta = r.rn
          AND (p_desde IS NULL OR rc.fecha_hora_inicio::DATE >= p_desde)
          AND (p_hasta IS NULL OR rc.fecha_hora_inicio::DATE <= p_hasta)
        GROUP BY t.nombre_estado, t.nombre_municipio, t.nombre_parroquia, t.nombre_hito, co.orden
        ORDER BY count(*) DESC, co.orden NULLS LAST, t.nombre_hito
        LIMIT 1;
        RETURN NEXT;
    END LOOP;
END;
$$;

-- ------------------------------------------
-- V21: el reporte dice a nombre de qué institución se consulta y ofrece como filtro los
-- municipios de su competencia (criterio 5). Misma identidad que fn_reporte_afluencia:
-- el ente o el ente al que pertenece el funcionario.
-- ------------------------------------------------------------
/**
 * @brief Devuelve la denominación del ente y los municipios de su competencia.
 * @spec SDD-MR-07
 * @return TABLE (denominacion VARCHAR, nombre_estado VARCHAR, nombre_municipio VARCHAR).
 * Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: pertenece_a, ente_publico, competencia. Delega
 * comprobaciones o cálculos en fn_ente_actual, fn_funcionario_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_ente_actual, fn_funcionario_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception insufficient_privilege Rol no autorizado.
 * @see fn_ente_actual
 * @see fn_funcionario_actual
 *
 * @note Documentación previa conservada:
 * return Resultado de tipo TABLE (denominacion VARCHAR, nombre_estado VARCHAR,
 * nombre_municipio VARCHAR).
 * throws 42501: la cuenta no es del ente ni de un funcionario, según el rol.
 * security Resuelve la identidad mediante fn_ente_actual o fn_funcionario_actual, según
 * el rol de la sesión.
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
