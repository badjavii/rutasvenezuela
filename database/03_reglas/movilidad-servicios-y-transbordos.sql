-- ============================================================
/**
 * @file database/03_reglas/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Consultas de servicios en una ruta y de paradas de transbordo.
 * @note Capacidad sin tablas propias: solo lee tablas de otras capacidades.
 * @spec SDD-MR-06
 */
-- ============================================================

-- 03_reglas/movilidad-servicios-y-transbordos.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md
-- HU-04 (servicios en un recorrido) y HU-05 (paradas de transbordo operativas), para
-- el visitante. Las tablas que lee cada consulta están en la sección 8 de la spec.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------------------------
/**
 * @brief Calcula la distancia geográfica en metros.
 * @spec SDD-MR-06
 * @param p_latitud_1 latitud 1 (NUMERIC).
 * @param p_longitud_1 longitud 1 (NUMERIC).
 * @param p_elevacion_1 elevacion 1 (NUMERIC).
 * @param p_latitud_2 latitud 2 (NUMERIC).
 * @param p_longitud_2 longitud 2 (NUMERIC).
 * @param p_elevacion_2 elevacion 2 (NUMERIC).
 * @return NUMERIC. Resultado según los parámetros de la rutina.
 *
 * @note Documentación previa conservada:
 * param[in] p_latitud_1 Latitud del primer punto, en grados decimales.
 * param[in] p_longitud_1 Longitud del primer punto.
 * param[in] p_elevacion_1 Elevación del primer punto, en metros.
 * param[in] p_latitud_2 Latitud del segundo punto.
 * param[in] p_longitud_2 Longitud del segundo punto.
 * param[in] p_elevacion_2 Elevación del segundo punto.
 * return Distancia en metros, o NULL si falta un punto.
 * note HU-04, criterio 6 y sección 8: haversine con radio de 6 371 km para la parte
 * horizontal h, combinada con la diferencia de elevación: d = √(h² + Δe²). Solo
 * radians, sin, cos, asin y sqrt, sin tipos espaciales.
 * security Interna: sin EXECUTE para los roles.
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
-- Vistas de los puntos de cada ruta. Sin GRANT: solo las leen las funciones de esta
-- capacidad. Van por pasos, como los V1, V2 de la clase, en vez de un WITH:
--   v_punto_ruta: cada hito (ubicación en registra) y cada parada (ubicación en
--     se_localiza) de la secuencia de cada ruta, unidos con UNION ALL.
--   v_punto_ruta_paso: la distancia de cada punto al anterior de su ruta (lag).
--   v_punto_ruta_acumulado: la suma de esos pasos hasta cada punto (HU-04, criterio 4).
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de punto ruta.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: conforma, registra, usa, parada_transporte,
 * se_localiza.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_punto_ruta AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta, c.orden, 'hito'::TEXT AS tipo,
       c.nombre_hito AS nombre, r.latitud, r.longitud, r.elevacion
FROM conforma c
JOIN registra r ON r.nombre_estado = c.estado_hito AND r.nombre_municipio = c.municipio_hito
               AND r.nombre_parroquia = c.parroquia_hito AND r.nombre_hito = c.nombre_hito
UNION ALL
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta, u.orden, 'parada'::TEXT,
       p.nombre_parada, s.latitud, s.longitud, s.elevacion
FROM usa u
JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal
JOIN se_localiza s ON s.codigo_terminal = u.codigo_terminal;

/**
 * @brief Expone la relación auxiliar de punto ruta paso.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_punto_ruta.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_punto_ruta_paso AS
SELECT pt.estado_ruta, pt.municipio_ruta, pt.nombre_ruta, pt.orden, pt.tipo, pt.nombre,
       pt.latitud, pt.longitud, pt.elevacion,
       fn_distancia_m(lag(pt.latitud) OVER w, lag(pt.longitud) OVER w, lag(pt.elevacion) OVER w,
                      pt.latitud, pt.longitud, pt.elevacion) AS paso
FROM v_punto_ruta pt
WINDOW w AS (PARTITION BY pt.estado_ruta, pt.municipio_ruta, pt.nombre_ruta ORDER BY pt.orden);

/**
 * @brief Expone la relación auxiliar de punto ruta acumulado.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_punto_ruta_paso.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_punto_ruta_acumulado AS
SELECT ps.estado_ruta, ps.municipio_ruta, ps.nombre_ruta, ps.orden, ps.tipo, ps.nombre,
       ps.latitud, ps.longitud, ps.elevacion,
       COALESCE(sum(ps.paso) OVER (PARTITION BY ps.estado_ruta, ps.municipio_ruta, ps.nombre_ruta
                                   ORDER BY ps.orden), 0) AS acumulado_m
FROM v_punto_ruta_paso ps;

-- ------------------------------------------------------------
/**
 * @brief Puntos de la secuencia de una ruta, con la distancia acumulada desde el inicio.
 * @spec SDD-MR-06
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @return TABLE (orden INTEGER, tipo TEXT, nombre VARCHAR, latitud NUMERIC, longitud NUMERIC,
 * elevacion NUMERIC, acumulado_m NUMERIC). Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: v_punto_ruta_acumulado.
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta.
 * return Cada hito (su ubicación en registra) o parada (su ubicación en se_localiza)
 * en orden, con la suma de las distancias entre puntos consecutivos hasta él
 * (HU-04, criterio 4).
 * security Interna: sin EXECUTE para los roles.
 */
