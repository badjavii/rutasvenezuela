-- ============================================================
/**
 * @file database/03_reglas/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Consultas de servicios en una ruta y de paradas de transbordo.
 * @note Capacidad sin tablas propias: solo lee tablas de otras capacidades.
 */
-- ============================================================

-- 03_reglas/movilidad-servicios-y-transbordos.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md
-- HU-04 (servicios en un recorrido) y HU-05 (paradas de transbordo operativas), para
-- el visitante. Las tablas que lee cada consulta están en la sección 8 de la spec.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------------------------
/**
 * @brief Distancia en metros entre dos puntos con latitud, longitud y elevación.
 * @param[in] p_latitud_1 Latitud del primer punto, en grados decimales.
 * @param[in] p_longitud_1 Longitud del primer punto.
 * @param[in] p_elevacion_1 Elevación del primer punto, en metros.
 * @param[in] p_latitud_2 Latitud del segundo punto.
 * @param[in] p_longitud_2 Longitud del segundo punto.
 * @param[in] p_elevacion_2 Elevación del segundo punto.
 * @return Distancia en metros, o NULL si falta un punto.
 * @note HU-04, criterio 6 y sección 8: haversine con radio de 6 371 km para la parte
 *       horizontal h, combinada con la diferencia de elevación: d = √(h² + Δe²). Solo
 *       radians, sin, cos, asin y sqrt, sin tipos espaciales.
 * @security Interna: sin EXECUTE para los roles.
 */
CREATE FUNCTION fn_distancia_m(
    p_latitud_1 NUMERIC, p_longitud_1 NUMERIC, p_elevacion_1 NUMERIC,
    p_latitud_2 NUMERIC, p_longitud_2 NUMERIC, p_elevacion_2 NUMERIC
) RETURNS NUMERIC
LANGUAGE sql IMMUTABLE
AS $$
    SELECT sqrt(
               (2 * 6371000 * asin(least(1, sqrt(
                    sin(radians(p_latitud_2 - p_latitud_1) / 2) ^ 2
                    + cos(radians(p_latitud_1)) * cos(radians(p_latitud_2))
                      * sin(radians(p_longitud_2 - p_longitud_1) / 2) ^ 2)))) ^ 2
               + (p_elevacion_2 - p_elevacion_1) ^ 2
           )::NUMERIC
$$;

-- ------------------------------------------------------------
/**
 * @brief Puntos de la secuencia de una ruta, con la distancia acumulada desde el inicio.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @return Cada hito (su ubicación en registra) o parada (su ubicación en se_localiza)
 *         en orden, con la suma de las distancias entre puntos consecutivos hasta él
 *         (HU-04, criterio 4).
 * @security Interna: sin EXECUTE para los roles.
 */
CREATE FUNCTION fn_puntos_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (orden INTEGER, tipo TEXT, nombre VARCHAR, latitud NUMERIC, longitud NUMERIC,
               elevacion NUMERIC, acumulado_m NUMERIC)
LANGUAGE sql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
    WITH puntos AS (
        SELECT c.orden, 'hito'::TEXT AS tipo, c.nombre_hito AS nombre, r.latitud, r.longitud, r.elevacion
        FROM conforma c
        JOIN registra r ON r.nombre_estado = c.estado_hito AND r.nombre_municipio = c.municipio_hito
                       AND r.nombre_parroquia = c.parroquia_hito AND r.nombre_hito = c.nombre_hito
        WHERE c.estado_ruta = p_estado AND c.municipio_ruta = p_municipio AND c.nombre_ruta = p_ruta
        UNION ALL
        SELECT u.orden, 'parada'::TEXT, p.nombre_parada, s.latitud, s.longitud, s.elevacion
        FROM usa u
        JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal
        JOIN se_localiza s ON s.codigo_terminal = u.codigo_terminal
        WHERE u.nombre_estado = p_estado AND u.nombre_municipio = p_municipio AND u.nombre_ruta = p_ruta
    ), pasos AS (
        SELECT pt.*, fn_distancia_m(lag(pt.latitud) OVER w, lag(pt.longitud) OVER w, lag(pt.elevacion) OVER w,
                                    pt.latitud, pt.longitud, pt.elevacion) AS paso
        FROM puntos pt
        WINDOW w AS (ORDER BY pt.orden)
    )
    SELECT ps.orden, ps.tipo, ps.nombre, ps.latitud, ps.longitud, ps.elevacion,
           COALESCE(sum(ps.paso) OVER (ORDER BY ps.orden), 0)
    FROM pasos ps
    ORDER BY ps.orden
$$;

