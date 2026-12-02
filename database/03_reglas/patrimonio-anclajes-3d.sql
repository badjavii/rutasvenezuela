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