CREATE FUNCTION fn_puntos_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (orden INTEGER, tipo TEXT, nombre VARCHAR, latitud NUMERIC, longitud NUMERIC,
               elevacion NUMERIC, acumulado_m NUMERIC)
LANGUAGE sql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
    SELECT a.orden, a.tipo, a.nombre, a.latitud, a.longitud, a.elevacion, a.acumulado_m
    FROM v_punto_ruta_acumulado a
    WHERE a.estado_ruta = p_estado AND a.municipio_ruta = p_municipio AND a.nombre_ruta = p_ruta
    ORDER BY a.orden
$$;

-- ------------------------------------------------------------
/**
 * @brief Distancia de llegada a un comercio, desde el inicio de la ruta o desde la posición
 * actual.
 * @spec SDD-MR-06
 * @param p_acumulado_m acumulado m (NUMERIC).
 * @param p_al_punto al punto (NUMERIC).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_latitud_comercio latitud comercio (NUMERIC).
 * @param p_longitud_comercio longitud comercio (NUMERIC).
 * @param p_elevacion_comercio elevacion comercio (NUMERIC).
 * @return NUMERIC. Resultado según los parámetros de la rutina.
 * @details Delega comprobaciones o cálculos en fn_distancia_m.
 * @see fn_distancia_m
 *
 * @note Documentación previa conservada:
 * param[in] p_acumulado_m Distancia acumulada desde el inicio hasta el punto más cercano al
 * comercio.
 * param[in] p_al_punto Distancia de ese punto al comercio.
 * param[in] p_latitud Latitud actual del visitante, o NULL para medir desde el inicio.
 * param[in] p_longitud Longitud actual del visitante.
 * param[in] p_latitud_comercio Latitud del comercio.
 * param[in] p_longitud_comercio Longitud del comercio.
 * param[in] p_elevacion_comercio Elevación del comercio.
 * return Metros. Desde la posición actual es la línea recta horizontal, porque la
 * posición llega sin elevación (HU-04, sección 8).
 * security Interna: sin EXECUTE para los roles.
 */
CREATE FUNCTION fn_distancia_servicio(
    p_acumulado_m NUMERIC, p_al_punto NUMERIC, p_latitud NUMERIC, p_longitud NUMERIC,
    p_latitud_comercio NUMERIC, p_longitud_comercio NUMERIC, p_elevacion_comercio NUMERIC
) RETURNS NUMERIC
LANGUAGE sql IMMUTABLE
AS $$
    SELECT CASE WHEN p_latitud IS NULL THEN p_acumulado_m + p_al_punto
                ELSE fn_distancia_m(p_latitud, p_longitud, p_elevacion_comercio,
                                    p_latitud_comercio, p_longitud_comercio, p_elevacion_comercio)
           END
$$;

