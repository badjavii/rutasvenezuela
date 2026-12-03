-- ==========================================
-- 03_reglas/instituciones-entes.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/instituciones-entes/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-16, RR-17, RR-82: verificar el ente y sus asociaciones al confirmar.
-- ------------------------------------------
-- Rutina: fn_verificar_ente
CREATE FUNCTION fn_verificar_ente(p_rif VARCHAR) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_nivel VARCHAR(30);
    v_municipios INTEGER;
    v_estados INTEGER;
BEGIN
    SELECT nivel_territorial INTO v_nivel FROM ente_publico WHERE rif_institucional = p_rif FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    SELECT count(*), count(DISTINCT nombre_estado) INTO v_municipios, v_estados
        FROM competencia WHERE rif_institucional = p_rif;
    IF v_municipios = 0 THEN
        RAISE EXCEPTION 'RR-16: el ente requiere competencia sobre algún municipio' USING ERRCODE = 'check_violation';
    END IF;

    IF (v_nivel = 'municipal' AND v_municipios <> 1) OR (v_nivel = 'estadal' AND v_estados <> 1) THEN
        RAISE EXCEPTION 'RR-82: la competencia no corresponde al nivel territorial' USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM cuenta_ente_publico WHERE rif_institucional = p_rif) THEN
        RAISE EXCEPTION 'RR-17: el ente requiere una cuenta' USING ERRCODE = 'check_violation';
    END IF;

END;
$$;

-- ------------------------------------------
-- Rutina: tf_ente_relaciones
CREATE FUNCTION tf_ente_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM fn_verificar_ente(OLD.rif_institucional);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM fn_verificar_ente(NEW.rif_institucional);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_ente_publico_ente
CREATE CONSTRAINT TRIGGER tg_ente_publico_ente
    AFTER INSERT OR UPDATE OR DELETE ON ente_publico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- ------------------------------------------
-- Trigger: tg_competencia_ente
CREATE CONSTRAINT TRIGGER tg_competencia_ente
    AFTER INSERT OR UPDATE OR DELETE ON competencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- ------------------------------------------
-- Trigger: tg_cuenta_ente_publico_ente
CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_ente
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

