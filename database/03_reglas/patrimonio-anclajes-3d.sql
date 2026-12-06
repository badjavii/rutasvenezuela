-- ============================================================
/**
 * @file database/03_reglas/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de patrimonio anclajes 3d.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

-- ==========================================
-- 03_reglas/patrimonio-anclajes-3d.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/patrimonio-anclajes-3d/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-15: cada punto proyecta exactamente un recurso (PK de PROYECTA + existencia).
-- ------------------------------------------
-- Rutina: fn_verificar_punto
-- ------------------------------------------------------------
/**
 * @brief Ejecuta verificar punto según el contrato de la capacidad.
 * @param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * @param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * @param[in] p_nombre_parroquia Valor de nombre parroquia utilizado en la operación.
 * @param[in] p_nombre_hito Valor de nombre hito utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_altitud_respecto_suelo Valor de altitud respecto suelo utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-15
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION fn_verificar_punto(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud_respecto_suelo NUMERIC)
RETURNS void LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM punto_geoespacial WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia AND nombre_hito = p_nombre_hito AND latitud = p_latitud AND longitud = p_longitud AND altitud_respecto_suelo = p_altitud_respecto_suelo FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    IF NOT EXISTS (SELECT 1 FROM proyecta WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia AND nombre_hito = p_nombre_hito AND latitud = p_latitud AND longitud = p_longitud AND altitud_respecto_suelo = p_altitud_respecto_suelo) THEN
        RAISE EXCEPTION 'RR-15: el punto debe proyectar un recurso' USING ERRCODE = 'check_violation';
    END IF;

END;
$$;

-- ------------------------------------------
-- Rutina: tf_punto_relaciones
-- ------------------------------------------------------------
/**
 * @brief Ejecuta punto relaciones según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_punto_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_punto(OLD.nombre_estado, OLD.nombre_municipio, OLD.nombre_parroquia, OLD.nombre_hito, OLD.latitud, OLD.longitud, OLD.altitud_respecto_suelo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_punto(NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito, NEW.latitud, NEW.longitud, NEW.altitud_respecto_suelo);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_punto_geoespacial_punto
CREATE CONSTRAINT TRIGGER tg_punto_geoespacial_punto
    AFTER INSERT OR UPDATE OR DELETE ON punto_geoespacial
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_punto_relaciones();

-- ------------------------------------------
-- Trigger: tg_proyecta_punto
CREATE CONSTRAINT TRIGGER tg_proyecta_punto
    AFTER INSERT OR UPDATE OR DELETE ON proyecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_punto_relaciones();

-- ==========================================
-- HU-13/14: anclajes y recursos 3D administrativos
-- ==========================================
-- El identificador del recurso se recibe explícitamente según HU-14;
-- las FK preservan el uso de recursos compartidos y propagan su cambio.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta registrar recurso 3d según el contrato de la capacidad.
 * @param[in] p_id Valor de id utilizado en la operación.
 * @param[in] p_formato Valor de formato utilizado en la operación.
 * @param[in] p_version Valor de version utilizado en la operación.
 * @param[in] p_tamano Valor de tamano utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @param[in] p_descripcion Valor de descripcion utilizado en la operación.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_recurso_3d(p_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Registrar datos o asociaciones en recurso_3d.
    INSERT INTO recurso_3d VALUES (p_id,p_formato,p_version,p_tamano,p_ruta,p_descripcion);
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta consultar recursos 3d según el contrato de la capacidad.
 * @return Resultado de tipo SETOF recurso_3d.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_recursos_3d() RETURNS SETOF recurso_3d
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT r.* FROM recurso_3d r ORDER BY r.id_recurso;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta consultar usos recurso 3d según el contrato de la capacidad.
 * @param[in] p_id Valor de id utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_usos_recurso_3d(p_id INTEGER) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_usos JSONB;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    SELECT coalesce(jsonb_agg(to_jsonb(p) ORDER BY p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
    INTO v_usos
    FROM proyecta p WHERE p.id_recurso=p_id;
    RETURN v_usos;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta modificar recurso 3d según el contrato de la capacidad.
 * @param[in] p_id Valor de id utilizado en la operación.
 * @param[in] p_nuevo_id Valor de nuevo id utilizado en la operación.
 * @param[in] p_formato Valor de formato utilizado en la operación.
 * @param[in] p_version Valor de version utilizado en la operación.
 * @param[in] p_tamano Valor de tamano utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @param[in] p_descripcion Valor de descripcion utilizado en la operación.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_recurso_3d(p_id INTEGER,p_nuevo_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Actualizar recurso_3d dentro de la transacción.
    UPDATE recurso_3d SET id_recurso=p_nuevo_id,formato=p_formato,version=p_version,tamano_mb=p_tamano,
        ruta_almacenamiento=p_ruta,descripcion=p_descripcion WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta eliminar recurso 3d según el contrato de la capacidad.
 * @param[in] p_id Valor de id utilizado en la operación.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_eliminar_recurso_3d(p_id INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de recurso_3d las asociaciones o registros indicados.
    DELETE FROM recurso_3d WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- ------------------------------------------
-- Auxiliar: asociar el recurso y enlaces al punto ya insertado.
-- Altitud relativa al suelo se conserva independiente de la elevación.
-- ------------------------------------------------------------
/**
 * @brief Asocia el recurso y los hipervínculos al punto geoespacial.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_altitud Valor de altitud utilizado en la operación.
 * @param[in] p_recurso Valor de recurso utilizado en la operación.
 * @param[in] p_enlaces Hipervínculos del anclaje.
 * @return Sin valor de retorno.
 * @transaction Participa en la transacción del invocador.
 */
