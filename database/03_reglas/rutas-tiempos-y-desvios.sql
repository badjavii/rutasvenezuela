-- ============================================================
/**
 * @file database/03_reglas/rutas-tiempos-y-desvios.sql
 * @author Sebastián Armas
 * @brief Consultas de tiempos reales de una ruta y de desvíos por incidencia.
 * @note Capacidad sin tablas propias: solo lee tablas de otras capacidades.
 */
-- ============================================================

-- 03_reglas/rutas-tiempos-y-desvios.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/rutas-tiempos-y-desvios/spec.md
-- VA-1 (tiempos reales de una ruta), para el visitante, y VA-2 (desvío por
-- incidencia), para el visitante o el guía. Las tablas que lee cada consulta están en
-- la sección 8 de la spec.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------------------------
/**
 * @brief Comprueba que quien consulta puede recorrer la ruta y devuelve su preferencia.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @param[in] p_visitante Cédula o pasaporte del visitante de la sesión, o NULL.
 * @param[in] p_rtn RTN del guía de la sesión, o NULL.
 * @param[in] p_licencia Código de licencia del guía de la sesión, o NULL.
 * @return Preferencia de transporte de la ruta dinámica, o NULL si es fija.
 * @throws P0002: la ruta no existe o quien consulta no la puede recorrer; las dos
 *         responden igual, para no revelar rutas ajenas.
 * @security Interna: sin EXECUTE para los roles. El visitante recorre una ruta fija,
 *           una dinámica pública o una dinámica suya (HU-25.1, criterio 3); el guía,
 *           las rutas a las que está adscrito (`sirve`).
 */
CREATE FUNCTION fn_ruta_recorrible(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR,
                                   p_visitante VARCHAR, p_rtn VARCHAR, p_licencia VARCHAR)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_preferencia ruta_dinamica.preferencia_transporte%TYPE;
BEGIN
    SELECT d.preferencia_transporte INTO v_preferencia
    FROM ruta_turistica r
    LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                         AND f.nombre_ruta = r.nombre_ruta
    LEFT JOIN ruta_dinamica d ON d.nombre_estado = r.nombre_estado AND d.nombre_municipio = r.nombre_municipio
                             AND d.nombre_ruta = r.nombre_ruta
    LEFT JOIN crea c ON c.nombre_estado = r.nombre_estado AND c.nombre_municipio = r.nombre_municipio
                    AND c.nombre_ruta = r.nombre_ruta
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_ruta
      AND ((p_visitante IS NOT NULL
            AND (f.nombre_ruta IS NOT NULL OR d.visibilidad = 'pública' OR c.cedula_pasaporte = p_visitante))
           OR (p_rtn IS NOT NULL
               AND EXISTS (SELECT 1 FROM sirve s
                           WHERE s.rtn = p_rtn AND s.codigo_licencia = p_licencia
                             AND s.nombre_estado = r.nombre_estado AND s.nombre_municipio = r.nombre_municipio
                             AND s.nombre_ruta = r.nombre_ruta)));
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay una ruta llamada % en %, % que puedas consultar.', p_ruta, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    RETURN v_preferencia;
END;
$$;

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
 * @brief Muestra los tiempos reales y los abandonos de una ruta, hito por hito.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @param[in] p_desde Primer día del rango, o NULL sin límite.
 * @param[in] p_hasta Último día del rango, o NULL sin límite.
 * @return Resultado de tipo TABLE (orden INTEGER, estado_hito VARCHAR, municipio_hito VARCHAR, parroquia_hito VARCHAR, nombre_hito VARCHAR, total_recorridos INTEGER, porcentaje_paso NUMERIC, minutos_desde_anterior NUMERIC, abandonos INTEGER, hito_abandono BOOLEAN).
 * @throws P0002: la ruta no existe o no se puede consultar.
 * @throws 22023: el rango de fechas está invertido.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_tiempos_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR,
                                p_desde DATE DEFAULT NULL, p_hasta DATE DEFAULT NULL)
