-- Identidades de actores · Valeria Loreto · issue #34
SET search_path = rutasvzla, pg_temp;

-- RR-61. Serializar sobre la cuenta antes de contar los seis vínculos al cierre.
CREATE FUNCTION fn_verificar_cuenta_actor(p_id integer) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    total integer;
BEGIN
    PERFORM 1 FROM cuenta WHERE id_cuenta = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    SELECT count(*) INTO total FROM (
        SELECT id_cuenta FROM cuenta_visitante WHERE id_cuenta = p_id
        UNION ALL
        SELECT id_cuenta FROM cuenta_guia WHERE id_cuenta = p_id
        UNION ALL
        SELECT id_cuenta FROM cuenta_comercio WHERE id_cuenta = p_id
        UNION ALL
        SELECT id_cuenta FROM cuenta_ente_publico WHERE id_cuenta = p_id
        UNION ALL
        SELECT id_cuenta FROM cuenta_funcionario WHERE id_cuenta = p_id
        UNION ALL
        SELECT id_cuenta FROM cuenta_administrador WHERE id_cuenta = p_id
    ) AS actores;
    IF total <> 1 THEN
        RAISE EXCEPTION 'RR-61: cada cuenta requiere exactamente un actor' USING ERRCODE = '23514';
    END IF;
END;
$$;

CREATE FUNCTION tf_cuenta_actor() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM fn_verificar_cuenta_actor(OLD.id_cuenta);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.id_cuenta IS DISTINCT FROM OLD.id_cuenta) THEN
        PERFORM fn_verificar_cuenta_actor(NEW.id_cuenta);
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_cuenta_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_guia_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_comercio_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_comercio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- RR-62
CREATE FUNCTION fn_verificar_visitante_identidad(p_id varchar) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM visitante WHERE cedula_pasaporte = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    IF NOT EXISTS (SELECT FROM cuenta_visitante WHERE cedula_pasaporte = p_id) THEN
        RAISE EXCEPTION 'RR-62: falta la cuenta de visitante' USING ERRCODE = '23514';
    END IF;
END;
$$;

CREATE FUNCTION tf_visitante_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM fn_verificar_visitante_identidad(OLD.cedula_pasaporte);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_pasaporte IS DISTINCT FROM OLD.cedula_pasaporte) THEN
        PERFORM fn_verificar_visitante_identidad(NEW.cedula_pasaporte);
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_visitante_visitante_identidad
AFTER INSERT OR UPDATE OR DELETE ON visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_visitante_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

-- RR-64
CREATE FUNCTION fn_verificar_funcionario_identidad(p_id varchar) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM funcionario WHERE cedula_funcionario = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    IF NOT EXISTS (SELECT FROM cuenta_funcionario WHERE cedula_funcionario = p_id) THEN
        RAISE EXCEPTION 'RR-64: falta la cuenta de funcionario' USING ERRCODE = '23514';
    END IF;
    -- RR-68
    IF NOT EXISTS (SELECT FROM pertenece_a WHERE cedula_funcionario = p_id) THEN
        RAISE EXCEPTION 'RR-68: falta el ente del funcionario' USING ERRCODE = '23514';
    END IF;
END;
$$;

CREATE FUNCTION tf_funcionario_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM fn_verificar_funcionario_identidad(OLD.cedula_funcionario);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_funcionario IS DISTINCT FROM OLD.cedula_funcionario) THEN
        PERFORM fn_verificar_funcionario_identidad(NEW.cedula_funcionario);
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_funcionario_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

CREATE CONSTRAINT TRIGGER tg_pertenece_a_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON pertenece_a
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

-- RR-65
CREATE FUNCTION fn_verificar_administrador_identidad(p_id varchar) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM administrador WHERE cedula_admin = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    IF NOT EXISTS (SELECT FROM cuenta_administrador WHERE cedula_admin = p_id) THEN
        RAISE EXCEPTION 'RR-65: falta la cuenta de administrador' USING ERRCODE = '23514';
    END IF;
END;
$$;

CREATE FUNCTION tf_administrador_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM fn_verificar_administrador_identidad(OLD.cedula_admin);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_admin IS DISTINCT FROM OLD.cedula_admin) THEN
        PERFORM fn_verificar_administrador_identidad(NEW.cedula_admin);
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_administrador_administrador_identidad
AFTER INSERT OR UPDATE OR DELETE ON administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_administrador_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

-- Contexto establecido por la aplicación para esta transacción.
CREATE FUNCTION fn_cuenta_actual() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    identidad integer;
BEGIN
    BEGIN
        identidad := NULLIF(current_setting('app.id_cuenta', true), '')::integer;
    EXCEPTION WHEN invalid_text_representation OR numeric_value_out_of_range THEN
        RAISE EXCEPTION 'No hay una sesión válida' USING ERRCODE = '42501';
    END;
    PERFORM 1 FROM cuenta WHERE id_cuenta = identidad FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay una sesión válida' USING ERRCODE = '42501';
    END IF;
    RETURN identidad;
END;
$$;

CREATE FUNCTION fn_administrador_actual() RETURNS varchar
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    identidad integer := fn_cuenta_actual();
    cedula varchar(30);
BEGIN
    SELECT cedula_admin INTO cedula FROM cuenta_administrador
    WHERE id_cuenta = identidad FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no corresponde a un administrador' USING ERRCODE = '42501';
    END IF;
    RETURN cedula;
END;
$$;

CREATE FUNCTION fn_visitante_actual() RETURNS varchar
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    cuenta_activa integer := fn_cuenta_actual();
    identificador varchar(30);
BEGIN
    SELECT cedula_pasaporte INTO identificador FROM cuenta_visitante
    WHERE id_cuenta = cuenta_activa FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no corresponde al actor solicitado' USING ERRCODE = '42501';
    END IF;
    RETURN identificador;
END;
$$;

CREATE FUNCTION fn_comercio_actual() RETURNS varchar
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    cuenta_activa integer := fn_cuenta_actual();
    identificador varchar(30);
BEGIN
    SELECT rif_juridico INTO identificador FROM cuenta_comercio
    WHERE id_cuenta = cuenta_activa FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no corresponde al actor solicitado' USING ERRCODE = '42501';
    END IF;
    RETURN identificador;
END;
$$;

CREATE FUNCTION fn_funcionario_actual() RETURNS varchar
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    cuenta_activa integer := fn_cuenta_actual();
    identificador varchar(30);
BEGIN
    SELECT cedula_funcionario INTO identificador FROM cuenta_funcionario
    WHERE id_cuenta = cuenta_activa FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no corresponde al actor solicitado' USING ERRCODE = '42501';
    END IF;
    RETURN identificador;
END;
$$;

CREATE FUNCTION fn_ente_actual() RETURNS varchar
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    cuenta_activa integer := fn_cuenta_actual();
    identificador varchar(30);
BEGIN
    SELECT rif_institucional INTO identificador FROM cuenta_ente_publico
    WHERE id_cuenta = cuenta_activa FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no corresponde al actor solicitado' USING ERRCODE = '42501';
    END IF;
    RETURN identificador;
END;
$$;

-- La identidad del guía requiere ambos componentes de la clave natural.
CREATE FUNCTION fn_guia_actual() RETURNS TABLE (rtn varchar, codigo_licencia varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    cuenta_activa integer := fn_cuenta_actual();
BEGIN
    RETURN QUERY
        SELECT g.rtn, g.codigo_licencia FROM cuenta_guia AS g
        WHERE g.id_cuenta = cuenta_activa FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no corresponde al actor solicitado' USING ERRCODE = '42501';
    END IF;
END;
$$;
