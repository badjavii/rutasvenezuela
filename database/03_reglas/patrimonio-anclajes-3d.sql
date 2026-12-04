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
CREATE FUNCTION tf_punto_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM fn_verificar_punto(OLD.nombre_estado, OLD.nombre_municipio, OLD.nombre_parroquia, OLD.nombre_hito, OLD.latitud, OLD.longitud, OLD.altitud_respecto_suelo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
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
CREATE PROCEDURE sp_registrar_recurso_3d(p_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO recurso_3d VALUES (p_id,p_formato,p_version,p_tamano,p_ruta,p_descripcion);
END;
$$;

CREATE FUNCTION fn_consultar_recursos_3d() RETURNS SETOF recurso_3d
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT r.* FROM recurso_3d r ORDER BY r.id_recurso;
END;
$$;

CREATE FUNCTION fn_consultar_usos_recurso_3d(p_id INTEGER) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN (SELECT coalesce(jsonb_agg(to_jsonb(p) ORDER BY p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
        FROM proyecta p WHERE p.id_recurso=p_id);
END;
$$;

CREATE PROCEDURE sp_modificar_recurso_3d(p_id INTEGER,p_nuevo_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE recurso_3d SET id_recurso=p_nuevo_id,formato=p_formato,version=p_version,tamano_mb=p_tamano,
        ruta_almacenamiento=p_ruta,descripcion=p_descripcion WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

CREATE PROCEDURE sp_eliminar_recurso_3d(p_id INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM recurso_3d WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- ------------------------------------------
-- Auxiliar: asociar el recurso y enlaces al punto ya insertado.
-- Altitud relativa al suelo se conserva independiente de la elevación.
CREATE FUNCTION fn_asociar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC, p_recurso INTEGER,p_enlaces TEXT[]) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    INSERT INTO proyecta VALUES (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud,p_recurso)
        ON CONFLICT (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) DO UPDATE SET id_recurso=EXCLUDED.id_recurso;
    DELETE FROM punto_hipervinculo WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    INSERT INTO punto_hipervinculo
        SELECT p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud, e FROM unnest(p_enlaces) AS enlaces(e);
    PERFORM fn_verificar_punto(p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- HU-13.1: los parámetros se reciben como objeto con nombres del modelo.
CREATE PROCEDURE sp_registrar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    INSERT INTO punto_geoespacial VALUES (p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,
        v_punto.azimut,v_punto.inclinacion,v_punto.rotacion,v_punto.radio_activacion,v_punto.escala_visualizacion);
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

-- HU-13.2: parámetros, recurso e hipervínculos.
CREATE FUNCTION fn_consultar_anclajes(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN (SELECT coalesce(jsonb_agg(to_jsonb(p) || jsonb_build_object('id_recurso',r.id_recurso,'recurso',to_jsonb(r),
        'hipervinculos',(SELECT coalesce(jsonb_agg(h.hipervinculo ORDER BY h.hipervinculo),'[]'::jsonb)
            FROM punto_hipervinculo h WHERE (h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito,h.latitud,h.longitud,h.altitud_respecto_suelo)
                =(p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)))
        ORDER BY p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
        FROM punto_geoespacial p JOIN proyecta a USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
        JOIN recurso_3d r USING (id_recurso)
        WHERE (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito));
END;
$$;

-- HU-13.3: cambio de clave natural y parámetros, sin cambiar el hito.
CREATE PROCEDURE sp_modificar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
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
CREATE PROCEDURE sp_eliminar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    DELETE FROM proyecta WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    DELETE FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;