RETURNS TABLE (orden INTEGER, estado_hito VARCHAR, municipio_hito VARCHAR, parroquia_hito VARCHAR,
               nombre_hito VARCHAR, total_recorridos INTEGER, porcentaje_paso NUMERIC,
               minutos_desde_anterior NUMERIC, abandonos INTEGER, hito_abandono BOOLEAN)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    PERFORM fn_ruta_recorrible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    IF p_desde > p_hasta THEN
        RAISE EXCEPTION 'La fecha inicial del rango es posterior a la final.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    RETURN QUERY
        WITH recorridos AS (
            SELECT r.id_recorrido, r.estado_recorrido
            FROM recorrido r
            JOIN sobre s ON s.id_recorrido = r.id_recorrido
            WHERE s.nombre_estado = p_estado AND s.nombre_municipio = p_municipio AND s.nombre_ruta = p_ruta
              AND r.estado_recorrido IS NOT NULL
              AND (p_desde IS NULL OR r.fecha_hora_inicio::DATE >= p_desde)
              AND (p_hasta IS NULL OR r.fecha_hora_inicio::DATE <= p_hasta)
        ), total AS (
            SELECT count(*)::INTEGER AS n FROM recorridos
        ), hitos AS (
            SELECT c.orden AS o, c.estado_hito AS he, c.municipio_hito AS hm, c.parroquia_hito AS hp,
                   c.nombre_hito AS hn,
                   lag(c.estado_hito) OVER w AS ae, lag(c.municipio_hito) OVER w AS am,
                   lag(c.parroquia_hito) OVER w AS ap, lag(c.nombre_hito) OVER w AS an
            FROM conforma c
            WHERE c.estado_ruta = p_estado AND c.municipio_ruta = p_municipio AND c.nombre_ruta = p_ruta
            WINDOW w AS (ORDER BY c.orden)
        ), pasos AS (
            SELECT t.id_recorrido, t.nombre_estado AS he, t.nombre_municipio AS hm, t.nombre_parroquia AS hp,
                   t.nombre_hito AS hn, t.fecha_hora_paso
            FROM transita t
            JOIN recorridos rc ON rc.id_recorrido = t.id_recorrido
        ), ultimos AS (
            -- El último paso de cada recorrido abandonado: el hito después del cual se abandonó.
            SELECT DISTINCT ON (p.id_recorrido) p.he, p.hm, p.hp, p.hn
            FROM pasos p
            JOIN recorridos rc ON rc.id_recorrido = p.id_recorrido
            WHERE rc.estado_recorrido = 'abandonado'
            ORDER BY p.id_recorrido, p.fecha_hora_paso DESC
        ), medidas AS (
            SELECT h.o, h.he, h.hm, h.hp, h.hn,
                   (SELECT count(*) FROM pasos p
                    WHERE (p.he, p.hm, p.hp, p.hn) = (h.he, h.hm, h.hp, h.hn)) AS pasaron,
                   (SELECT avg(extract(EPOCH FROM p.fecha_hora_paso - a.fecha_hora_paso) / 60)
                    FROM pasos p
                    JOIN pasos a ON a.id_recorrido = p.id_recorrido
                                AND (a.he, a.hm, a.hp, a.hn) = (h.ae, h.am, h.ap, h.an)
                    WHERE (p.he, p.hm, p.hp, p.hn) = (h.he, h.hm, h.hp, h.hn)) AS minutos,
                   (SELECT count(*) FROM ultimos u
                    WHERE (u.he, u.hm, u.hp, u.hn) = (h.he, h.hm, h.hp, h.hn)) AS abandonados
            FROM hitos h
        )
        SELECT m.o, m.he, m.hm, m.hp, m.hn, t.n, round(100.0 * m.pasaron / t.n, 2), round(m.minutos, 2),
               m.abandonados::INTEGER, m.abandonados > 0 AND m.abandonados = max(m.abandonados) OVER ()
        FROM medidas m
        CROSS JOIN total t
        WHERE t.n > 0
        ORDER BY m.o;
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
-- dinámica o, en una ruta fija, el que elige quien la recorre.
-- ------------------------------------------------------------
/**
 * @brief Propone desvíos para los tramos de una ruta con incidencias.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @param[in] p_modo Modo de transporte en una ruta fija; en una dinámica se usa su preferencia.
 * @return Resultado de tipo TABLE (estado_tramo VARCHAR, municipio_tramo VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER, incidencias_activas INTEGER, incidencias_preliminares INTEGER, aviso VARCHAR, estado_desvio VARCHAR, municipio_desvio VARCHAR, via_desvio VARCHAR, tramo_desvio INTEGER).
 * @throws P0002: la ruta no existe o quien consulta no la puede recorrer.
 * @throws 22023: falta el modo en una ruta fija o el modo no existe.
 * @security Resuelve la identidad mediante fn_visitante_actual o, si la cuenta no es de
 *           un visitante, mediante fn_guia_actual.
 */
