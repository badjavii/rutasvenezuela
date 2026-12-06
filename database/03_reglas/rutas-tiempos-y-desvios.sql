-- ============================================================
/**
 * @file database/03_reglas/rutas-tiempos-y-desvios.sql
 * @author Sebastián Armas
 * @brief Consultas de tiempos reales de una ruta y de desvíos por incidencia.
 * @note Capacidad sin tablas propias: solo lee tablas de otras capacidades.
 * @spec SDD-MR-08
 */
-- ============================================================

-- 03_reglas/rutas-tiempos-y-desvios.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/rutas-tiempos-y-desvios/spec.md
-- VA-1 (tiempos reales de una ruta), para el visitante, y VA-2 (desvío por
-- incidencia), para el visitante o el guía. Las tablas que lee cada consulta están en
-- la sección 8 de la spec.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------------------------
-- Vistas de apoyo de VA-1 y VA-2. Sin GRANT: solo las leen las funciones SECURITY
-- DEFINER de este archivo. Reemplazan las cadenas WITH: cada paso es una vista, como
-- los V1, V2 de la clase, y lo que depende de los parámetros (la ruta, el rango de
-- fechas, el modo) se filtra en el WHERE de la función.
-- ------------------------------------------------------------
-- VA-1: los recorridos terminados (completados y abandonados) de cada ruta, con el día
-- en que empezaron para filtrar el rango (criterio 4).
/**
 * @brief Expone la relación auxiliar de recorrido terminado.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: recorrido, sobre.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_recorrido_terminado AS
SELECT r.id_recorrido, s.nombre_estado, s.nombre_municipio, s.nombre_ruta, r.estado_recorrido,
       r.fecha_hora_inicio::DATE AS dia
FROM recorrido r
JOIN sobre s ON s.id_recorrido = r.id_recorrido
WHERE r.estado_recorrido IS NOT NULL;

-- Cada paso (transita) de esos recorridos.
/**
 * @brief Expone la relación auxiliar de paso terminado.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: v_recorrido_terminado, transita.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_paso_terminado AS
SELECT rt.id_recorrido, rt.nombre_estado, rt.nombre_municipio, rt.nombre_ruta, rt.estado_recorrido, rt.dia,
       t.nombre_estado AS estado_hito, t.nombre_municipio AS municipio_hito,
       t.nombre_parroquia AS parroquia_hito, t.nombre_hito, t.fecha_hora_paso
FROM v_recorrido_terminado rt
JOIN transita t ON t.id_recorrido = rt.id_recorrido;

-- El último paso de cada recorrido abandonado: el hito después del cual se abandonó.
/**
 * @brief Expone la relación auxiliar de ultimo paso abandono.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: v_paso_terminado.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_ultimo_paso_abandono AS
SELECT DISTINCT ON (p.id_recorrido) p.id_recorrido, p.nombre_estado, p.nombre_municipio, p.nombre_ruta,
       p.dia, p.estado_hito, p.municipio_hito, p.parroquia_hito, p.nombre_hito
FROM v_paso_terminado p
WHERE p.estado_recorrido = 'abandonado'
ORDER BY p.id_recorrido, p.fecha_hora_paso DESC;

-- VA-2: los tramos de cada ruta, los de sus hitos (se_ubica_en) y los de sus paradas
-- (esta_en).
/**
 * @brief Expone la relación auxiliar de ruta tramo.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: conforma, se_ubica_en, usa, esta_en.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_ruta_tramo AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta,
       s.estado_tramo AS te, s.municipio_tramo AS tm, s.nombre_via AS tv, s.numero_tramo AS tn
FROM conforma c
JOIN se_ubica_en s ON s.estado_hito = c.estado_hito AND s.municipio_hito = c.municipio_hito
                  AND s.parroquia_hito = c.parroquia_hito AND s.nombre_hito = c.nombre_hito
UNION
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta,
       e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo
FROM usa u
JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal;

-- Cuántas incidencias activas y preliminares tiene cada tramo.
/**
 * @brief Expone la relación auxiliar de tramo incidencias conteo.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: afecta_tramo, incidencia. Agrupa filas por
 * clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_tramo_incidencias_conteo AS
SELECT a.nombre_estado AS te, a.nombre_municipio AS tm, a.nombre_via AS tv, a.numero_tramo AS tn,
       count(*) FILTER (WHERE i.estado_operativo = 'activa') AS activas,
       count(*) FILTER (WHERE i.estado_operativo = 'preliminar') AS preliminares
FROM afecta_tramo a
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
GROUP BY a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo;

-- La incidencia activa de menor número de cada tramo, que lo descarta como desvío.
/**
 * @brief Expone la relación auxiliar de tramo primera activa.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: afecta_tramo, incidencia.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_tramo_primera_activa AS
SELECT DISTINCT ON (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
       a.nombre_estado AS te, a.nombre_municipio AS tm, a.nombre_via AS tv, a.numero_tramo AS tn,
       jsonb_build_object('numero', i.numero_reporte, 'narrativa', i.narrativa_evento) AS incidencia
FROM afecta_tramo a
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
WHERE i.estado_operativo = 'activa'
ORDER BY a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo, i.numero_reporte;

-- Cada tramo conectado a otro (v_tramo_vecino, de movilidad-vias-y-tramos, da los dos
-- sentidos de conecta), con si su vía está cerrada y su primera incidencia activa.
/**
 * @brief Expone la relación auxiliar de tramo candidato.
 * @spec SDD-MR-08
 * @details Vista convencional. Orígenes expresos: v_tramo_vecino, via,
 * v_tramo_primera_activa.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_tramo_candidato AS
SELECT DISTINCT v.nombre_estado AS te, v.nombre_municipio AS tm, v.nombre_via AS tv, v.numero_tramo AS tn,
       v.estado AS de, v.municipio AS dm, v.via AS dv, v.tramo AS dn,
       vi.estado_via = 'cierre total por mantenimiento' AS cerrada, pa.incidencia
FROM v_tramo_vecino v
JOIN via vi ON vi.nombre_estado = v.estado AND vi.nombre_municipio = v.municipio AND vi.nombre_via = v.via
LEFT JOIN v_tramo_primera_activa pa ON pa.te = v.estado AND pa.tm = v.municipio AND pa.tv = v.via
                                   AND pa.tn = v.tramo;

-- ------------------------------------------
-- VA-1: la secuencia de hitos de la ruta (`conforma`, sin las paradas) con, por cada
-- hito, el porcentaje de los recorridos terminados de la ruta (completados y
-- abandonados; los que siguen en curso no cuentan) que tienen su paso en `transita`
-- (criterio 1), cuántos recorridos abandonados tienen ese hito como último paso y si es
-- el hito de más abandonos (criterio 2), y el tiempo promedio desde el hito anterior
-- entre los recorridos que pasaron por los dos (criterio 3). El rango de fechas se
-- aplica a la hora de inicio del recorrido (criterio 4). Sin recorridos, la lista
-- viene vacía (criterio 5).
-- ------------------------------------------------------------
/**
 * @brief Consulta los tiempos reales registrados de la ruta.
 * @spec SDD-MR-08
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @param p_desde desde (DATE DEFAULT NULL).
 * @param p_hasta hasta (DATE DEFAULT NULL).
 * @return TABLE (orden INTEGER, estado_hito VARCHAR, municipio_hito VARCHAR, parroquia_hito
 * VARCHAR, nombre_hito VARCHAR, total_recorridos INTEGER, porcentaje_paso NUMERIC,
 * minutos_desde_anterior NUMERIC, abandonos INTEGER, hito_abandono BOOLEAN, completados
 * INTEGER, abandonados INTEGER). Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: conforma, v_recorrido_terminado, v_ultimo_paso_abandono,
 * v_paso_terminado, p.fecha_hora_paso. Delega comprobaciones o cálculos en
 * fn_visitante_actual, fn_ruta_visible.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_parameter_value La fecha inicial del rango es posterior a la final..
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta.
 * param[in] p_desde Primer día del rango, o NULL sin límite.
 * param[in] p_hasta Último día del rango, o NULL sin límite.
 * return Resultado de tipo TABLE (orden INTEGER, estado_hito VARCHAR, municipio_hito VARCHAR,
 * parroquia_hito VARCHAR, nombre_hito VARCHAR, total_recorridos INTEGER, porcentaje_paso
 * NUMERIC, minutos_desde_anterior NUMERIC, abandonos INTEGER, hito_abandono BOOLEAN,
 * completados INTEGER, abandonados INTEGER).
 * note completados y abandonados resumen los recorridos terminados del rango para la
 * pestaña Tiempos reales de V04; se repiten en cada fila.
 * throws P0002: la ruta no existe o no se puede consultar.
 * throws 22023: el rango de fechas está invertido.
 * security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_tiempos_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR,
                                p_desde DATE DEFAULT NULL, p_hasta DATE DEFAULT NULL)
RETURNS TABLE (orden INTEGER, estado_hito VARCHAR, municipio_hito VARCHAR, parroquia_hito VARCHAR,
               nombre_hito VARCHAR, total_recorridos INTEGER, porcentaje_paso NUMERIC,
               minutos_desde_anterior NUMERIC, abandonos INTEGER, hito_abandono BOOLEAN,
               completados INTEGER, abandonados INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_total INTEGER;
    v_completados INTEGER;
    v_abandonados INTEGER;
    v_max_abandonos INTEGER;
    v_pasaron INTEGER;
    -- La secuencia de hitos de la ruta (sin las paradas), cada uno con el hito anterior.
    c_hitos CURSOR FOR
        SELECT c.orden AS o, c.estado_hito AS he, c.municipio_hito AS hm, c.parroquia_hito AS hp,
               c.nombre_hito AS hn,
               lag(c.estado_hito) OVER w AS ae, lag(c.municipio_hito) OVER w AS am,
               lag(c.parroquia_hito) OVER w AS ap, lag(c.nombre_hito) OVER w AS an
        FROM conforma c
        WHERE c.estado_ruta = p_estado AND c.municipio_ruta = p_municipio AND c.nombre_ruta = p_ruta
        WINDOW w AS (ORDER BY c.orden)
        ORDER BY c.orden;
    h RECORD;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    PERFORM fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    IF p_desde > p_hasta THEN
        RAISE EXCEPTION 'La fecha inicial del rango es posterior a la final.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    -- Los recorridos terminados del rango: sin ninguno, la lista viene vacía (criterio 5).
    SELECT count(*), count(*) FILTER (WHERE rt.estado_recorrido = 'completado'),
           count(*) FILTER (WHERE rt.estado_recorrido = 'abandonado')
    INTO v_total, v_completados, v_abandonados
    FROM v_recorrido_terminado rt
    WHERE rt.nombre_estado = p_estado AND rt.nombre_municipio = p_municipio AND rt.nombre_ruta = p_ruta
      AND (p_desde IS NULL OR rt.dia >= p_desde) AND (p_hasta IS NULL OR rt.dia <= p_hasta);
    IF v_total = 0 THEN
        RETURN;
    END IF;
    -- Criterio 2: el mayor número de abandonos en un hito de la ruta (NULL si no hay).
    SELECT count(*) INTO v_max_abandonos
    FROM v_ultimo_paso_abandono u
    JOIN conforma c ON c.estado_ruta = u.nombre_estado AND c.municipio_ruta = u.nombre_municipio
                   AND c.nombre_ruta = u.nombre_ruta AND c.estado_hito = u.estado_hito
                   AND c.municipio_hito = u.municipio_hito AND c.parroquia_hito = u.parroquia_hito
                   AND c.nombre_hito = u.nombre_hito
    WHERE u.nombre_estado = p_estado AND u.nombre_municipio = p_municipio AND u.nombre_ruta = p_ruta
      AND (p_desde IS NULL OR u.dia >= p_desde) AND (p_hasta IS NULL OR u.dia <= p_hasta)
    GROUP BY c.orden
    ORDER BY count(*) DESC
    LIMIT 1;
    -- Un renglón por hito de la secuencia, con un cursor explícito; cada medida es un
    -- SELECT … INTO sobre los pasos del rango.
    FOR h IN c_hitos LOOP
        orden := h.o;
        estado_hito := h.he;
        municipio_hito := h.hm;
        parroquia_hito := h.hp;
        nombre_hito := h.hn;
        total_recorridos := v_total;
        completados := v_completados;
        abandonados := v_abandonados;
        -- Criterio 1: el porcentaje de los recorridos terminados que pasaron por el hito.
        SELECT count(*) INTO v_pasaron
        FROM v_paso_terminado p
        WHERE p.nombre_estado = p_estado AND p.nombre_municipio = p_municipio AND p.nombre_ruta = p_ruta
          AND (p_desde IS NULL OR p.dia >= p_desde) AND (p_hasta IS NULL OR p.dia <= p_hasta)
          AND p.estado_hito = h.he AND p.municipio_hito = h.hm AND p.parroquia_hito = h.hp
          AND p.nombre_hito = h.hn;
        porcentaje_paso := round(100.0 * v_pasaron / v_total, 2);
        -- Criterio 3: minutos promedio desde el hito anterior, en los recorridos que
        -- pasaron por los dos (el primer hito no tiene anterior: NULL).
        SELECT round(avg(extract(EPOCH FROM p.fecha_hora_paso - a.fecha_hora_paso) / 60), 2)
        INTO minutos_desde_anterior
        FROM v_paso_terminado p
        JOIN v_paso_terminado a ON a.id_recorrido = p.id_recorrido
                               AND a.estado_hito = h.ae AND a.municipio_hito = h.am
                               AND a.parroquia_hito = h.ap AND a.nombre_hito = h.an
        WHERE p.nombre_estado = p_estado AND p.nombre_municipio = p_municipio AND p.nombre_ruta = p_ruta
          AND (p_desde IS NULL OR p.dia >= p_desde) AND (p_hasta IS NULL OR p.dia <= p_hasta)
          AND p.estado_hito = h.he AND p.municipio_hito = h.hm AND p.parroquia_hito = h.hp
          AND p.nombre_hito = h.hn;
        -- Criterio 2: los abandonados cuyo último paso es este hito, y si es el de más.
        SELECT count(*) INTO abandonos
        FROM v_ultimo_paso_abandono u
        WHERE u.nombre_estado = p_estado AND u.nombre_municipio = p_municipio AND u.nombre_ruta = p_ruta
          AND (p_desde IS NULL OR u.dia >= p_desde) AND (p_hasta IS NULL OR u.dia <= p_hasta)
          AND u.estado_hito = h.he AND u.municipio_hito = h.hm AND u.parroquia_hito = h.hp
          AND u.nombre_hito = h.hn;
        hito_abandono := abandonos > 0 AND abandonos = v_max_abandonos;
        RETURN NEXT;
    END LOOP;
END;
$$;

-- ------------------------------------------
-- VA-2: los tramos de la ruta son los de sus hitos (`se_ubica_en`) y sus paradas
-- (`esta_en`). Por cada tramo con incidencias activas o preliminares devuelve una fila
-- por desvío, o una sola fila con el aviso: 'informativo' si solo tiene preliminares
-- (criterio 1), 'sin desvío' si ningún tramo conectado sirve (criterio 3). Un desvío
-- es un tramo conectado en cualquiera de los dos sentidos de `conecta`, sin
-- incidencias activas, cuya vía permite el modo y no tiene cierre total por
-- mantenimiento (criterio 2 y sección 8). El modo es la preferencia de la ruta
-- dinámica o, en una ruta fija, el que elige quien la recorre. Para V06, cada fila
-- lleva además el modo usado, las incidencias activas y preliminares del tramo
-- afectado y, si tiene activas, todos sus tramos conectados con lo que descarta a cada
-- uno: vía cerrada, modo no permitido o una incidencia activa.
-- ------------------------------------------------------------
/**
 * @brief Consulta los desvíos asociados a incidencias de la ruta.
 * @spec SDD-MR-08
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @param p_modo modo (VARCHAR DEFAULT NULL).
 * @return TABLE (estado_tramo VARCHAR, municipio_tramo VARCHAR, nombre_via VARCHAR,
 * numero_tramo INTEGER, incidencias_activas INTEGER, incidencias_preliminares INTEGER, aviso
 * VARCHAR, estado_desvio VARCHAR, municipio_desvio VARCHAR, via_desvio VARCHAR, tramo_desvio
 * INTEGER, modo VARCHAR, incidencias JSONB, conectados JSONB). Resultado según los parámetros
 * de la rutina.
 * @details Orígenes consultados: v_ruta_tramo, v_tramo_incidencias_conteo, fn_guia_actual,
 * afecta_tramo, incidencia, v_tramo_candidato, via_modo. Delega comprobaciones o cálculos en
 * fn_visitante_actual, fn_guia_actual, fn_ruta_visible. Agrega registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual, fn_guia_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_parameter_value Elija el modo de transporte: a pie, bicicleta,
 * transporte público o vehículo adaptado..
 * @see fn_visitante_actual
 * @see fn_guia_actual
 * @see fn_ruta_visible
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta.
 * param[in] p_modo Modo de transporte en una ruta fija; en una dinámica se usa su
 * preferencia.
 * return Resultado de tipo TABLE (estado_tramo VARCHAR, municipio_tramo VARCHAR, nombre_via
 * VARCHAR, numero_tramo INTEGER, incidencias_activas INTEGER, incidencias_preliminares
 * INTEGER, aviso VARCHAR, estado_desvio VARCHAR, municipio_desvio VARCHAR, via_desvio
 * VARCHAR, tramo_desvio INTEGER, modo VARCHAR, incidencias JSONB, conectados JSONB).
 * throws P0002: la ruta no existe o quien consulta no la puede recorrer.
 * throws 22023: falta el modo en una ruta fija o el modo no existe.
 * security Resuelve la identidad mediante fn_visitante_actual o, si la cuenta no es de
 * un visitante, mediante fn_guia_actual.
 */
