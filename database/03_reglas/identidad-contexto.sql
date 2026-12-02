-- Contrato transversal de identidad (security.md), sin autenticación ni sesiones.
-- Funciones auxiliares internas. El servidor fija app.id_cuenta en la transacción.
SET search_path TO rutasvzla, public, extensions;

CREATE FUNCTION fn_cuenta_actual() RETURNS INTEGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_contexto TEXT := NULLIF(current_setting('app.id_cuenta', true), '');
    v_id INTEGER;
BEGIN
    IF v_contexto IS NULL OR v_contexto !~ '^[1-9][0-9]{0,9}$' THEN
        RAISE EXCEPTION 'Contexto de identidad inválido' USING ERRCODE='insufficient_privilege';
    END IF;
    BEGIN
        v_id := v_contexto::INTEGER;
    EXCEPTION WHEN numeric_value_out_of_range OR invalid_text_representation THEN
        RAISE EXCEPTION 'Contexto de identidad inválido' USING ERRCODE='insufficient_privilege';
    END;
    PERFORM 1 FROM cuenta WHERE id_cuenta=v_id FOR KEY SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Contexto de identidad inválido' USING ERRCODE='insufficient_privilege';
    END IF;
    RETURN v_id;
END $$;

CREATE FUNCTION fn_administrador_actual() RETURNS VARCHAR
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_id INTEGER := fn_cuenta_actual();
    v_cedula VARCHAR(30);
BEGIN
    SELECT cedula_admin INTO v_cedula FROM cuenta_administrador
        WHERE id_cuenta=v_id FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Identidad no autorizada para esta operación' USING ERRCODE='insufficient_privilege';
    END IF;
    RETURN v_cedula;
END $$;