CREATE FUNCTION fn_desvios_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, p_modo VARCHAR DEFAULT NULL)
RETURNS TABLE (estado_tramo VARCHAR, municipio_tramo VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER,
               incidencias_activas INTEGER, incidencias_preliminares INTEGER, aviso VARCHAR,
               estado_desvio VARCHAR, municipio_desvio VARCHAR, via_desvio VARCHAR, tramo_desvio INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_rtn guia.rtn%TYPE;
    v_licencia guia.codigo_licencia%TYPE;
    v_modo VARCHAR;
BEGIN
    -- Comprobar la identidad del actor: un visitante o, si no lo es, un guía.
    BEGIN
        v_visitante := fn_visitante_actual();
    EXCEPTION WHEN insufficient_privilege THEN
        SELECT g.rtn, g.codigo_licencia INTO v_rtn, v_licencia FROM fn_guia_actual() g;
    END;
    v_modo := COALESCE(fn_ruta_recorrible(p_estado, p_municipio, p_ruta, v_visitante, v_rtn, v_licencia), p_modo);
    IF v_modo IS NULL OR v_modo NOT IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado') THEN
        RAISE EXCEPTION 'Elija el modo de transporte: a pie, bicicleta, transporte público o vehículo adaptado.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    RETURN QUERY
        WITH tramos_ruta AS (
            SELECT s.estado_tramo AS te, s.municipio_tramo AS tm, s.nombre_via AS tv, s.numero_tramo AS tn
            FROM conforma c
            JOIN se_ubica_en s ON s.estado_hito = c.estado_hito AND s.municipio_hito = c.municipio_hito
                              AND s.parroquia_hito = c.parroquia_hito AND s.nombre_hito = c.nombre_hito
            WHERE c.estado_ruta = p_estado AND c.municipio_ruta = p_municipio AND c.nombre_ruta = p_ruta
            UNION
            SELECT e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo
            FROM usa u
            JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal
            WHERE u.nombre_estado = p_estado AND u.nombre_municipio = p_municipio AND u.nombre_ruta = p_ruta
        ), conteo AS (
            SELECT a.nombre_estado AS te, a.nombre_municipio AS tm, a.nombre_via AS tv, a.numero_tramo AS tn,
                   count(*) FILTER (WHERE i.estado_operativo = 'activa') AS activas,
                   count(*) FILTER (WHERE i.estado_operativo = 'preliminar') AS preliminares
            FROM afecta_tramo a
            JOIN incidencia i ON i.numero_reporte = a.numero_reporte
            GROUP BY a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo
        ), afectados AS (
            SELECT tr.te, tr.tm, tr.tv, tr.tn, k.activas, k.preliminares
            FROM tramos_ruta tr
            JOIN conteo k ON (k.te, k.tm, k.tv, k.tn) = (tr.te, tr.tm, tr.tv, tr.tn)
            WHERE k.activas > 0 OR k.preliminares > 0
        ), vecinos AS (
            SELECT af.te, af.tm, af.tv, af.tn,
                   c.estado_destino AS de, c.municipio_destino AS dm, c.via_destino AS dv, c.tramo_destino AS dn
            FROM afectados af
            JOIN conecta c ON (c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen)
                            = (af.te, af.tm, af.tv, af.tn)
            WHERE af.activas > 0
            UNION
            SELECT af.te, af.tm, af.tv, af.tn, c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen
            FROM afectados af
            JOIN conecta c ON (c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino)
                            = (af.te, af.tm, af.tv, af.tn)
            WHERE af.activas > 0
        ), desvios AS (
            SELECT v.te, v.tm, v.tv, v.tn, v.de, v.dm, v.dv, v.dn
            FROM vecinos v
            JOIN via vi ON vi.nombre_estado = v.de AND vi.nombre_municipio = v.dm AND vi.nombre_via = v.dv
            WHERE vi.estado_via <> 'cierre total por mantenimiento'
              AND EXISTS (SELECT 1 FROM via_modo vm
                          WHERE vm.nombre_estado = v.de AND vm.nombre_municipio = v.dm AND vm.nombre_via = v.dv
                            AND vm.modo = v_modo)
              AND NOT EXISTS (SELECT 1 FROM conteo k
                              WHERE (k.te, k.tm, k.tv, k.tn) = (v.de, v.dm, v.dv, v.dn) AND k.activas > 0)
        )
        SELECT af.te, af.tm, af.tv, af.tn, af.activas::INTEGER, af.preliminares::INTEGER,
               (CASE WHEN af.activas = 0 THEN 'informativo'
                     WHEN d.dv IS NULL THEN 'sin desvío'
                     ELSE 'desvío' END)::VARCHAR,
               d.de, d.dm, d.dv, d.dn
        FROM afectados af
        LEFT JOIN desvios d ON (d.te, d.tm, d.tv, d.tn) = (af.te, af.tm, af.tv, af.tn)
        ORDER BY af.tv, af.tn, d.dv NULLS FIRST, d.dn;
END;
$$;