-- ------------------------------------------
-- HU-04: los comercios de una tipología (criterio 1) a 500 m o menos de algún hito o
-- parada de la ruta (criterio 2), con la distancia y el tiempo de llegada
-- (criterios 3 a 5). Desde el inicio: la distancia acumulada hasta el punto más
-- cercano al comercio, más la de ese punto al comercio. Desde la posición actual
-- (p_latitud y p_longitud): la línea recta horizontal, porque la posición llega sin
-- elevación (sección 8). El modo es la preferencia de la ruta dinámica, o el que
-- elige el visitante en una ruta fija. Sin comercios, la lista viene vacía (criterio 7).
-- ------------------------------------------------------------
/**
 * @brief Lista los servicios de una tipología a lo largo de una ruta, con su tiempo de llegada.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @param[in] p_categoria Tipología: gastronómico, sanitario o alquiler de equipos.
 * @param[in] p_modo Modo de transporte; en una ruta dinámica, NULL usa su preferencia.
 * @param[in] p_latitud Latitud actual del visitante, o NULL para medir desde el inicio.
 * @param[in] p_longitud Longitud actual del visitante, o NULL para medir desde el inicio.
 * @return Resultado de tipo TABLE (rif_juridico VARCHAR, razon_social VARCHAR, punto_cercano VARCHAR, tipo_punto TEXT, distancia_m NUMERIC, tiempo_min NUMERIC, horario JSONB).
 * @note tipo_punto (hito o parada) y horario (los días y horas de disponible) son los
 *       datos que muestra la pestaña Servicios de V04.
 * @throws P0002: la ruta no existe o no se puede consultar.
 * @throws 22023: falta el modo, el modo no existe o la posición está incompleta.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_servicios_en_ruta(
    p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, p_categoria VARCHAR,
    p_modo VARCHAR DEFAULT NULL, p_latitud NUMERIC DEFAULT NULL, p_longitud NUMERIC DEFAULT NULL)
RETURNS TABLE (rif_juridico VARCHAR, razon_social VARCHAR, punto_cercano VARCHAR, tipo_punto TEXT,
               distancia_m NUMERIC, tiempo_min NUMERIC, horario JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_preferencia VARCHAR;
    v_modo VARCHAR;
    v_velocidad NUMERIC;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    -- La visibilidad se comprueba siempre, aunque el visitante indique el modo.
    v_preferencia := fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    v_modo := COALESCE(p_modo, v_preferencia);
    -- Criterio 5: velocidad fija de cada modo, en km/h.
    v_velocidad := CASE v_modo WHEN 'a pie' THEN 5 WHEN 'bicicleta' THEN 15
                               WHEN 'transporte público' THEN 20 WHEN 'vehículo adaptado' THEN 20 END;
    IF v_velocidad IS NULL THEN
        RAISE EXCEPTION 'Elija el modo de transporte: a pie, bicicleta, transporte público o vehículo adaptado.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    IF (p_latitud IS NULL) <> (p_longitud IS NULL) THEN
        RAISE EXCEPTION 'La posición actual necesita latitud y longitud.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    RETURN QUERY
        WITH cercanos AS (
            SELECT c.rif_juridico, c.razon_social, u.latitud, u.longitud, u.elevacion, p.nombre, p.tipo, p.acumulado_m,
                   fn_distancia_m(p.latitud, p.longitud, p.elevacion, u.latitud, u.longitud, u.elevacion) AS al_punto,
                   row_number() OVER (PARTITION BY c.rif_juridico
                                      ORDER BY fn_distancia_m(p.latitud, p.longitud, p.elevacion,
                                                              u.latitud, u.longitud, u.elevacion), p.orden) AS puesto
            FROM comercio c
            JOIN ubicado u ON u.rif_juridico = c.rif_juridico
            CROSS JOIN fn_puntos_ruta(p_estado, p_municipio, p_ruta) p
            WHERE c.categoria_comercial = p_categoria
        ), medidos AS (
            SELECT k.rif_juridico, k.razon_social, k.nombre, k.tipo,
                   CASE WHEN p_latitud IS NULL THEN k.acumulado_m + k.al_punto
                        ELSE fn_distancia_m(p_latitud, p_longitud, k.elevacion, k.latitud, k.longitud, k.elevacion)
                   END AS distancia
            FROM cercanos k
            WHERE k.puesto = 1 AND k.al_punto <= 500
        )
        SELECT m.rif_juridico, m.razon_social, m.nombre, m.tipo, round(m.distancia, 1),
               round(m.distancia / 1000 / v_velocidad * 60, 2),
               (SELECT COALESCE(jsonb_agg(jsonb_build_object('dia', d.dia_semana, 'apertura', d.hora_apertura,
                                                             'cierre', d.hora_cierre)
                                          ORDER BY d.dia_semana, d.hora_apertura), '[]'::jsonb)
                FROM disponible d WHERE d.rif_juridico = m.rif_juridico)
        FROM medidos m
        ORDER BY m.distancia, m.rif_juridico;
END;
$$;

-- ------------------------------------------
-- HU-05: las paradas de la secuencia (criterio 1) con su estado, y las incidencias de
-- su tramo y de los tramos conectados a él, en los dos sentidos de conecta (criterio 2,
-- sección 8): las activas y, como aviso, las preliminares. Se cuentan por tramo, no
-- por vía (criterio 4). Una parada cuya vía tiene cierre total por mantenimiento no
-- se ofrece para transbordo (criterio 3).
-- ------------------------------------------------------------
/**
 * @brief Lista las paradas de una ruta con su estado y las incidencias de sus tramos.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @return Resultado de tipo TABLE (orden INTEGER, codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR, estado_parada VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER, estado_via VARCHAR, incidencias_activas INTEGER, incidencias_preliminares INTEGER, disponible_transbordo BOOLEAN, tramos_conectados INTEGER, incidencias JSONB).
 * @note tramos_conectados e incidencias (cada incidencia activa o preliminar, con su vía,
 *       su tramo y si es de un tramo conectado) son los datos de la pestaña Paradas de V04.
 * @throws P0002: la ruta no existe o no se puede consultar.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_paradas_transbordo(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (orden INTEGER, codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR,
               estado_parada VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER, estado_via VARCHAR,
               incidencias_activas INTEGER, incidencias_preliminares INTEGER, disponible_transbordo BOOLEAN,
               tramos_conectados INTEGER, incidencias JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    PERFORM fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    RETURN QUERY
        WITH paradas AS (
            SELECT u.orden, p.codigo_terminal, p.nombre_parada, p.modalidad, p.estado_parada,
                   e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo, v.estado_via
            FROM usa u
            JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal
            JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal
            JOIN via v ON v.nombre_estado = e.nombre_estado AND v.nombre_municipio = e.nombre_municipio
                      AND v.nombre_via = e.nombre_via
            WHERE u.nombre_estado = p_estado AND u.nombre_municipio = p_municipio AND u.nombre_ruta = p_ruta
        ), tramos AS (
            -- El tramo de la parada y los conectados a él, en los dos sentidos.
            SELECT pa.codigo_terminal, pa.nombre_estado AS te, pa.nombre_municipio AS tm, pa.nombre_via AS tv,
                   pa.numero_tramo AS tn
            FROM paradas pa
            UNION
            SELECT pa.codigo_terminal, c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino
            FROM paradas pa
            JOIN conecta c ON c.estado_origen = pa.nombre_estado AND c.municipio_origen = pa.nombre_municipio
                          AND c.via_origen = pa.nombre_via AND c.tramo_origen = pa.numero_tramo
            UNION
            SELECT pa.codigo_terminal, c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen
            FROM paradas pa
            JOIN conecta c ON c.estado_destino = pa.nombre_estado AND c.municipio_destino = pa.nombre_municipio
                          AND c.via_destino = pa.nombre_via AND c.tramo_destino = pa.numero_tramo
        ), detalle AS (
            -- Cada incidencia activa o preliminar del tramo de la parada o de uno conectado.
            SELECT DISTINCT t.codigo_terminal, i.numero_reporte, i.nivel_severidad, i.estado_operativo,
                   i.narrativa_evento, i.fecha_estimada_resolucion, t.tv, t.tn,
                   (t.te, t.tm, t.tv, t.tn) <> (pa.nombre_estado, pa.nombre_municipio, pa.nombre_via, pa.numero_tramo)
                       AS conectado
            FROM tramos t
            JOIN paradas pa ON pa.codigo_terminal = t.codigo_terminal
            JOIN afecta_tramo a ON a.nombre_estado = t.te AND a.nombre_municipio = t.tm
                               AND a.nombre_via = t.tv AND a.numero_tramo = t.tn
            JOIN incidencia i ON i.numero_reporte = a.numero_reporte
            WHERE i.estado_operativo IN ('activa', 'preliminar')
        ), incidencias AS (
            SELECT t.codigo_terminal,
                   count(DISTINCT i.numero_reporte) FILTER (WHERE i.estado_operativo = 'activa') AS activas,
                   count(DISTINCT i.numero_reporte) FILTER (WHERE i.estado_operativo = 'preliminar') AS preliminares
            FROM tramos t
            JOIN afecta_tramo a ON a.nombre_estado = t.te AND a.nombre_municipio = t.tm
                               AND a.nombre_via = t.tv AND a.numero_tramo = t.tn
            JOIN incidencia i ON i.numero_reporte = a.numero_reporte
            GROUP BY t.codigo_terminal
        )
        SELECT pa.orden, pa.codigo_terminal, pa.nombre_parada, pa.modalidad, pa.estado_parada,
               pa.nombre_via, pa.numero_tramo, pa.estado_via,
               COALESCE(i.activas, 0)::INTEGER, COALESCE(i.preliminares, 0)::INTEGER,
               pa.estado_via <> 'cierre total por mantenimiento',
               (SELECT count(*)::INTEGER FROM tramos t WHERE t.codigo_terminal = pa.codigo_terminal) - 1,
               (SELECT COALESCE(jsonb_agg(jsonb_build_object(
                           'numero', d.numero_reporte, 'severidad', d.nivel_severidad, 'estado', d.estado_operativo,
                           'narrativa', d.narrativa_evento, 'fecha_estimada', d.fecha_estimada_resolucion,
                           'via', d.tv, 'tramo', d.tn, 'conectado', d.conectado) ORDER BY d.numero_reporte), '[]'::jsonb)
                FROM detalle d WHERE d.codigo_terminal = pa.codigo_terminal)
        FROM paradas pa
        LEFT JOIN incidencias i ON i.codigo_terminal = pa.codigo_terminal
        ORDER BY pa.orden;
END;
$$;