-- ------------------------------------------------------------
-- Vistas de HU-04, por pasos en vez de un WITH:
--   v_comercio_punto_ruta: cada comercio frente a cada punto de cada ruta, con la
--     distancia y el puesto del punto (1 = el más cercano al comercio en esa ruta).
--   v_comercio_cercano_ruta: el punto más cercano, si está a 500 m o menos (criterio 2).
--   v_comercio_horario: los días y horas de disponible de cada comercio.
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de comercio punto ruta.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: comercio, ubicado, v_punto_ruta_acumulado.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_comercio_punto_ruta AS
SELECT p.estado_ruta, p.municipio_ruta, p.nombre_ruta, c.rif_juridico, c.razon_social, c.categoria_comercial,
       u.latitud, u.longitud, u.elevacion, p.nombre, p.tipo, p.acumulado_m,
       fn_distancia_m(p.latitud, p.longitud, p.elevacion, u.latitud, u.longitud, u.elevacion) AS al_punto,
       row_number() OVER (PARTITION BY p.estado_ruta, p.municipio_ruta, p.nombre_ruta, c.rif_juridico
                          ORDER BY fn_distancia_m(p.latitud, p.longitud, p.elevacion,
                                                  u.latitud, u.longitud, u.elevacion), p.orden) AS puesto
FROM comercio c
JOIN ubicado u ON u.rif_juridico = c.rif_juridico
CROSS JOIN v_punto_ruta_acumulado p;