CREATE FUNCTION fn_desvios_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, p_modo VARCHAR DEFAULT NULL)
RETURNS TABLE (estado_tramo VARCHAR, municipio_tramo VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER,
               incidencias_activas INTEGER, incidencias_preliminares INTEGER, aviso VARCHAR,
               estado_desvio VARCHAR, municipio_desvio VARCHAR, via_desvio VARCHAR, tramo_desvio INTEGER,
               modo VARCHAR, incidencias JSONB, conectados JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_rtn guia.rtn%TYPE;
    v_licencia guia.codigo_licencia%TYPE;
    v_modo VARCHAR;
    -- Los tramos de la ruta con incidencias activas o preliminares.
    c_afectados CURSOR FOR
        SELECT tr.te, tr.tm, tr.tv, tr.tn, k.activas::INTEGER AS activas, k.preliminares::INTEGER AS preliminares
        FROM v_ruta_tramo tr
        JOIN v_tramo_incidencias_conteo k ON k.te = tr.te AND k.tm = tr.tm AND k.tv = tr.tv AND k.tn = tr.tn
        WHERE tr.estado_ruta = p_estado AND tr.municipio_ruta = p_municipio AND tr.nombre_ruta = p_ruta
          AND (k.activas > 0 OR k.preliminares > 0)
        ORDER BY tr.tv, tr.tn, tr.te, tr.tm;
    af RECORD;
    d RECORD;
BEGIN
    -- Comprobar la identidad del actor: un visitante o, si no lo es, un guía.
    BEGIN
        v_visitante := fn_visitante_actual();
    EXCEPTION WHEN insufficient_privilege THEN
        SELECT g.rtn, g.codigo_licencia INTO v_rtn, v_licencia FROM fn_guia_actual() g;
    END;
    v_modo := COALESCE(fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, v_rtn, v_licencia), p_modo);
    IF v_modo IS NULL OR v_modo NOT IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado') THEN
        RAISE EXCEPTION 'Elija el modo de transporte: a pie, bicicleta, transporte público o vehículo adaptado.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    modo := v_modo;
    -- Un renglón por tramo afectado de la ruta (cursor explícito) o uno por cada desvío.
    FOR af IN c_afectados LOOP
        estado_tramo := af.te;
        municipio_tramo := af.tm;
        nombre_via := af.tv;
        numero_tramo := af.tn;
        incidencias_activas := af.activas;
        incidencias_preliminares := af.preliminares;
        -- Las incidencias activas y preliminares del tramo afectado (V06).
        SELECT COALESCE(jsonb_agg(jsonb_build_object('numero', i.numero_reporte, 'severidad', i.nivel_severidad,
                                                     'estado', i.estado_operativo,
                                                     'narrativa', i.narrativa_evento)
                                  ORDER BY i.estado_operativo, i.numero_reporte), '[]'::JSONB)
        INTO incidencias
        FROM afecta_tramo a
        JOIN incidencia i ON i.numero_reporte = a.numero_reporte
        WHERE a.nombre_estado = af.te AND a.nombre_municipio = af.tm AND a.nombre_via = af.tv
          AND a.numero_tramo = af.tn AND i.estado_operativo IN ('activa', 'preliminar');
        estado_desvio := NULL;
        municipio_desvio := NULL;
        via_desvio := NULL;
        tramo_desvio := NULL;
        IF af.activas = 0 THEN
            -- Criterio 1: solo preliminares, un aviso sin desvíos.
            aviso := 'informativo';
            conectados := '[]'::JSONB;
            RETURN NEXT;
            CONTINUE;
        END IF;
        -- Todos los tramos conectados, con lo que descarta a cada uno (V06). La vía
        -- permite el modo si tiene una fila en via_modo (LEFT JOIN).
        SELECT COALESCE(jsonb_agg(jsonb_build_object('estado', c.de, 'municipio', c.dm, 'via', c.dv,
                                                     'tramo', c.dn, 'via_cerrada', c.cerrada,
                                                     'permite_modo', vm.modo IS NOT NULL,
                                                     'incidencia', c.incidencia)
                                  ORDER BY c.dv, c.dn), '[]'::JSONB)
        INTO conectados
        FROM v_tramo_candidato c
        LEFT JOIN via_modo vm ON vm.nombre_estado = c.de AND vm.nombre_municipio = c.dm
                             AND vm.nombre_via = c.dv AND vm.modo = v_modo
        WHERE c.te = af.te AND c.tm = af.tm AND c.tv = af.tv AND c.tn = af.tn;
        -- Criterio 2: cada conectado sin cierre, que permite el modo y sin incidencia activa.
        aviso := 'desvío';
        FOR d IN
            SELECT c.de, c.dm, c.dv, c.dn
            FROM v_tramo_candidato c
            JOIN via_modo vm ON vm.nombre_estado = c.de AND vm.nombre_municipio = c.dm
                            AND vm.nombre_via = c.dv AND vm.modo = v_modo
            WHERE c.te = af.te AND c.tm = af.tm AND c.tv = af.tv AND c.tn = af.tn
              AND NOT c.cerrada AND c.incidencia IS NULL
            ORDER BY c.dv, c.dn
        LOOP
            estado_desvio := d.de;
            municipio_desvio := d.dm;
            via_desvio := d.dv;
            tramo_desvio := d.dn;
            RETURN NEXT;
        END LOOP;
        -- Criterio 3: ningún conectado sirve.
        IF via_desvio IS NULL THEN
            aviso := 'sin desvío';
            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;
