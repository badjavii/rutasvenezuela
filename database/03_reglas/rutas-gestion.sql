-- ============================================================
/**
 * @file database/03_reglas/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Reglas y operaciones de rutas gestion.
 * @note Las restricciones conservan la autoridad del gestor.
 */
-- ============================================================

-- 03_reglas/rutas-gestion.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/rutas-gestion/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Registrar o modificar una ruta envía la ruta, su tipo, su creador y su secuencia
-- completa juntos (sección 8 de la spec). Por eso RR-34, RR-35, RR-36, RR-108,
-- RR-109, RR-110 y RR-111 se verifican al confirmar, con triggers de restricción
-- diferidos. RR-111 además necesita esperar a que terminen las cascadas: renombrar
-- un municipio cambia el de la ruta y el del hito en pasos distintos.
--
-- Cada regla se revisa por ruta con una función fn_verificar_*. Los triggers la
-- llaman con la ruta de la fila antes del cambio (OLD) y después (NEW): una fila
-- puede salir de una ruta y entrar en otra. Si la ruta ya no existe, no hay nada
-- que exigir. Como conforma nombra las columnas de la ruta distinto que usa, cada
-- trigger pasa sus nombres en TG_ARGV y la fila se lee como jsonb.

-- RR-35
-- ------------------------------------------------------------
/**
 * @brief Comprueba la especialización de la ruta.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de una condición de integridad.
 * @rr RR-35
 */
CREATE FUNCTION fn_verificar_tipo_ruta(
    p_estado ruta_turistica.nombre_estado%TYPE,
    p_municipio ruta_turistica.nombre_municipio%TYPE,
    p_ruta ruta_turistica.nombre_ruta%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_es_fija boolean;
    v_es_dinamica boolean;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ruta_turistica
                   WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                     AND nombre_ruta = p_ruta) THEN
        RETURN;
    END IF;
    v_es_fija := EXISTS (SELECT 1 FROM ruta_fija
                         WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                           AND nombre_ruta = p_ruta);
    v_es_dinamica := EXISTS (SELECT 1 FROM ruta_dinamica
                             WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                               AND nombre_ruta = p_ruta);
    IF v_es_fija = v_es_dinamica THEN
        RAISE EXCEPTION 'RR-35: la ruta % (%, %) debe ser fija o dinámica, exactamente una de las dos.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- RR-36
-- ------------------------------------------------------------
/**
 * @brief Comprueba la asociación de la ruta dinámica con su creador.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de una condición de integridad.
 * @rr RR-36
 */
CREATE FUNCTION fn_verificar_creador_ruta(
    p_estado ruta_turistica.nombre_estado%TYPE,
    p_municipio ruta_turistica.nombre_municipio%TYPE,
    p_ruta ruta_turistica.nombre_ruta%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM ruta_dinamica
               WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                 AND nombre_ruta = p_ruta)
       AND NOT EXISTS (SELECT 1 FROM crea
                       WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                         AND nombre_ruta = p_ruta) THEN
        RAISE EXCEPTION 'RR-36: la ruta dinámica % (%, %) debe tener el visitante que la creó.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- RR-34, RR-108, RR-109, RR-110 y RR-111: la secuencia de hitos y paradas de una ruta.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la secuencia de hitos.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de una condición de integridad.
 * @rr RR-34, RR-108, RR-109, RR-110, RR-111
 */
CREATE FUNCTION fn_verificar_secuencia_ruta(
    p_estado ruta_turistica.nombre_estado%TYPE,
    p_municipio ruta_turistica.nombre_municipio%TYPE,
    p_ruta ruta_turistica.nombre_ruta%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_elementos integer;
    v_ultimo integer;
    v_primer_hito integer;
    v_ultimo_hito integer;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ruta_turistica
                   WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                     AND nombre_ruta = p_ruta) THEN
        RETURN;
    END IF;

    SELECT count(*), min(orden), max(orden) INTO v_elementos, v_primer_hito, v_ultimo_hito
    FROM conforma
    WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;

    -- RR-34
    IF v_elementos < 2 THEN
        RAISE EXCEPTION 'RR-34: la ruta % (%, %) debe tener al menos dos hitos: el de origen y el de destino.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-108: ningún número de orden se repite entre hitos y paradas. Dentro de cada
    -- tabla lo garantizan además uq_conforma_orden y uq_usa_orden.
    -- Entre las dos tablas basta ver si algún orden está en ambas (INTERSECT).
    IF EXISTS (SELECT orden FROM conforma
               WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta
               INTERSECT
               SELECT orden FROM usa
               WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta) THEN
        RAISE EXCEPTION 'RR-108: en la ruta % (%, %) dos elementos tienen el mismo número de orden.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-109: empieza en 1 con un hito y no deja huecos. Como los órdenes son
    -- distintos y positivos (RR-108), no hay huecos si el mayor es igual a la cantidad.
    IF v_primer_hito <> 1 THEN
        RAISE EXCEPTION 'RR-109: la secuencia de la ruta % (%, %) debe empezar en 1 con un hito.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
    SELECT v_elementos + count(*), greatest(v_ultimo_hito, max(orden)) INTO v_elementos, v_ultimo
    FROM usa
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta;
    IF v_ultimo <> v_elementos THEN
        RAISE EXCEPTION 'RR-109: la secuencia de la ruta % (%, %) no puede dejar huecos.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-110: toda parada tiene un hito antes y otro después.
    IF EXISTS (SELECT 1 FROM usa
               WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta
                 AND (orden < v_primer_hito OR orden > v_ultimo_hito)) THEN
        RAISE EXCEPTION 'RR-110: en la ruta % (%, %) cada parada debe tener un hito antes y otro después.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-111: el hito de orden 1, que es el origen, está en el municipio de la ruta.
    IF EXISTS (SELECT 1 FROM conforma
               WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta
                 AND orden = 1
                 AND (estado_hito <> estado_ruta OR municipio_hito <> municipio_ruta)) THEN
        RAISE EXCEPTION 'RR-111: el origen de la ruta % (%, %) debe estar en su municipio.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Funciones de trigger: leen la ruta de OLD y de NEW con los nombres de columna de
