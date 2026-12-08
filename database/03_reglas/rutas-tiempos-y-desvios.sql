-- ============================================================
/**
 * @file database/03_reglas/rutas-tiempos-y-desvios.sql
 * @author Sebastián Armas
 * @brief Consulta tiempos reales de recorridos terminados y alternativas de
 * desvío por incidencias.
 * @spec SDD-MR-08
 *
 * @views
 * 1. v_recorrido_terminado
 * 2. v_paso_terminado
 * 3. v_ultimo_paso_abandono
 * 4. v_ruta_tramo
 * 5. v_tramo_incidencias_conteo
 * 6. v_tramo_primera_activa
 * 7. v_tramo_candidato
 *
 * @functions
 * 1. fn_tiempos_ruta
 * 2. fn_desvios_ruta
 *
 * @pre Las relaciones y restricciones de las fases 01 y 02 deben existir. Las
 * rutinas auxiliares de otras capacidades deben estar disponibles cuando se
 * invoquen.
 *
 * @note Implementa VA-1 para el visitante y VA-2 para el visitante o guía. No
 * posee tablas propias ni realiza escrituras. Las vistas descomponen las
 * operaciones relacionales y reemplazan cadenas WITH; los filtros de ruta,
 * rango y modo se aplican en las funciones.
 *
 * @security Las rutinas comprueban identidad y visibilidad de la ruta; las
 * vistas son auxiliares internas y no reciben concesiones directas según la
 * documentación original.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza los objetos del esquema rutasvzla y los esquemas
 * indicados en la sentencia. Las rutinas que fijan su propio search_path
 * utilizan esa configuración durante su ejecución.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Identifica los recorridos terminados y su fecha de inicio.
 *
 * @details Une recorrido con sobre y conserva las filas cuyo estado_recorrido
 * no es NULL. Proyecta la clave de ruta, identificador, estado y día de
 * inicio obtenido mediante conversión a DATE. El criterio excluye los
 * recorridos en curso.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_recorrido_terminado AS
SELECT r.id_recorrido, s.nombre_estado, s.nombre_municipio, s.nombre_ruta, r.estado_recorrido,
       r.fecha_hora_inicio::DATE AS dia
FROM recorrido r
JOIN sobre s ON s.id_recorrido = r.id_recorrido
WHERE r.estado_recorrido IS NOT NULL;

/**
 * @brief Recupera los pasos de los recorridos terminados.
 *
 * @details Une v_recorrido_terminado con transita por id_recorrido y conserva
 * la clave de ruta, estado, día de inicio, clave completa del hito y
 * fecha_hora_paso. Sirve como relación base para conteos y diferencias
 * temporales de VA-1.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_paso_terminado AS
SELECT rt.id_recorrido, rt.nombre_estado, rt.nombre_municipio, rt.nombre_ruta, rt.estado_recorrido, rt.dia,
       t.nombre_estado AS estado_hito, t.nombre_municipio AS municipio_hito,
       t.nombre_parroquia AS parroquia_hito, t.nombre_hito, t.fecha_hora_paso
FROM v_recorrido_terminado rt
JOIN transita t ON t.id_recorrido = rt.id_recorrido;

/**
 * @brief Identifica el último paso registrado de cada recorrido abandonado.
 *
 * @details Filtra v_paso_terminado por estado abandonado y utiliza DISTINCT
 * ON (id_recorrido), ordenando por fecha_hora_paso descendente dentro de cada
 * recorrido. Un recorrido sin pasos no produce fila. Si dos pasos tienen la
 * misma hora, no hay un desempate adicional explícito.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ultimo_paso_abandono AS
SELECT DISTINCT ON (p.id_recorrido) p.id_recorrido, p.nombre_estado, p.nombre_municipio, p.nombre_ruta,
       p.dia, p.estado_hito, p.municipio_hito, p.parroquia_hito, p.nombre_hito
FROM v_paso_terminado p
WHERE p.estado_recorrido = 'abandonado'
ORDER BY p.id_recorrido, p.fecha_hora_paso DESC;

/**
 * @brief Identifica los tramos asociados a los hitos y paradas de cada ruta.
 *
 * @details Une conforma con se_ubica_en y usa con esta_en; integra ambos
 * conjuntos mediante UNION para eliminar duplicados de la clave ruta-tramo.
 * te, tm, tv y tn representan estado, municipio, vía y número de tramo. No
 * infiere tramos intermedios de la red vial.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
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

/**
 * @brief Cuenta incidencias activas y preliminares por tramo.
 *
 * @details Une afecta_tramo con incidencia y agrupa por la clave completa del
 * tramo. count(*) FILTER calcula por separado los estados activa y
 * preliminar. Utiliza el estado operativo almacenado, sin recalcular el
 * vencimiento de cada incidencia.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_tramo_incidencias_conteo AS
SELECT a.nombre_estado AS te, a.nombre_municipio AS tm, a.nombre_via AS tv, a.numero_tramo AS tn,
       count(*) FILTER (WHERE i.estado_operativo = 'activa') AS activas,
       count(*) FILTER (WHERE i.estado_operativo = 'preliminar') AS preliminares
FROM afecta_tramo a
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
GROUP BY a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo;

/**
 * @brief Selecciona la incidencia activa de menor número por tramo.
 *
 * @details Filtra las incidencias almacenadas como activas y utiliza DISTINCT
 * ON sobre la clave de tramo, ordenando por dicha clave y numero_reporte.
 * Construye un objeto JSONB con numero y narrativa que permite explicar el
 * descarte del candidato. No selecciona por gravedad ni por fecha.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_tramo_primera_activa AS
SELECT DISTINCT ON (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
       a.nombre_estado AS te, a.nombre_municipio AS tm, a.nombre_via AS tv, a.numero_tramo AS tn,
       jsonb_build_object('numero', i.numero_reporte, 'narrativa', i.narrativa_evento) AS incidencia
FROM afecta_tramo a
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
WHERE i.estado_operativo = 'activa'
ORDER BY a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo, i.numero_reporte;

/**
 * @brief Enumera los tramos vecinos y las condiciones que pueden impedir un
 * desvío.
 *
 * @details Parte de v_tramo_vecino, que representa ambos sentidos de conecta.
 * Une la vía del tramo destino y marca cerrada si su estado es cierre total
 * por mantenimiento. Incorpora mediante LEFT JOIN la primera incidencia
 * activa del vecino. DISTINCT elimina proyecciones idénticas. La
 * compatibilidad con el modo de transporte se comprueba posteriormente.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_tramo_candidato AS
SELECT DISTINCT v.nombre_estado AS te, v.nombre_municipio AS tm, v.nombre_via AS tv, v.numero_tramo AS tn,
       v.estado AS de, v.municipio AS dm, v.via AS dv, v.tramo AS dn,
       vi.estado_via = 'cierre total por mantenimiento' AS cerrada, pa.incidencia
FROM v_tramo_vecino v
JOIN via vi ON vi.nombre_estado = v.estado AND vi.nombre_municipio = v.municipio AND vi.nombre_via = v.via
LEFT JOIN v_tramo_primera_activa pa ON pa.te = v.estado AND pa.tm = v.municipio AND pa.tv = v.via
                                   AND pa.tn = v.tramo;

-- Qué hace: Calcula por hito cuántos pasaron, cuántos abandonaron y el tiempo real entre hitos (VA-1).
/**
 * @brief Calcula indicadores de paso, abandono y tiempo real entre hitos de
 * una ruta.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @param p_desde Primer día del rango inclusivo; NULL indica ausencia de
 * límite inferior (DATE DEFAULT NULL).
 *
 * @param p_hasta Último día del rango inclusivo; NULL indica ausencia de
 * límite superior (DATE DEFAULT NULL).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - orden: Posición dentro de la secuencia (INTEGER).
 * - estado_hito: Estado del hito (VARCHAR).
 * - municipio_hito: Municipio del hito (VARCHAR).
 * - parroquia_hito: Parroquia del hito (VARCHAR).
 * - nombre_hito: Nombre del hito (VARCHAR).
 * - total_recorridos: Total de recorridos terminados en el rango (INTEGER).
 * - porcentaje_paso: Porcentaje de recorridos terminados que registraron el paso (NUMERIC).
 * - minutos_desde_anterior: Tiempo medio en minutos desde el hito anterior, o NULL sin pares (NUMERIC).
 * - abandonos: Cantidad de abandonos cuyo último paso fue el hito (INTEGER).
 * - hito_abandono: Indica si el hito tiene el máximo positivo de abandonos (BOOLEAN).
 * - completados: Total de recorridos completados (INTEGER).
 * - abandonados: Total de recorridos abandonados (INTEGER).
 *
 * @details Resuelve al visitante y comprueba visibilidad. Valida el rango de
 * fechas, aplicado al día de inicio de los recorridos terminados. Cuenta los
 * completados y abandonados; si no hay recorridos terminados retorna sin
 * filas.
 *
 * Obtiene el máximo número de abandonos por hito de la secuencia actual. Un
 * cursor recorre conforma por orden y utiliza lag() para identificar el hito
 * anterior, excluyendo las paradas. Para cada hito cuenta pasos de los
 * recorridos terminados y calcula porcentaje_paso = round(100 * pasos /
 * total, 2).
 *
 * Calcula la media de las diferencias de hora entre pasos del mismo recorrido
 * por el hito actual y su predecesor, utilizando extract(EPOCH)/60 y redondeo
 * a dos decimales. Si no existen pares, o es el primer hito, el resultado es
 * NULL. Cuenta los abandonos cuyo último paso fue ese hito y marca como
 * hito_abandono los que igualan el máximo positivo (puede haber empate).
 * Emite una fila por hito con RETURN NEXT. Implementa VA-1.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception invalid_parameter_value La fecha inicial del rango es posterior
 * a la final.
 *
 * @note Los totales de recorridos, completados y abandonados se repiten en
 * cada fila para V04. Los indicadores se construyen sobre la secuencia actual
 * y los pasos históricos registrados.
 *
 * @see fn_visitante_actual
 * @see fn_ruta_visible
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

-- Qué hace: Propone tramos conectados como desvío cuando la ruta tiene incidencias (VA-2).
/**
 * @brief Consulta alternativas de desvío para tramos de una ruta con
 * incidencias.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @param p_modo Modalidad de transporte solicitada; NULL permite utilizar la
 * preferencia de la ruta dinámica (VARCHAR DEFAULT NULL).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - estado_tramo: Estado del tramo afectado (VARCHAR).
 * - municipio_tramo: Municipio del tramo afectado (VARCHAR).
 * - nombre_via: Nombre de la vía afectada (VARCHAR).
 * - numero_tramo: Número del tramo afectado (INTEGER).
 * - incidencias_activas: Cantidad de incidencias activas (INTEGER).
 * - incidencias_preliminares: Cantidad de incidencias preliminares (INTEGER).
 * - aviso: Tipo de aviso: informativo, desvío o sin desvío (VARCHAR).
 * - estado_desvio: Estado del tramo alternativo, o NULL (VARCHAR).
 * - municipio_desvio: Municipio del tramo alternativo, o NULL (VARCHAR).
 * - via_desvio: Vía del tramo alternativo, o NULL (VARCHAR).
 * - tramo_desvio: Número del tramo alternativo, o NULL (INTEGER).
 * - modo: Modo de transporte aplicado (VARCHAR).
 * - incidencias: Arreglo JSONB de incidencias del tramo afectado (JSONB).
 * - conectados: Arreglo JSONB de vecinos y condiciones de descarte (JSONB).
 *
 * @details Intenta resolver la identidad del visitante y, ante
 * insufficient_privilege, la del guía. Comprueba visibilidad mediante
 * fn_ruta_visible y utiliza COALESCE para priorizar la preferencia de la ruta
 * dinámica sobre p_modo. Rechaza modos fuera de a pie, bicicleta, transporte
 * público y vehículo adaptado.
 *
 * Un cursor recorre los tramos de la ruta con incidencias activas o
 * preliminares. Para cada tramo agrega el detalle de reportes y sus conteos.
 * Si solo hay preliminares, devuelve aviso informativo y un arreglo vacío de
 * conectados.
 *
 * Si hay activas, construye conectados con los vecinos y las condiciones de
 * descarte: vía cerrada, modo no permitido o incidencia activa. Luego
 * selecciona los vecinos cuya vía admite el modo mediante via_modo, no tiene
 * cierre total y no presenta una incidencia activa. Emite una fila por vecino
 * válido con aviso desvío; si no hay ninguno, devuelve una fila con aviso sin
 * desvío. Implementa VA-2 y V06.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception invalid_parameter_value Elija el modo de transporte: a pie,
 * bicicleta, transporte público o vehículo adaptado.
 *
 * @note Consulta los estados operativos almacenados de las incidencias. No
 * realiza búsqueda recursiva, cálculo de ruta alternativa completa ni
 * comprobación de sentido de circulación adicional a las relaciones
 * utilizadas.
 *
 * @see fn_visitante_actual
 * @see fn_guia_actual
 * @see fn_ruta_visible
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