CREATE FUNCTION fn_asociar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC, p_recurso INTEGER,p_enlaces TEXT[]) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Registrar datos o asociaciones en proyecta.
    INSERT INTO proyecta VALUES (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud,p_recurso)
        ON CONFLICT (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) DO UPDATE SET id_recurso=EXCLUDED.id_recurso;
    -- Retirar de punto_hipervinculo las asociaciones o registros indicados.
    DELETE FROM punto_hipervinculo WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    -- Registrar datos o asociaciones en punto_hipervinculo.
    INSERT INTO punto_hipervinculo
        SELECT p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud, e FROM unnest(p_enlaces) AS enlaces(e);
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_punto(p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- HU-13.1: los parámetros se reciben como objeto con nombres del modelo.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta registrar anclaje según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_parametros Parámetros del punto geoespacial.
 * @param[in] p_recurso Valor de recurso utilizado en la operación.
 * @param[in] p_enlaces Hipervínculos del anclaje.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    -- Registrar datos o asociaciones en punto_geoespacial.
    INSERT INTO punto_geoespacial VALUES (p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,
        v_punto.azimut,v_punto.inclinacion,v_punto.rotacion,v_punto.radio_activacion,v_punto.escala_visualizacion);
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

-- HU-13.2: parámetros, recurso e hipervínculos.
-- ------------------------------------------------------------
-- Los hipervínculos de cada punto geoespacial, para unirlos con LEFT JOIN en vez de una
-- subconsulta en el SELECT. Sin GRANT: solo la leen las funciones SECURITY DEFINER.
CREATE VIEW v_punto_hipervinculos AS
SELECT h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.latitud, h.longitud,
       h.altitud_respecto_suelo, jsonb_agg(h.hipervinculo ORDER BY h.hipervinculo) AS hipervinculos
FROM punto_hipervinculo h
GROUP BY h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.latitud, h.longitud,
         h.altitud_respecto_suelo;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta consultar anclajes según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_anclajes(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_anclajes JSONB;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    SELECT coalesce(jsonb_agg(to_jsonb(p) || jsonb_build_object('id_recurso',r.id_recurso,'recurso',to_jsonb(r),
        'hipervinculos',coalesce(hv.hipervinculos,'[]'::jsonb))
        ORDER BY p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
    INTO v_anclajes
    FROM punto_geoespacial p JOIN proyecta a USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    JOIN recurso_3d r USING (id_recurso)
    LEFT JOIN v_punto_hipervinculos hv
           ON (hv.nombre_estado,hv.nombre_municipio,hv.nombre_parroquia,hv.nombre_hito,hv.latitud,hv.longitud,hv.altitud_respecto_suelo)
            = (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)
    WHERE (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    RETURN v_anclajes;
END;
$$;

-- HU-13.3: cambio de clave natural y parámetros, sin cambiar el hito.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta modificar anclaje según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_altitud Valor de altitud utilizado en la operación.
 * @param[in] p_parametros Parámetros del punto geoespacial.
 * @param[in] p_recurso Valor de recurso utilizado en la operación.
 * @param[in] p_enlaces Hipervínculos del anclaje.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    -- Actualizar punto_geoespacial dentro de la transacción.
    UPDATE punto_geoespacial SET latitud=v_punto.latitud,longitud=v_punto.longitud,
        altitud_respecto_suelo=v_punto.altitud_respecto_suelo,azimut=v_punto.azimut,inclinacion=v_punto.inclinacion,
        rotacion=v_punto.rotacion,radio_activacion=v_punto.radio_activacion,escala_visualizacion=v_punto.escala_visualizacion
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

-- HU-13.4: eliminar vínculo PROYECTA y punto. Los hipervínculos se
-- eliminan en cascada y el recurso conserva su existencia independiente.
-- ------------------------------------------------------------
/**
 * @brief Elimina el punto y sus asociaciones, conservando el recurso reutilizable.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_altitud Valor de altitud utilizado en la operación.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_eliminar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    -- Retirar de proyecta las asociaciones o registros indicados.
    DELETE FROM proyecta WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    -- Retirar de punto_geoespacial las asociaciones o registros indicados.
    DELETE FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- ============================================================
-- HU-02: recursos 3D cercanos
-- ============================================================

/**
 * @brief Calcula la distancia horizontal de círculo máximo entre dos coordenadas.
 * @param[in] p_latitud_origen Latitud del visitante en grados.
 * @param[in] p_longitud_origen Longitud del visitante en grados.
 * @param[in] p_latitud_destino Latitud del anclaje en grados.
 * @param[in] p_longitud_destino Longitud del anclaje en grados.
 * @return Distancia en metros, utilizando un radio terrestre medio de 6371000 m.
 * @pre Coordenadas geográficas válidas y finitas.
 * @note Haversine; el acotamiento evita errores numéricos en puntos antipodales.
 * @hu HU-02
 */
CREATE FUNCTION fn_distancia_horizontal_m(
    p_latitud_origen NUMERIC, p_longitud_origen NUMERIC,
    p_latitud_destino NUMERIC, p_longitud_destino NUMERIC
) RETURNS DOUBLE PRECISION
LANGUAGE plpgsql IMMUTABLE STRICT SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_latitud_origen DOUBLE PRECISION := radians(p_latitud_origen::double precision);
    v_latitud_destino DOUBLE PRECISION := radians(p_latitud_destino::double precision);
    v_delta_latitud DOUBLE PRECISION := v_latitud_destino - v_latitud_origen;
    v_delta_longitud DOUBLE PRECISION := radians((p_longitud_destino - p_longitud_origen)::double precision);
    v_haversine DOUBLE PRECISION;
BEGIN
    -- Calcular la separación angular sobre una esfera.
    v_haversine := power(sin(v_delta_latitud / 2), 2)
        + cos(v_latitud_origen) * cos(v_latitud_destino) * power(sin(v_delta_longitud / 2), 2);

    -- Convertir a metros sin perder estabilidad por redondeo.
    RETURN 2 * 6371000 * asin(sqrt(greatest(0::double precision, least(1::double precision, v_haversine))));
END;
$$;

/**
 * @brief Recupera anclajes dentro de su propio radio de activación.
 * @param[in] p_latitud Latitud de origen en grados.
 * @param[in] p_longitud Longitud de origen en grados.
 * @param[in] p_elevacion Elevación absoluta del origen, en metros.
 * @return Colección JSONB ordenada por distancia, con punto, recurso y enlaces.
 * @throws 22023 si la posición es nula, no finita o fuera de rango.
 * @throws 42501 si la cuenta no corresponde a un visitante.
 * @security Solo rol_visitante; fn_visitante_actual valida identidad real.
 * @note Referencia vertical pendiente: no se resta elevación absoluta de altitud
 * relativa al suelo. El radio se interpreta provisionalmente en el plano horizontal.
 * @hu HU-02
 * @rr RR-3, RR-15, RR-78, RR-80, RR-81
 */
CREATE FUNCTION fn_recursos_3d_cercanos(
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cercanos JSONB;
BEGIN
    -- Verificar la identidad transaccional antes de consultar el catálogo.
    PERFORM fn_visitante_actual();

    -- Validar las coordenadas; NUMERIC admite NaN e infinitos.
    IF p_latitud IS NULL OR p_longitud IS NULL OR p_elevacion IS NULL
        OR p_latitud NOT BETWEEN -90 AND 90
        OR p_longitud NOT BETWEEN -180 AND 180
        OR p_elevacion::text IN ('NaN','Infinity','-Infinity') THEN
        RAISE EXCEPTION 'Posición de origen inválida' USING ERRCODE = '22023';
    END IF;

    -- Calcular la distancia al punto, no a la ubicación del hito.
    -- Evaluar cada radio individual antes de reunir sus recursos e hipervínculos.
    SELECT coalesce(jsonb_agg(
        to_jsonb(p) || jsonb_build_object(
            'distancia_m', fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud),
            'recurso', to_jsonb(r),
            'hipervinculos', coalesce(hv.hipervinculos,'[]'::jsonb)
        ) ORDER BY fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud),
            p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,
            p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo
    ),'[]'::jsonb)
    INTO v_cercanos
    FROM punto_geoespacial p
    JOIN proyecta a USING (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,
        latitud,longitud,altitud_respecto_suelo)
    JOIN recurso_3d r USING (id_recurso)
    LEFT JOIN v_punto_hipervinculos hv
           ON (hv.nombre_estado,hv.nombre_municipio,hv.nombre_parroquia,hv.nombre_hito,hv.latitud,hv.longitud,hv.altitud_respecto_suelo)
            = (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)
    WHERE fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud) <= p.radio_activacion::double precision;
    RETURN v_cercanos;
END;
$$;
