-- 03_reglas/actores-identidades.sql · Responsable: Valeria Loreto
-- Spec: specs/actors-commerce/actores-identidades/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-61: una cuenta corresponde exactamente a un actor.
-- Bloquear el padre antes de contar las asociaciones serializa comprobaciones
-- concurrentes bajo READ COMMITTED. La sexta relación se integrará con comercios.
CREATE FUNCTION fn_verificar_cuenta_actor(p_cuenta INTEGER) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_total INTEGER;
    v_comercio INTEGER := 0;
BEGIN
    PERFORM 1 FROM cuenta WHERE id_cuenta = p_cuenta FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    SELECT (SELECT count(*) FROM cuenta_visitante WHERE id_cuenta=p_cuenta)
         + (SELECT count(*) FROM cuenta_funcionario WHERE id_cuenta=p_cuenta)
         + (SELECT count(*) FROM cuenta_administrador WHERE id_cuenta=p_cuenta)
         + (SELECT count(*) FROM cuenta_guia WHERE id_cuenta=p_cuenta)
         + (SELECT count(*) FROM cuenta_ente_publico WHERE id_cuenta=p_cuenta)
        INTO v_total;
    IF to_regclass('rutasvzla.cuenta_comercio') IS NOT NULL THEN
        EXECUTE 'SELECT count(*) FROM rutasvzla.cuenta_comercio WHERE id_cuenta=$1' INTO v_comercio USING p_cuenta;
    END IF;
    IF v_total + v_comercio <> 1 THEN
        RAISE EXCEPTION 'RR-61: una cuenta debe corresponder a exactamente un actor' USING ERRCODE='check_violation';
    END IF;
END $$;

CREATE FUNCTION tf_cuenta_actor() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN
        PERFORM fn_verificar_cuenta_actor(OLD.id_cuenta);
    END IF;
    IF TG_OP IN ('INSERT','UPDATE') THEN
        PERFORM fn_verificar_cuenta_actor(NEW.id_cuenta);
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER tg_cuenta_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_guia_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_comercio_actor_unico
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_comercio
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- La FK de cuenta_guia ya fue integrada en el PR #27 (sin pendiente).


-- RR-62
CREATE FUNCTION fn_verificar_visitante_identidad(p_id VARCHAR) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM visitante WHERE cedula_pasaporte=p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    IF NOT EXISTS (SELECT 1 FROM cuenta_visitante WHERE cedula_pasaporte=p_id) THEN
        RAISE EXCEPTION 'RR-62: visitante requiere una cuenta' USING ERRCODE='check_violation';
    END IF;
END $$;

CREATE FUNCTION tf_visitante_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN
        PERFORM fn_verificar_visitante_identidad(OLD.cedula_pasaporte);
    END IF;
    IF TG_OP IN ('INSERT','UPDATE') THEN
        PERFORM fn_verificar_visitante_identidad(NEW.cedula_pasaporte);
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER tg_visitante_identidad
    AFTER INSERT OR UPDATE OR DELETE ON visitante
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_identidad
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();


-- RR-64, RR-68
CREATE FUNCTION fn_verificar_funcionario_identidad(p_id VARCHAR) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM funcionario WHERE cedula_funcionario=p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    IF NOT EXISTS (SELECT 1 FROM cuenta_funcionario WHERE cedula_funcionario=p_id) THEN
        RAISE EXCEPTION 'RR-64: funcionario requiere una cuenta' USING ERRCODE='check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pertenece_a WHERE cedula_funcionario=p_id) THEN
        RAISE EXCEPTION 'RR-68: funcionario requiere un ente' USING ERRCODE='check_violation';
    END IF;
END $$;

CREATE FUNCTION tf_funcionario_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN
        PERFORM fn_verificar_funcionario_identidad(OLD.cedula_funcionario);
    END IF;
    IF TG_OP IN ('INSERT','UPDATE') THEN
        PERFORM fn_verificar_funcionario_identidad(NEW.cedula_funcionario);
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER tg_funcionario_identidad
    AFTER INSERT OR UPDATE OR DELETE ON funcionario
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_identidad
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

CREATE CONSTRAINT TRIGGER tg_pertenece_a_identidad
    AFTER INSERT OR UPDATE OR DELETE ON pertenece_a
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();


-- RR-65
CREATE FUNCTION fn_verificar_administrador_identidad(p_id VARCHAR) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM administrador WHERE cedula_admin=p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    IF NOT EXISTS (SELECT 1 FROM cuenta_administrador WHERE cedula_admin=p_id) THEN
        RAISE EXCEPTION 'RR-65: administrador requiere una cuenta' USING ERRCODE='check_violation';
    END IF;
END $$;

CREATE FUNCTION tf_administrador_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN
        PERFORM fn_verificar_administrador_identidad(OLD.cedula_admin);
    END IF;
    IF TG_OP IN ('INSERT','UPDATE') THEN
        PERFORM fn_verificar_administrador_identidad(NEW.cedula_admin);
    END IF;
    RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER tg_administrador_identidad
    AFTER INSERT OR UPDATE OR DELETE ON administrador
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_identidad
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