-- TG_ARGV y llaman a la verificación.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición ruta turistica tipo según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_ruta_turistica_tipo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_fila jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_fila := to_jsonb(OLD);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_tipo_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_fila := to_jsonb(NEW);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_tipo_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición ruta dinamica creador según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_ruta_dinamica_creador() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_fila jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_fila := to_jsonb(OLD);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_creador_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_fila := to_jsonb(NEW);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_creador_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición ruta turistica secuencia según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_ruta_turistica_secuencia() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_fila jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_fila := to_jsonb(OLD);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_secuencia_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_fila := to_jsonb(NEW);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_secuencia_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    RETURN NULL;
END;
$$;

-- RR-35: una ruta nueva o renombrada, y la fila de su subclase que entra, sale o se mueve.
CREATE CONSTRAINT TRIGGER tg_ruta_turistica_tipo
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON ruta_turistica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_tipo('nombre_estado', 'nombre_municipio', 'nombre_ruta');

CREATE CONSTRAINT TRIGGER tg_ruta_fija_tipo
    AFTER INSERT OR UPDATE OR DELETE ON ruta_fija
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_tipo('nombre_estado', 'nombre_municipio', 'nombre_ruta');

CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_tipo
    AFTER INSERT OR UPDATE OR DELETE ON ruta_dinamica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_tipo('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- RR-36: una ruta dinámica nueva o renombrada, y su creador que sale o se mueve.
CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_creador
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON ruta_dinamica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_dinamica_creador('nombre_estado', 'nombre_municipio', 'nombre_ruta');

CREATE CONSTRAINT TRIGGER tg_crea_creador
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON crea
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_dinamica_creador('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- RR-34, RR-108, RR-109, RR-110 y RR-111: una ruta nueva o renombrada, y cualquier
-- cambio en sus hitos o paradas.
CREATE CONSTRAINT TRIGGER tg_ruta_turistica_secuencia
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON ruta_turistica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_secuencia('nombre_estado', 'nombre_municipio', 'nombre_ruta');

CREATE CONSTRAINT TRIGGER tg_conforma_secuencia
    AFTER INSERT OR UPDATE OR DELETE ON conforma
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_secuencia('estado_ruta', 'municipio_ruta', 'nombre_ruta');

CREATE CONSTRAINT TRIGGER tg_usa_secuencia
    AFTER INSERT OR UPDATE OR DELETE ON usa
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_secuencia('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- RR-107: se verifica al escribir la ruta fija o al cambiar los datos de su ruta.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición ruta fija datos según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 * @throws 23514: incumplimiento de una condición de integridad.
 * @rr RR-107
 */
CREATE FUNCTION tf_ruta_fija_datos() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1
               FROM ruta_turistica r
               JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado
                               AND f.nombre_municipio = r.nombre_municipio
                               AND f.nombre_ruta = r.nombre_ruta
               WHERE r.nombre_estado = NEW.nombre_estado AND r.nombre_municipio = NEW.nombre_municipio
                 AND r.nombre_ruta = NEW.nombre_ruta
                 AND (r.duracion_estimada IS NULL OR r.mejor_horario_inicio IS NULL
                      OR r.nivel_dificultad IS NULL)) THEN
        RAISE EXCEPTION 'RR-107: la ruta fija % (%, %) debe tener duración estimada, mejor horario de inicio y nivel de dificultad.',
            NEW.nombre_ruta, NEW.nombre_municipio, NEW.nombre_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER tg_ruta_fija_datos
    AFTER INSERT OR UPDATE ON ruta_fija
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_fija_datos();

CREATE TRIGGER tg_ruta_turistica_datos
    AFTER UPDATE OF duracion_estimada, mejor_horario_inicio, nivel_dificultad ON ruta_turistica
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_fija_datos();

-- ============================================================
-- Rutinas que llama la aplicación: HU-17.1 a HU-17.4 (administrador, rutas fijas),
-- HU-25.1 a HU-25.4 y HU-03 (visitante). Cada una comprueba la cuenta con la función
-- de identidad de su actor (contrato de seguridad, sección 4).
--
-- La secuencia llega completa como un arreglo JSON (sección 8 de la spec): cada
-- elemento es un hito, {"tipo": "hito", "estado", "municipio", "parroquia", "nombre"},
-- o una parada, {"tipo": "parada", "codigo"}, y su número de orden es su posición,
-- empezando en 1. Así un solo número de orden cubre hitos y paradas (RR-108).
-- ============================================================

-- ------------------------------------------------------------
/**
 * @brief Reemplaza la secuencia de hitos y paradas de una ruta.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @param[in] p_secuencia Arreglo JSON con los elementos en orden.
 * @param[in] p_admite_paradas Falso para una ruta dinámica, que solo lleva hitos.
 * @throws 22023: la secuencia no es un arreglo o un elemento no es hito ni parada.
 * @throws 23503: el hito o la parada no existe.
 * @throws 23505: un hito o una parada aparece dos veces.
 * @throws 23514: la secuencia incumple RR-34, RR-108, RR-109, RR-110 o RR-111.
 * @security Interna: sin EXECUTE para los roles; la llaman las rutinas de esta capacidad.
 * @rr RR-34, RR-108, RR-109, RR-110, RR-111
 */
CREATE PROCEDURE sp_guardar_secuencia_ruta(
    p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, p_secuencia JSONB, p_admite_paradas BOOLEAN)
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_elemento JSONB;
    v_orden BIGINT;
    v_clave TEXT;
BEGIN
    IF p_secuencia IS NULL OR jsonb_typeof(p_secuencia) <> 'array' THEN
        RAISE EXCEPTION 'La secuencia de la ruta % debe ser una lista de elementos.', p_ruta
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    DELETE FROM conforma
    WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;
    DELETE FROM usa
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta;

    FOR v_elemento, v_orden IN
        SELECT e.value, e.ordinality FROM jsonb_array_elements(p_secuencia) WITH ORDINALITY e LOOP
        IF v_elemento ->> 'tipo' = 'hito' THEN
            INSERT INTO conforma (estado_ruta, municipio_ruta, nombre_ruta,
                                  estado_hito, municipio_hito, parroquia_hito, nombre_hito, orden)
            VALUES (p_estado, p_municipio, p_ruta, v_elemento ->> 'estado', v_elemento ->> 'municipio',
                    v_elemento ->> 'parroquia', v_elemento ->> 'nombre', v_orden);
        ELSIF v_elemento ->> 'tipo' = 'parada' AND p_admite_paradas THEN
            INSERT INTO usa (codigo_terminal, nombre_estado, nombre_municipio, nombre_ruta, orden)
            VALUES (v_elemento ->> 'codigo', p_estado, p_municipio, p_ruta, v_orden);
        ELSE
            RAISE EXCEPTION 'El elemento % de la secuencia debe ser %.', v_orden,
                CASE WHEN p_admite_paradas THEN 'un hito o una parada' ELSE 'un hito' END
                USING ERRCODE = 'invalid_parameter_value';
        END IF;
    END LOOP;

    -- Las reglas de la secuencia se verifican de nuevo al confirmar; revisarlas aquí
    -- devuelve el error en la misma llamada.
    PERFORM fn_verificar_secuencia_ruta(p_estado, p_municipio, p_ruta);
EXCEPTION
    WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'El elemento % de la secuencia no existe: revise %.', v_orden,
            CASE v_clave WHEN 'fk_conforma_hito' THEN 'el hito' ELSE 'la parada' END
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'El elemento % de la secuencia ya está en la ruta: un hito o una parada no se repite.', v_orden
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- ------------------------------------------------------------
-- Vistas de apoyo de las consultas de rutas. Cada una resume una lista hija por ruta,
-- para unirlas con LEFT JOIN en vez de poner una subconsulta en el SELECT o en el FROM.
-- Sin GRANT: solo las leen las funciones SECURITY DEFINER.
-- ------------------------------------------------------------
-- Cada elemento de la secuencia de cada ruta, hito o parada, como objeto JSON.
CREATE VIEW v_secuencia_elemento AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta, c.orden,
       jsonb_build_object('orden', c.orden, 'tipo', 'hito', 'estado', c.estado_hito,
                          'municipio', c.municipio_hito, 'parroquia', c.parroquia_hito,
                          'nombre', c.nombre_hito) AS elemento
FROM conforma c
UNION ALL
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta, u.orden,
       jsonb_build_object('orden', u.orden, 'tipo', 'parada', 'codigo', u.codigo_terminal,
                          'nombre', p.nombre_parada, 'modalidad', p.modalidad)
FROM usa u
JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal;

CREATE VIEW v_ruta_conteo_hitos AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta, count(*)::INTEGER AS hitos
FROM conforma c
GROUP BY c.estado_ruta, c.municipio_ruta, c.nombre_ruta;

CREATE VIEW v_ruta_conteo_paradas AS
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta, count(*)::INTEGER AS paradas
FROM usa u
GROUP BY u.nombre_estado, u.nombre_municipio, u.nombre_ruta;

CREATE VIEW v_ruta_conteo_recorridos AS
SELECT s.nombre_estado, s.nombre_municipio, s.nombre_ruta, count(*)::INTEGER AS recorridos
FROM sobre s
GROUP BY s.nombre_estado, s.nombre_municipio, s.nombre_ruta;

-- Los guías adscritos a cada ruta fija: cuántos, sus RTN y sus datos en JSON.
CREATE VIEW v_ruta_guias AS
SELECT s.nombre_estado, s.nombre_municipio, s.nombre_ruta, count(*)::INTEGER AS guias,
       array_agg(s.rtn ORDER BY s.rtn) AS rtn_guias,
       jsonb_agg(jsonb_build_object('rtn', g.rtn, 'codigo_licencia', g.codigo_licencia,
                                    'acreditacion', g.acreditacion)
                 ORDER BY g.rtn, g.codigo_licencia) AS datos_guias
FROM sirve s
JOIN guia g ON g.rtn = s.rtn AND g.codigo_licencia = s.codigo_licencia
GROUP BY s.nombre_estado, s.nombre_municipio, s.nombre_ruta;

-- Las evaluaciones de cada ruta y su calificación promedio, con un decimal.
CREATE VIEW v_ruta_evaluacion AS
SELECT o.nombre_estado, o.nombre_municipio, o.nombre_ruta, count(*)::INTEGER AS evaluaciones,
       round(avg(e.calificacion), 1) AS calificacion_promedio
FROM evalua_ruta o
JOIN evaluacion_experiencia e ON e.codigo_resena = o.codigo_resena
GROUP BY o.nombre_estado, o.nombre_municipio, o.nombre_ruta;

-- Las categorías de los hitos de cada ruta, sin repetir.
CREATE VIEW v_ruta_categorias AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta,
       array_agg(DISTINCT k.denominacion ORDER BY k.denominacion) AS categorias
FROM conforma c
JOIN clasifica k ON k.nombre_estado = c.estado_hito AND k.nombre_municipio = c.municipio_hito
                AND k.nombre_parroquia = c.parroquia_hito AND k.nombre_hito = c.nombre_hito
GROUP BY c.estado_ruta, c.municipio_ruta, c.nombre_ruta;

-- V04: cada paso de cada ruta con la distancia desde el paso anterior (la de HU-04,
-- criterio 4, de v_punto_ruta_acumulado), la clave del hito para enlazar su ficha
-- (V03) y la modalidad de la parada.
CREATE VIEW v_ruta_paso AS
SELECT pr.estado_ruta, pr.municipio_ruta, pr.nombre_ruta, pr.orden, pr.tipo, pr.nombre, pt.modalidad,
       pr.latitud, pr.longitud, c.estado_hito, c.municipio_hito, c.parroquia_hito,
       round(pr.acumulado_m - lag(pr.acumulado_m) OVER (PARTITION BY pr.estado_ruta, pr.municipio_ruta,
                                                                    pr.nombre_ruta
                                                       ORDER BY pr.orden)) AS distancia_m
FROM v_punto_ruta_acumulado pr
LEFT JOIN conforma c ON pr.tipo = 'hito' AND c.estado_ruta = pr.estado_ruta
                    AND c.municipio_ruta = pr.municipio_ruta AND c.nombre_ruta = pr.nombre_ruta
                    AND c.orden = pr.orden
LEFT JOIN usa u ON pr.tipo = 'parada' AND u.nombre_estado = pr.estado_ruta
               AND u.nombre_municipio = pr.municipio_ruta AND u.nombre_ruta = pr.nombre_ruta
               AND u.orden = pr.orden
LEFT JOIN parada_transporte pt ON pt.codigo_terminal = u.codigo_terminal;

CREATE VIEW v_ruta_pasos AS
SELECT x.estado_ruta, x.municipio_ruta, x.nombre_ruta,
       jsonb_agg(jsonb_build_object(
           'orden', x.orden, 'tipo', x.tipo, 'nombre', x.nombre, 'modalidad', x.modalidad,
           'estado', x.estado_hito, 'municipio', x.municipio_hito, 'parroquia', x.parroquia_hito,
           'latitud', x.latitud::DOUBLE PRECISION, 'longitud', x.longitud::DOUBLE PRECISION,
           'distancia_m', x.distancia_m) ORDER BY x.orden) AS pasos
FROM v_ruta_paso x
GROUP BY x.estado_ruta, x.municipio_ruta, x.nombre_ruta;

-- ------------------------------------------------------------
/**
 * @brief Devuelve la secuencia de una ruta como arreglo JSON, en orden.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @return Arreglo con orden, tipo y datos de cada hito o parada.
 * @security Interna: sin EXECUTE para los roles.
 */
CREATE FUNCTION fn_secuencia_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR) RETURNS JSONB
LANGUAGE sql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
    SELECT COALESCE(jsonb_agg(s.elemento ORDER BY s.orden), '[]'::jsonb)
    FROM v_secuencia_elemento s
    WHERE s.estado_ruta = p_estado AND s.municipio_ruta = p_municipio AND s.nombre_ruta = p_ruta
$$;

-- ------------------------------------------------------------
/**
 * @brief Nombra el historial que impide eliminar una ruta.
 * @param[in] p_clave Restricción que impidió el borrado.
 * @return recorridos, experiencias, contrataciones de guía o evaluaciones.
 * @security Interna: sin EXECUTE para los roles.
 */
CREATE FUNCTION fn_historial_ruta(p_clave TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_clave = 'fk_sobre_ruta_turistica' THEN 'recorridos'
        WHEN p_clave LIKE 'fk_transcurre%' THEN 'experiencias'
        WHEN p_clave LIKE 'fk_contrata_ruta%' THEN 'contrataciones de guía'
        WHEN p_clave LIKE 'fk_evalua_ruta%' THEN 'evaluaciones'
        ELSE 'registros asociados'
    END
$$;

-- ------------------------------------------------------------
/**
 * @brief Escribe los datos y la clave de una ruta, con mensajes claros si chocan.
 * @param[in] p_estado Estado actual, o NULL para una ruta nueva.
 * @param[in] p_municipio Municipio actual, o NULL para una ruta nueva.
 * @param[in] p_nombre Nombre actual, o NULL para una ruta nueva.
 * @param[in] p_nuevo_estado Estado que queda.
 * @param[in] p_nuevo_municipio Municipio que queda.
 * @param[in] p_nuevo_nombre Nombre que queda.
 * @param[in] p_duracion Duración estimada en minutos.
 * @param[in] p_horario Mejor horario de inicio.
 * @param[in] p_dificultad Nivel de dificultad.
 * @throws 23505: ya existe una ruta con ese nombre en el municipio; el mensaje no
 *         dice de quién es (sección 8 de la spec).
 * @throws 23503: el municipio no existe.
 * @throws 23514: incumple RR-106 o RR-107.
 * @security Interna: sin EXECUTE para los roles.
 * @rr RR-106, RR-107
 */
CREATE PROCEDURE sp_guardar_ruta_turistica(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR)
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    IF p_nombre IS NULL THEN
        INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta, duracion_estimada,
                                    mejor_horario_inicio, nivel_dificultad)
        VALUES (p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, p_duracion, p_horario, p_dificultad);
    ELSE
        -- Cambiar la clave arrastra secuencia, subclase, creador y guías (ON UPDATE CASCADE).
        UPDATE ruta_turistica
        SET nombre_estado = p_nuevo_estado, nombre_municipio = p_nuevo_municipio, nombre_ruta = p_nuevo_nombre,
            duracion_estimada = p_duracion, mejor_horario_inicio = p_horario, nivel_dificultad = p_dificultad
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_nombre;
    END IF;
EXCEPTION WHEN unique_violation OR foreign_key_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    IF v_clave = 'pk_ruta_turistica' THEN
        RAISE EXCEPTION 'Ya existe una ruta llamada % en %, %.', p_nuevo_nombre, p_nuevo_municipio, p_nuevo_estado
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    ELSIF v_clave = 'fk_ruta_turistica_municipio' THEN
        RAISE EXCEPTION 'El municipio % no existe en el estado %.', p_nuevo_municipio, p_nuevo_estado
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END IF;
    RAISE;
END;
$$;

-- ------------------------------------------
-- HU-17.1: la ruta, sus datos (criterio 4, RR-107) y su secuencia (criterios 1 a 3).
-- El nombre repetido en el mismo municipio lo rechaza la clave (criterio 5).
-- ------------------------------------------------------------
/**
 * @brief Registra una ruta fija con su secuencia de hitos y paradas.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_nombre Nombre de la ruta.
 * @param[in] p_duracion Duración estimada en minutos.
 * @param[in] p_horario Mejor horario de inicio.
 * @param[in] p_dificultad Nivel de dificultad: baja, media o alta.
 * @param[in] p_secuencia Arreglo JSON de hitos y paradas en orden.
 * @throws 23505: ya existe una ruta con ese nombre en el municipio.
 * @throws 23503: el municipio, un hito o una parada no existe.
 * @throws 23514: incumple RR-34, RR-107 o RR-108 a RR-111.
 * @throws 22023: un elemento de la secuencia no es hito ni parada.
 * @security Resuelve la identidad mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 * @rr RR-34, RR-107, RR-108, RR-109, RR-110, RR-111
 */
CREATE PROCEDURE sp_registrar_ruta_fija(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR, p_duracion INTEGER, p_horario TIME,
    p_dificultad VARCHAR, p_secuencia JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    CALL sp_guardar_ruta_turistica(NULL, NULL, NULL, p_estado, p_municipio, p_nombre,
                                   p_duracion, p_horario, p_dificultad);
    -- RR-107 se verifica al insertar la ruta fija.
    INSERT INTO ruta_fija (nombre_estado, nombre_municipio, nombre_ruta) VALUES (p_estado, p_municipio, p_nombre);
    CALL sp_guardar_secuencia_ruta(p_estado, p_municipio, p_nombre, p_secuencia, true);
END;
$$;

-- ------------------------------------------
-- HU-17.2, criterio 1: el listado de rutas fijas, con cuántos hitos, paradas y guías tienen.
-- ------------------------------------------------------------
/**
 * @brief Lista las rutas fijas.
 * @return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos INTEGER, paradas INTEGER, guias INTEGER).
 * @security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_rutas_fijas()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, duracion_estimada INTEGER,
               mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos INTEGER, paradas INTEGER, guias INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT r.nombre_estado, r.nombre_municipio, r.nombre_ruta, r.duracion_estimada,
               r.mejor_horario_inicio, r.nivel_dificultad,
               COALESCE(h.hitos, 0), COALESCE(u.paradas, 0), COALESCE(g.guias, 0)
        FROM ruta_turistica r
        JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                        AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_conteo_hitos h ON h.estado_ruta = r.nombre_estado AND h.municipio_ruta = r.nombre_municipio
                                       AND h.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_conteo_paradas u ON u.nombre_estado = r.nombre_estado
                                         AND u.nombre_municipio = r.nombre_municipio
                                         AND u.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_guias g ON g.nombre_estado = r.nombre_estado AND g.nombre_municipio = r.nombre_municipio
                                AND g.nombre_ruta = r.nombre_ruta
        ORDER BY r.nombre_estado, r.nombre_municipio, r.nombre_ruta;
END;
$$;

-- ------------------------------------------
-- V17: los hitos y las paradas que el administrador puede poner en la secuencia de una
-- ruta fija (HU-17.1, criterio 1, y HU-17.3, criterio 1). La parada lleva el estado y
-- el municipio del tramo donde está (esta_en) y su modalidad.
-- ------------------------------------------------------------
/**
 * @brief Lista los hitos y las paradas disponibles para la secuencia de una ruta fija.
 * @return Resultado de tipo TABLE (tipo TEXT, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR, nombre VARCHAR, codigo_terminal VARCHAR, modalidad VARCHAR).
 * @throws 42501: la cuenta no es de un administrador.
 * @security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_elementos_ruta_fija()
RETURNS TABLE (tipo TEXT, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR,
               nombre VARCHAR, codigo_terminal VARCHAR, modalidad VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT 'hito'::TEXT, h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito,
               NULL::VARCHAR, NULL::VARCHAR
        FROM hito h
        UNION ALL
        SELECT 'parada'::TEXT, e.nombre_estado, e.nombre_municipio, NULL::VARCHAR, p.nombre_parada,
               p.codigo_terminal, p.modalidad
        FROM parada_transporte p
        LEFT JOIN esta_en e ON e.codigo_terminal = p.codigo_terminal
        ORDER BY 1, 2, 3, 5;
END;
$$;

-- ------------------------------------------
-- HU-17.2, criterio 2: secuencia, duración, horario, dificultad y guías de una ruta.
-- ------------------------------------------------------------
/**
 * @brief Muestra una ruta fija con su secuencia y sus guías.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_nombre Nombre de la ruta.
 * @return Resultado de tipo TABLE (duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR, secuencia JSONB, guias JSONB).
 * @throws P0002: la ruta fija no existe.
 * @security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_ruta_fija(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
RETURNS TABLE (duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR,
               secuencia JSONB, guias JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               fn_secuencia_ruta(r.nombre_estado, r.nombre_municipio, r.nombre_ruta),
               COALESCE(g.datos_guias, '[]'::jsonb)
        FROM ruta_turistica r
        JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                        AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_guias g ON g.nombre_estado = r.nombre_estado AND g.nombre_municipio = r.nombre_municipio
                                AND g.nombre_ruta = r.nombre_ruta
        WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_nombre;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- ------------------------------------------
-- HU-17.3: datos, nombre y secuencia (criterio 1). Si el nombre choca con otra ruta,
-- se rechaza (criterio 5). Los criterios 2 a 4 los vuelven a exigir RR-34, RR-107 y
-- RR-108 a RR-111. p_secuencia en NULL conserva la secuencia que tiene.
-- ------------------------------------------------------------
/**
 * @brief Modifica una ruta fija.
 * @param[in] p_estado Estado actual de la ruta.
 * @param[in] p_municipio Municipio actual de la ruta.
 * @param[in] p_nombre Nombre actual de la ruta.
 * @param[in] p_nuevo_estado Estado nuevo.
 * @param[in] p_nuevo_municipio Municipio nuevo.
 * @param[in] p_nuevo_nombre Nombre nuevo.
 * @param[in] p_duracion Duración estimada en minutos.
 * @param[in] p_horario Mejor horario de inicio.
 * @param[in] p_dificultad Nivel de dificultad.
 * @param[in] p_secuencia Secuencia completa nueva, o NULL para conservarla.
 * @throws P0002: la ruta fija no existe.
 * @throws 23505: ya existe otra ruta con el nombre nuevo.
 * @throws 23514: incumple RR-34, RR-107 o RR-108 a RR-111.
 * @security Resuelve la identidad mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 * @rr RR-34, RR-107, RR-108, RR-109, RR-110, RR-111
 */
CREATE PROCEDURE sp_modificar_ruta_fija(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR, p_secuencia JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Bloquear la ruta fija: otra modificación de la misma ruta espera a esta.
    PERFORM 1 FROM ruta_fija
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_nombre
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    CALL sp_guardar_ruta_turistica(p_estado, p_municipio, p_nombre, p_nuevo_estado, p_nuevo_municipio,
                                   p_nuevo_nombre, p_duracion, p_horario, p_dificultad);
    IF p_secuencia IS NOT NULL THEN
        CALL sp_guardar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, p_secuencia, true);
    ELSE
        PERFORM fn_verificar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre);
    END IF;
END;
$$;

-- ------------------------------------------
-- HU-17.4: sin historial se elimina con su secuencia y sus guías (criterio 1). Con
-- recorridos, experiencias o contrataciones, las claves con ON DELETE RESTRICT lo
-- impiden y el mensaje dice qué tiene (criterio 2).
-- ------------------------------------------------------------
/**
 * @brief Elimina una ruta fija sin historial.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_nombre Nombre de la ruta.
 * @throws P0002: la ruta fija no existe.
 * @throws 23001: la ruta tiene recorridos, experiencias, contrataciones o evaluaciones.
 * @security Resuelve la identidad mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_eliminar_ruta_fija(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Que sea fija se comprueba en la misma sentencia que borra.
    DELETE FROM ruta_turistica r
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_nombre
      AND EXISTS (SELECT 1 FROM ruta_fija f
                  WHERE f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                    AND f.nombre_ruta = r.nombre_ruta);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'La ruta % no se elimina porque tiene %: se conserva su historial.',
        p_nombre, fn_historial_ruta(v_clave)
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- ------------------------------------------
-- HU-03: rutas con al menos un hito de la categoría y origen en el municipio o el
-- estado elegido (criterio 2). Por RR-111 el origen está en el municipio de la ruta.
-- Aparecen las fijas y las dinámicas públicas, no las privadas (criterio 3). Sin
-- resultados la lista viene vacía, y la interfaz lo indica (criterio 4).
-- ------------------------------------------------------------
/**
 * @brief Lista las rutas de una categoría en un estado o un municipio.
 * @param[in] p_denominacion Denominación de la categoría de hito.
 * @param[in] p_estado Estado elegido.
 * @param[in] p_municipio Municipio elegido, o NULL para todo el estado.
 * @return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, tipo_ruta TEXT, duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR, origen VARCHAR, hitos_categoria INTEGER, total_hitos INTEGER, calificacion_promedio NUMERIC, evaluaciones INTEGER, creador TEXT).
 * @note Para V02: el origen es el primer hito de la secuencia; la calificación es el
 *       promedio de las evaluaciones de la ruta, con un decimal, o NULL si no tiene; el
 *       creador es el visitante de una ruta dinámica, o NULL en una fija.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_listar_rutas(p_denominacion VARCHAR, p_estado VARCHAR, p_municipio VARCHAR DEFAULT NULL)
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, tipo_ruta TEXT,
               duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR,
               origen VARCHAR, hitos_categoria INTEGER, total_hitos INTEGER,
               calificacion_promedio NUMERIC, evaluaciones INTEGER, creador TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_visitante_actual();
    -- Cada ruta con todos sus hitos (conforma) y, con LEFT JOIN, la clasificación de cada
    -- hito en la categoría elegida. Al agrupar por ruta: el origen es el hito de menor
    -- orden, count(k.denominacion) cuenta los de la categoría y el HAVING deja solo las
    -- rutas con al menos uno (criterio 2).
    RETURN QUERY
        SELECT r.nombre_estado, r.nombre_municipio, r.nombre_ruta,
               CASE WHEN f.nombre_ruta IS NOT NULL THEN 'fija' ELSE 'dinámica' END,
               r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               (array_agg(c.nombre_hito ORDER BY c.orden))[1],
               count(k.denominacion)::INTEGER, count(*)::INTEGER,
               ev.calificacion_promedio, COALESCE(ev.evaluaciones, 0),
               CASE WHEN v.cedula_pasaporte IS NOT NULL THEN v.nombres || ' ' || v.apellidos END
        FROM ruta_turistica r
        JOIN conforma c ON c.estado_ruta = r.nombre_estado AND c.municipio_ruta = r.nombre_municipio
                       AND c.nombre_ruta = r.nombre_ruta
        LEFT JOIN clasifica k ON k.nombre_estado = c.estado_hito AND k.nombre_municipio = c.municipio_hito
                             AND k.nombre_parroquia = c.parroquia_hito AND k.nombre_hito = c.nombre_hito
                             AND k.denominacion = p_denominacion
        LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                             AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN ruta_dinamica d ON d.nombre_estado = r.nombre_estado AND d.nombre_municipio = r.nombre_municipio
                                 AND d.nombre_ruta = r.nombre_ruta
        LEFT JOIN crea cr ON cr.nombre_estado = r.nombre_estado AND cr.nombre_municipio = r.nombre_municipio
                         AND cr.nombre_ruta = r.nombre_ruta
        LEFT JOIN visitante v ON v.cedula_pasaporte = cr.cedula_pasaporte
        LEFT JOIN v_ruta_evaluacion ev ON ev.nombre_estado = r.nombre_estado
                                      AND ev.nombre_municipio = r.nombre_municipio
                                      AND ev.nombre_ruta = r.nombre_ruta
        WHERE r.nombre_estado = p_estado AND (p_municipio IS NULL OR r.nombre_municipio = p_municipio)
          AND (f.nombre_ruta IS NOT NULL OR d.visibilidad = 'pública')
        GROUP BY r.nombre_estado, r.nombre_municipio, r.nombre_ruta, f.nombre_ruta, r.duracion_estimada,
                 r.mejor_horario_inicio, r.nivel_dificultad, ev.calificacion_promedio, ev.evaluaciones,
                 v.cedula_pasaporte, v.nombres, v.apellidos
        HAVING count(k.denominacion) > 0
        ORDER BY r.nombre_ruta, r.nombre_municipio;
END;
$$;

-- ------------------------------------------
-- HU-03, criterio 1: el visitante elige una categoría y un municipio o un estado. Las
-- consultas del catálogo son del administrador; estas dan al visitante solo los
-- nombres que necesita para filtrar.
-- ------------------------------------------------------------
/**
 * @brief Lista las categorías de hito para filtrar rutas.
 * @return Resultado de tipo TABLE (denominacion VARCHAR).
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_categorias_explorar()
RETURNS TABLE (denominacion VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY SELECT k.denominacion FROM categoria k ORDER BY k.denominacion;
END;
$$;

/**
 * @brief Lista los estados y sus municipios para filtrar rutas.
 * @return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR).
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_territorios_explorar()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY SELECT m.nombre_estado, m.nombre_municipio FROM municipio m
                 ORDER BY m.nombre_estado, m.nombre_municipio;
END;
$$;

-- ------------------------------------------
-- V04: cabecera y secuencia del detalle de ruta. Junta lo que la ficha muestra antes de
-- las pestañas: los datos de la ruta, las categorías de sus hitos, la calificación, los
-- guías adscritos de la ruta fija (HU-28, criterio 4) y los pasos con su distancia desde
-- el paso anterior (la misma de HU-04, criterio 4). Usa la regla única de visibilidad:
-- una ruta ajena responde como una ruta que no existe (sección 8 del spec).
-- ------------------------------------------------------------
/**
 * @brief Devuelve la cabecera y la secuencia de una ruta para el detalle de V04.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_ruta Nombre de la ruta.
 * @return Resultado de tipo TABLE (tipo_ruta TEXT, duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR, categorias VARCHAR[], calificacion_promedio NUMERIC, evaluaciones INTEGER, guias VARCHAR[], pasos JSONB).
 * @throws P0002: la ruta no existe o el visitante no la puede consultar.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_detalle_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (tipo_ruta TEXT, duracion_estimada INTEGER, mejor_horario_inicio TIME,
               nivel_dificultad VARCHAR, categorias VARCHAR[], calificacion_promedio NUMERIC,
               evaluaciones INTEGER, guias VARCHAR[], pasos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor y que pueda consultar la ruta.
    v_visitante := fn_visitante_actual();
    PERFORM fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    RETURN QUERY
        SELECT CASE WHEN f.nombre_ruta IS NOT NULL THEN 'fija' ELSE 'dinámica' END,
               r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               COALESCE(k.categorias, '{}'), ev.calificacion_promedio, COALESCE(ev.evaluaciones, 0),
               COALESCE(g.rtn_guias, '{}'), COALESCE(x.pasos, '[]'::jsonb)
        FROM ruta_turistica r
        LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                             AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_categorias k ON k.estado_ruta = r.nombre_estado AND k.municipio_ruta = r.nombre_municipio
                                     AND k.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_evaluacion ev ON ev.nombre_estado = r.nombre_estado
                                      AND ev.nombre_municipio = r.nombre_municipio
                                      AND ev.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_guias g ON g.nombre_estado = r.nombre_estado AND g.nombre_municipio = r.nombre_municipio
                                AND g.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_pasos x ON x.estado_ruta = r.nombre_estado AND x.municipio_ruta = r.nombre_municipio
                                AND x.nombre_ruta = r.nombre_ruta
        WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_ruta;
END;
$$;

-- ------------------------------------------
-- HU-25.1: hitos en orden, transporte y visibilidad (criterios 1 y 3); duración,
-- horario y dificultad pueden quedar en blanco (criterio 5). La ruta queda a nombre
-- del visitante de la sesión (RR-22, RR-36). Solo lleva hitos (criterio 1).
-- ------------------------------------------------------------
/**
 * @brief Registra una ruta dinámica del visitante de la sesión.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_nombre Nombre de la ruta.
 * @param[in] p_visibilidad privada o pública.
 * @param[in] p_preferencia Preferencia de transporte.
 * @param[in] p_duracion Duración estimada, o NULL.
 * @param[in] p_horario Mejor horario de inicio, o NULL.
 * @param[in] p_dificultad Nivel de dificultad, o NULL.
 * @param[in] p_hitos Arreglo JSON de hitos en orden de visita.
 * @throws 23505: ya existe una ruta con ese nombre en el municipio.
 * @throws 23514: incumple RR-34, RR-106, RR-109 o RR-111.
 * @throws 22023: un elemento no es un hito.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 * @transaction Participa en la transacción del invocador.
 * @rr RR-22, RR-34, RR-36, RR-106, RR-109, RR-111
 */
CREATE PROCEDURE sp_registrar_ruta_dinamica(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR, p_visibilidad VARCHAR, p_preferencia VARCHAR,
    p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR, p_hitos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    CALL sp_guardar_ruta_turistica(NULL, NULL, NULL, p_estado, p_municipio, p_nombre,
                                   p_duracion, p_horario, p_dificultad);
    INSERT INTO ruta_dinamica (nombre_estado, nombre_municipio, nombre_ruta, visibilidad, preferencia_transporte)
    VALUES (p_estado, p_municipio, p_nombre, p_visibilidad, p_preferencia);
    INSERT INTO crea (nombre_estado, nombre_municipio, nombre_ruta, cedula_pasaporte)
    VALUES (p_estado, p_municipio, p_nombre, v_visitante);
    CALL sp_guardar_secuencia_ruta(p_estado, p_municipio, p_nombre, p_hitos, false);
END;
$$;

-- ------------------------------------------
-- HU-25.2, criterio 1: solo las rutas del visitante de la sesión, privadas y públicas.
-- ------------------------------------------------------------
/**
 * @brief Lista las rutas dinámicas del visitante de la sesión.
 * @return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, visibilidad VARCHAR, preferencia_transporte VARCHAR, duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos INTEGER, recorridos INTEGER).
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_consultar_mis_rutas()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, visibilidad VARCHAR,
               preferencia_transporte VARCHAR, duracion_estimada INTEGER, mejor_horario_inicio TIME,
               nivel_dificultad VARCHAR, hitos INTEGER, recorridos INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    RETURN QUERY
        SELECT r.nombre_estado, r.nombre_municipio, r.nombre_ruta, d.visibilidad, d.preferencia_transporte,
               r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               -- V07: los recorridos registrados sobre la ruta impiden eliminarla (HU-25.4).
               COALESCE(h.hitos, 0), COALESCE(s.recorridos, 0)
        FROM crea cr
        JOIN ruta_dinamica d ON d.nombre_estado = cr.nombre_estado AND d.nombre_municipio = cr.nombre_municipio
                            AND d.nombre_ruta = cr.nombre_ruta
        JOIN ruta_turistica r ON r.nombre_estado = cr.nombre_estado AND r.nombre_municipio = cr.nombre_municipio
                             AND r.nombre_ruta = cr.nombre_ruta
        LEFT JOIN v_ruta_conteo_hitos h ON h.estado_ruta = r.nombre_estado AND h.municipio_ruta = r.nombre_municipio
                                       AND h.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_conteo_recorridos s ON s.nombre_estado = r.nombre_estado
                                            AND s.nombre_municipio = r.nombre_municipio
                                            AND s.nombre_ruta = r.nombre_ruta
        WHERE cr.cedula_pasaporte = v_visitante
        ORDER BY r.nombre_ruta, r.nombre_municipio;
END;
$$;

-- ------------------------------------------
-- V07 (HU-25.1, criterio 1): los hitos registrados que el visitante puede poner en la
-- secuencia de su ruta dinámica.
-- ------------------------------------------------------------
/**
 * @brief Lista los hitos disponibles para la secuencia de una ruta dinámica.
 * @return Resultado de tipo TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR, nombre_hito VARCHAR).
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_hitos_ruta_dinamica()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR, nombre_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_visitante_actual();
    RETURN QUERY
        SELECT h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito
        FROM hito h
        ORDER BY 1, 2, 4, 3;
END;
$$;

-- ------------------------------------------
-- HU-25.2, criterio 2: hitos, orden y preferencia de transporte de una ruta propia.
-- La ruta de otro visitante responde igual que una que no existe (sección 8).
-- ------------------------------------------------------------
/**
 * @brief Muestra una ruta dinámica del visitante de la sesión.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_nombre Nombre de la ruta.
 * @return Resultado de tipo TABLE (visibilidad VARCHAR, preferencia_transporte VARCHAR, duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos JSONB).
 * @throws P0002: el visitante no tiene esa ruta.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_consultar_mi_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
RETURNS TABLE (visibilidad VARCHAR, preferencia_transporte VARCHAR, duracion_estimada INTEGER,
               mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    RETURN QUERY
        SELECT d.visibilidad, d.preferencia_transporte, r.duracion_estimada, r.mejor_horario_inicio,
               r.nivel_dificultad, fn_secuencia_ruta(r.nombre_estado, r.nombre_municipio, r.nombre_ruta)
        FROM crea cr
        JOIN ruta_dinamica d ON d.nombre_estado = cr.nombre_estado AND d.nombre_municipio = cr.nombre_municipio
                            AND d.nombre_ruta = cr.nombre_ruta
        JOIN ruta_turistica r ON r.nombre_estado = cr.nombre_estado AND r.nombre_municipio = cr.nombre_municipio
                             AND r.nombre_ruta = cr.nombre_ruta
        WHERE cr.nombre_estado = p_estado AND cr.nombre_municipio = p_municipio AND cr.nombre_ruta = p_nombre
          AND cr.cedula_pasaporte = v_visitante;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes una ruta llamada % en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- ------------------------------------------
-- HU-25.3: solo su creador la modifica (criterio 1): la fila de crea del visitante de
-- la sesión se bloquea antes de cambiar nada (contrato de seguridad, sección 4).
-- Hitos, orden, transporte y visibilidad (criterios 2 y 3); RR-34 sigue exigiéndose
-- (criterio 4) y el nombre de otra ruta se rechaza (criterio 5). p_hitos en NULL
-- conserva la secuencia.
-- ------------------------------------------------------------
/**
 * @brief Modifica una ruta dinámica del visitante de la sesión.
 * @param[in] p_estado Estado actual de la ruta.
 * @param[in] p_municipio Municipio actual de la ruta.
 * @param[in] p_nombre Nombre actual de la ruta.
 * @param[in] p_nuevo_estado Estado nuevo.
 * @param[in] p_nuevo_municipio Municipio nuevo.
 * @param[in] p_nuevo_nombre Nombre nuevo.
 * @param[in] p_visibilidad privada o pública.
 * @param[in] p_preferencia Preferencia de transporte.
 * @param[in] p_duracion Duración estimada, o NULL.
 * @param[in] p_horario Mejor horario de inicio, o NULL.
 * @param[in] p_dificultad Nivel de dificultad, o NULL.
 * @param[in] p_hitos Hitos nuevos en orden, o NULL para conservarlos.
 * @throws P0002: el visitante no tiene esa ruta.
 * @throws 23505: ya existe otra ruta con el nombre nuevo.
 * @throws 23514: incumple RR-34, RR-106, RR-109 o RR-111.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 * @transaction Participa en la transacción del invocador.
 * @rr RR-34, RR-106, RR-109, RR-111
 */
CREATE PROCEDURE sp_modificar_ruta_dinamica(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_visibilidad VARCHAR, p_preferencia VARCHAR, p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR,
    p_hitos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    PERFORM 1 FROM crea
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_nombre
      AND cedula_pasaporte = v_visitante
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes una ruta llamada % en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    CALL sp_guardar_ruta_turistica(p_estado, p_municipio, p_nombre, p_nuevo_estado, p_nuevo_municipio,
                                   p_nuevo_nombre, p_duracion, p_horario, p_dificultad);
    UPDATE ruta_dinamica
    SET visibilidad = p_visibilidad, preferencia_transporte = p_preferencia
    WHERE nombre_estado = p_nuevo_estado AND nombre_municipio = p_nuevo_municipio AND nombre_ruta = p_nuevo_nombre;
    IF p_hitos IS NOT NULL THEN
        CALL sp_guardar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, p_hitos, false);
    ELSE
        PERFORM fn_verificar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre);
    END IF;
END;
$$;

-- ------------------------------------------
-- HU-25.4: solo su creador la elimina (criterio 1); sin historial se elimina
-- (criterio 2); con recorridos o experiencias, ON DELETE RESTRICT lo impide (criterio 3).
-- ------------------------------------------------------------
/**
 * @brief Elimina una ruta dinámica del visitante de la sesión.
 * @param[in] p_estado Estado de la ruta.
 * @param[in] p_municipio Municipio de la ruta.
 * @param[in] p_nombre Nombre de la ruta.
 * @throws P0002: el visitante no tiene esa ruta.
 * @throws 23001: la ruta tiene recorridos, experiencias o evaluaciones.
 * @security Resuelve la identidad mediante fn_visitante_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_eliminar_ruta_dinamica(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    -- El creador se comprueba en la misma sentencia que borra.
    DELETE FROM ruta_turistica r
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_nombre
      AND EXISTS (SELECT 1 FROM crea cr
                  WHERE cr.nombre_estado = r.nombre_estado AND cr.nombre_municipio = r.nombre_municipio
                    AND cr.nombre_ruta = r.nombre_ruta AND cr.cedula_pasaporte = v_visitante);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes una ruta llamada % en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'La ruta % no se elimina porque tiene %: se conserva su historial.',
        p_nombre, fn_historial_ruta(v_clave)
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- ------------------------------------------
-- Visibilidad de una ruta para quien la consulta o la recorre (HU-25.1, criterio 3, y
-- adscripción del guía en `sirve`).
-- ------------------------------------------------------------
/**
 * @brief Comprueba que quien consulta puede ver la ruta y devuelve su preferencia.
 * @note Regla única de visibilidad para las consultas de HU-04, HU-05, VA-1 y VA-2.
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
CREATE FUNCTION fn_ruta_visible(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR,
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
