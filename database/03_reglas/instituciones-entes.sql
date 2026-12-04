-- ============================================================
/**
 * @file database/03_reglas/instituciones-entes.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de instituciones entes.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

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
-- ------------------------------------------------------------
/**
 * @brief Ejecuta verificar ente según el contrato de la capacidad.
 * @param[in] p_rif Valor de rif utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-16, RR-82, RR-17
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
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
-- ------------------------------------------------------------
/**
 * @brief Ejecuta ente relaciones según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_ente_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_ente(OLD.rif_institucional);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Comprobar la integridad del resultado.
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

-- HU-31: las escrituras se realizan en una transacción, sin otorgar acceso a tablas.
-- Se utiliza JSONB únicamente como formato de entrada de las claves de municipio.
CREATE FUNCTION fn_hash_contrasena_ente(p_contrasena TEXT) RETURNS TEXT
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_contrasena IS NULL OR octet_length(p_contrasena) NOT BETWEEN 1 AND 72 THEN
        RAISE EXCEPTION 'Contraseña inválida para el hash bcrypt' USING ERRCODE='invalid_parameter_value';
    END IF;
    RETURN extensions.crypt(p_contrasena, extensions.gen_salt('bf', 10));
END $$;

CREATE FUNCTION fn_reemplazar_competencias(p_rif VARCHAR,p_municipios JSONB) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_municipios IS NULL OR jsonb_typeof(p_municipios) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Se requiere una lista de municipios' USING ERRCODE='invalid_parameter_value';
    END IF;
    DELETE FROM competencia WHERE rif_institucional=p_rif;
    INSERT INTO competencia(rif_institucional,nombre_estado,nombre_municipio)
        SELECT p_rif,m.nombre_estado,m.nombre_municipio
        FROM jsonb_to_recordset(p_municipios) AS m(nombre_estado TEXT,nombre_municipio TEXT);
END $$;

CREATE PROCEDURE sp_registrar_ente(p_rif VARCHAR,p_denominacion VARCHAR,p_nivel VARCHAR,
    p_enlace VARCHAR,p_decreto VARCHAR,p_contrasena TEXT,p_municipios JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta INTEGER;
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO ente_publico VALUES (p_rif,p_denominacion,p_nivel,p_enlace,p_decreto);
    INSERT INTO cuenta(contrasena) VALUES (fn_hash_contrasena_ente(p_contrasena))
        RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO cuenta_ente_publico VALUES (p_rif,v_cuenta);
    PERFORM fn_reemplazar_competencias(p_rif,p_municipios);
    PERFORM fn_verificar_ente(p_rif);
END $$;

CREATE FUNCTION fn_consultar_entes() RETURNS SETOF ente_publico
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT e.* FROM ente_publico e ORDER BY e.denominacion,e.rif_institucional;
END $$;

CREATE FUNCTION fn_consultar_competencias(p_rif VARCHAR) RETURNS SETOF competencia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT c.* FROM competencia c WHERE c.rif_institucional=p_rif
        ORDER BY c.nombre_estado,c.nombre_municipio;
END $$;

CREATE PROCEDURE sp_modificar_ente(p_rif VARCHAR,p_nuevo_rif VARCHAR,p_denominacion VARCHAR,
    p_nivel VARCHAR,p_enlace VARCHAR,p_decreto VARCHAR,p_contrasena TEXT,p_municipios JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE ente_publico SET rif_institucional=p_nuevo_rif,denominacion=p_denominacion,
        nivel_territorial=p_nivel,funcionario_enlace=p_enlace,decreto_adscripcion=p_decreto
        WHERE rif_institucional=p_rif;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ente inexistente' USING ERRCODE='no_data_found'; END IF;
    IF p_contrasena IS NOT NULL THEN
        UPDATE cuenta SET contrasena=fn_hash_contrasena_ente(p_contrasena)
            WHERE id_cuenta=(SELECT id_cuenta FROM cuenta_ente_publico WHERE rif_institucional=p_nuevo_rif);
    END IF;
    PERFORM fn_reemplazar_competencias(p_nuevo_rif,p_municipios);
    PERFORM fn_verificar_ente(p_nuevo_rif);
END $$;

CREATE PROCEDURE sp_eliminar_ente(p_rif VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta INTEGER;
BEGIN
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM ente_publico WHERE rif_institucional=p_rif FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ente inexistente' USING ERRCODE='no_data_found'; END IF;
    IF EXISTS (SELECT 1 FROM pertenece_a WHERE rif_institucional=p_rif) THEN
        RAISE EXCEPTION 'El ente tiene funcionarios asociados' USING ERRCODE='foreign_key_violation';
    END IF;
    SELECT id_cuenta INTO STRICT v_cuenta FROM cuenta_ente_publico WHERE rif_institucional=p_rif;
    DELETE FROM competencia WHERE rif_institucional=p_rif;
    DELETE FROM cuenta_ente_publico WHERE rif_institucional=p_rif;
    DELETE FROM ente_publico WHERE rif_institucional=p_rif;
    DELETE FROM cuenta WHERE id_cuenta=v_cuenta;
END $$;