/**
 * @brief Expone la relación auxiliar de comercio cercano ruta.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_comercio_punto_ruta.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_comercio_cercano_ruta AS
SELECT k.estado_ruta, k.municipio_ruta, k.nombre_ruta, k.rif_juridico, k.razon_social, k.categoria_comercial,
       k.latitud, k.longitud, k.elevacion, k.nombre, k.tipo, k.acumulado_m, k.al_punto
FROM v_comercio_punto_ruta k
WHERE k.puesto = 1 AND k.al_punto <= 500;

/**
 * @brief Expone la relación auxiliar de comercio horario.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: disponible. Agrupa filas por clave.
 * Construye agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_comercio_horario AS
SELECT d.rif_juridico,
       jsonb_agg(jsonb_build_object('dia', d.dia_semana, 'apertura', d.hora_apertura, 'cierre', d.hora_cierre)
                 ORDER BY d.dia_semana, d.hora_apertura) AS horario
FROM disponible d
GROUP BY d.rif_juridico;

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
 * @brief Lista los servicios de una tipología a lo largo de una ruta, con su tiempo de
 * llegada.
 * @spec SDD-MR-06
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @param p_categoria categoria (VARCHAR).
 * @param p_modo modo (VARCHAR DEFAULT NULL).
 * @param p_latitud Latitud geográfica (NUMERIC DEFAULT NULL).
 * @param p_longitud Longitud geográfica (NUMERIC DEFAULT NULL).
 * @return TABLE (rif_juridico VARCHAR, razon_social VARCHAR, punto_cercano VARCHAR,
 * tipo_punto TEXT, distancia_m NUMERIC, tiempo_min NUMERIC, horario JSONB). Resultado según
 * los parámetros de la rutina.
 * @details Orígenes consultados: v_comercio_cercano_ruta, v_comercio_horario. Delega
 * comprobaciones o cálculos en fn_visitante_actual, fn_ruta_visible, fn_distancia_servicio.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_parameter_value Elija el modo de transporte: a pie, bicicleta,
 * transporte público o vehículo adaptado.; La posición actual necesita latitud y longitud..
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 * @see fn_distancia_servicio
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta.
 * param[in] p_categoria Tipología: gastronómico, sanitario o alquiler de equipos.
 * param[in] p_modo Modo de transporte; en una ruta dinámica, NULL usa su preferencia.
 * param[in] p_latitud Latitud actual del visitante, o NULL para medir desde el inicio.
 * param[in] p_longitud Longitud actual del visitante, o NULL para medir desde el inicio.
 * return Resultado de tipo TABLE (rif_juridico VARCHAR, razon_social VARCHAR, punto_cercano
 * VARCHAR, tipo_punto TEXT, distancia_m NUMERIC, tiempo_min NUMERIC, horario JSONB).
 * note tipo_punto (hito o parada) y horario (los días y horas de disponible) son los
 * datos que muestra la pestaña Servicios de V04.
 * throws P0002: la ruta no existe o no se puede consultar.
 * throws 22023: falta el modo, el modo no existe o la posición está incompleta.
 * security Resuelve la identidad mediante fn_visitante_actual.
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
    -- Distancia desde el inicio: la acumulada hasta el punto más cercano más la de ese
    -- punto al comercio. Desde la posición actual: la línea recta horizontal.
    RETURN QUERY
        SELECT k.rif_juridico, k.razon_social, k.nombre, k.tipo,
               round(fn_distancia_servicio(k.acumulado_m, k.al_punto, p_latitud, p_longitud,
                                           k.latitud, k.longitud, k.elevacion), 1),
               round(fn_distancia_servicio(k.acumulado_m, k.al_punto, p_latitud, p_longitud,
                                           k.latitud, k.longitud, k.elevacion) / 1000 / v_velocidad * 60, 2),
               COALESCE(h.horario, '[]'::jsonb)
        FROM v_comercio_cercano_ruta k
        LEFT JOIN v_comercio_horario h ON h.rif_juridico = k.rif_juridico
        WHERE k.estado_ruta = p_estado AND k.municipio_ruta = p_municipio AND k.nombre_ruta = p_ruta
          AND k.categoria_comercial = p_categoria
        ORDER BY fn_distancia_servicio(k.acumulado_m, k.al_punto, p_latitud, p_longitud,
                                       k.latitud, k.longitud, k.elevacion), k.rif_juridico;
END;
$$;

-- ------------------------------------------------------------
-- Vistas de HU-05, por pasos en vez de un WITH:
--   v_parada_ruta: cada parada de la secuencia de cada ruta, con su tramo y su vía.
--   v_parada_tramo: el tramo de cada parada y los conectados a él, en los dos sentidos
--     de conecta (UNION quita los repetidos).
--   v_parada_tramos_conteo: cuántos tramos tiene cada parada en esa lista.
--   v_parada_incidencia: cada incidencia activa o preliminar de esos tramos, y si es de
--     un tramo conectado; v_parada_incidencias la resume en JSON por parada.
--   v_parada_incidencias_conteo: cuántas activas y cuántas preliminares (criterio 4).
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de parada ruta.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: usa, parada_transporte, esta_en, via.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_ruta AS
SELECT u.nombre_estado AS estado_ruta, u.nombre_municipio AS municipio_ruta, u.nombre_ruta,
       u.orden, p.codigo_terminal, p.nombre_parada, p.modalidad, p.estado_parada,
       e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo, v.estado_via
FROM usa u
JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal
JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal
JOIN via v ON v.nombre_estado = e.nombre_estado AND v.nombre_municipio = e.nombre_municipio
          AND v.nombre_via = e.nombre_via;

/**
 * @brief Expone la relación auxiliar de parada tramo.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: esta_en, conecta.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_tramo AS
SELECT e.codigo_terminal, e.nombre_estado AS te, e.nombre_municipio AS tm, e.nombre_via AS tv,
       e.numero_tramo AS tn
FROM esta_en e
UNION
SELECT e.codigo_terminal, c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino
FROM esta_en e
JOIN conecta c ON c.estado_origen = e.nombre_estado AND c.municipio_origen = e.nombre_municipio
              AND c.via_origen = e.nombre_via AND c.tramo_origen = e.numero_tramo
UNION
SELECT e.codigo_terminal, c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen
FROM esta_en e
JOIN conecta c ON c.estado_destino = e.nombre_estado AND c.municipio_destino = e.nombre_municipio
              AND c.via_destino = e.nombre_via AND c.tramo_destino = e.numero_tramo;

/**
 * @brief Expone la relación auxiliar de parada tramos conteo.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_parada_tramo. Agrupa filas por clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_tramos_conteo AS
SELECT t.codigo_terminal, count(*)::INTEGER AS tramos
FROM v_parada_tramo t
GROUP BY t.codigo_terminal;

/**
 * @brief Expone la relación auxiliar de parada incidencia.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_parada_tramo, esta_en, afecta_tramo,
 * incidencia.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_incidencia AS
SELECT DISTINCT t.codigo_terminal, i.numero_reporte, i.nivel_severidad, i.estado_operativo,
       i.narrativa_evento, i.fecha_estimada_resolucion, t.tv, t.tn,
       (t.te, t.tm, t.tv, t.tn) <> (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)
           AS conectado
FROM v_parada_tramo t
JOIN esta_en e ON e.codigo_terminal = t.codigo_terminal
JOIN afecta_tramo a ON a.nombre_estado = t.te AND a.nombre_municipio = t.tm
                   AND a.nombre_via = t.tv AND a.numero_tramo = t.tn
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
WHERE i.estado_operativo IN ('activa', 'preliminar');

/**
 * @brief Expone la relación auxiliar de parada incidencias.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_parada_incidencia. Agrupa filas por
 * clave. Construye agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_incidencias AS
SELECT d.codigo_terminal,
       jsonb_agg(jsonb_build_object(
           'numero', d.numero_reporte, 'severidad', d.nivel_severidad, 'estado', d.estado_operativo,
           'narrativa', d.narrativa_evento, 'fecha_estimada', d.fecha_estimada_resolucion,
           'via', d.tv, 'tramo', d.tn, 'conectado', d.conectado) ORDER BY d.numero_reporte) AS incidencias
FROM v_parada_incidencia d
GROUP BY d.codigo_terminal;

/**
 * @brief Expone la relación auxiliar de parada incidencias conteo.
 * @spec SDD-MR-06
 * @details Vista convencional. Orígenes expresos: v_parada_tramo, afecta_tramo, incidencia.
 * Agrupa filas por clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_incidencias_conteo AS
SELECT t.codigo_terminal,
       count(DISTINCT i.numero_reporte) FILTER (WHERE i.estado_operativo = 'activa') AS activas,
       count(DISTINCT i.numero_reporte) FILTER (WHERE i.estado_operativo = 'preliminar') AS preliminares
FROM v_parada_tramo t
JOIN afecta_tramo a ON a.nombre_estado = t.te AND a.nombre_municipio = t.tm
                   AND a.nombre_via = t.tv AND a.numero_tramo = t.tn
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
GROUP BY t.codigo_terminal;

-- ------------------------------------------
-- HU-05: las paradas de la secuencia (criterio 1) con su estado, y las incidencias de
-- su tramo y de los tramos conectados a él, en los dos sentidos de conecta (criterio 2,
-- sección 8): las activas y, como aviso, las preliminares. Se cuentan por tramo, no
-- por vía (criterio 4). Una parada cuya vía tiene cierre total por mantenimiento no
-- se ofrece para transbordo (criterio 3).
-- ------------------------------------------------------------
/**
 * @brief Lista las paradas de una ruta con su estado y las incidencias de sus tramos.
 * @spec SDD-MR-06
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @return TABLE (orden INTEGER, codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad
 * VARCHAR, estado_parada VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER, estado_via
 * VARCHAR, incidencias_activas INTEGER, incidencias_preliminares INTEGER,
 * disponible_transbordo BOOLEAN, tramos_conectados INTEGER, incidencias JSONB). Resultado
 * según los parámetros de la rutina.
 * @details Orígenes consultados: v_parada_ruta, v_parada_tramos_conteo,
 * v_parada_incidencias_conteo, v_parada_incidencias. Delega comprobaciones o cálculos en
 * fn_visitante_actual, fn_ruta_visible.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta.
 * return Resultado de tipo TABLE (orden INTEGER, codigo_terminal VARCHAR, nombre_parada
 * VARCHAR, modalidad VARCHAR, estado_parada VARCHAR, nombre_via VARCHAR, numero_tramo
 * INTEGER, estado_via VARCHAR, incidencias_activas INTEGER, incidencias_preliminares INTEGER,
 * disponible_transbordo BOOLEAN, tramos_conectados INTEGER, incidencias JSONB).
 * note tramos_conectados e incidencias (cada incidencia activa o preliminar, con su vía,
 * su tramo y si es de un tramo conectado) son los datos de la pestaña Paradas de V04.
 * throws P0002: la ruta no existe o no se puede consultar.
 * security Resuelve la identidad mediante fn_visitante_actual.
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
        SELECT pa.orden, pa.codigo_terminal, pa.nombre_parada, pa.modalidad, pa.estado_parada,
               pa.nombre_via, pa.numero_tramo, pa.estado_via,
               COALESCE(i.activas, 0)::INTEGER, COALESCE(i.preliminares, 0)::INTEGER,
               pa.estado_via <> 'cierre total por mantenimiento',
               t.tramos - 1, COALESCE(d.incidencias, '[]'::jsonb)
        FROM v_parada_ruta pa
        JOIN v_parada_tramos_conteo t ON t.codigo_terminal = pa.codigo_terminal
        LEFT JOIN v_parada_incidencias_conteo i ON i.codigo_terminal = pa.codigo_terminal
        LEFT JOIN v_parada_incidencias d ON d.codigo_terminal = pa.codigo_terminal
        WHERE pa.estado_ruta = p_estado AND pa.municipio_ruta = p_municipio AND pa.nombre_ruta = p_ruta
        ORDER BY pa.orden;
END;
$$;
