-- ============================================================
/**
 * @file database/03_reglas/instituciones-entes.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de instituciones entes.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 * @spec SDD-TP-03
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
 * @brief Comprueba cuenta y competencia territorial del ente.
 * @spec SDD-TP-03
 * @restriction RR-16, RR-82, RR-17
 * @param p_rif RIF de la entidad (VARCHAR).
 * @return void. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: ente_publico, competencia, cuenta_ente_publico.
 * @note Bloqueos de filas: FOR NO KEY UPDATE. Se conservan según la transacción del llamador.
 * @exception check_violation RR-16: el ente requiere competencia sobre algún municipio;
 * RR-82: la competencia no corresponde al nivel territorial; RR-17: el ente requiere una
 * cuenta.
 *
 * @note Documentación previa conservada:
 * param[in] p_rif Valor de rif utilizado en la operación.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de regla de integridad.
 * rr RR-16, RR-82, RR-17
 * note Bloquea las filas seleccionadas antes de modificar datos.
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
 * @brief Ente relaciones.
 * @spec SDD-TP-03
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_ente. Distingue eventos mediante
 * TG_OP y versiones OLD/NEW.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_verificar_ente
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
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
/**
 * @brief Ejecuta tf_ente_relaciones ante cambios en ente_publico.
 * @spec SDD-TP-03
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_ente_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_ente_publico_ente
    AFTER INSERT OR UPDATE OR DELETE ON ente_publico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- ------------------------------------------
-- Trigger: tg_competencia_ente
/**
 * @brief Ejecuta tf_ente_relaciones ante cambios en competencia.
 * @spec SDD-TP-03
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_ente_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_competencia_ente
    AFTER INSERT OR UPDATE OR DELETE ON competencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- ------------------------------------------
-- Trigger: tg_cuenta_ente_publico_ente
/**
 * @brief Ejecuta tf_ente_relaciones ante cambios en cuenta_ente_publico.
 * @spec SDD-TP-03
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_ente_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_ente
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- HU-31: las escrituras se realizan en una transacción, sin otorgar acceso a tablas.
-- Se utiliza JSONB únicamente como formato de entrada de las claves de municipio.
/**
 * @brief Hash contrasena ente.
 * @spec SDD-TP-03
 * @param p_contrasena Contraseña recibida; no registrar su valor (TEXT).
 * @return TEXT. Resultado según los parámetros de la rutina.
 * @exception invalid_parameter_value Contraseña inválida para el hash bcrypt.
 */
CREATE FUNCTION fn_hash_contrasena_ente(p_contrasena TEXT) RETURNS TEXT
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_contrasena IS NULL OR octet_length(p_contrasena) NOT BETWEEN 1 AND 72 THEN
        RAISE EXCEPTION 'Contraseña inválida para el hash bcrypt' USING ERRCODE='invalid_parameter_value';
    END IF;
    RETURN extensions.crypt(p_contrasena, extensions.gen_salt('bf', 10));
END $$;

/**
 * @brief Reemplazar competencias.
 * @spec SDD-TP-03
 * @param p_rif RIF de la entidad (VARCHAR).
 * @param p_municipios municipios (JSONB).
 * @return VOID. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: competencia, jsonb_to_recordset. Escrituras declaradas:
 * DELETE FROM competencia; INSERT INTO competencia.
 * @exception invalid_parameter_value Se requiere una lista de municipios.
 */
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

/**
 * @brief Registrar ente.
 * @spec SDD-TP-03
 * @param p_rif RIF de la entidad (VARCHAR).
 * @param p_denominacion denominacion (VARCHAR).
 * @param p_nivel nivel (VARCHAR).
 * @param p_enlace enlace (VARCHAR).
 * @param p_decreto decreto (VARCHAR).
 * @param p_contrasena Contraseña recibida; no registrar su valor (TEXT).
 * @param p_municipios municipios (JSONB).
 * @details Escrituras declaradas: INSERT INTO ente_publico; INSERT INTO cuenta; INSERT INTO
 * cuenta_ente_publico. Delega comprobaciones o cálculos en fn_administrador_actual,
 * fn_hash_contrasena_ente, fn_reemplazar_competencias, fn_verificar_ente.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_ente
 * @see fn_reemplazar_competencias
 * @see fn_verificar_ente
 */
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

/**
 * @brief Consultar entes.
 * @spec SDD-TP-03
 * @return SETOF ente_publico. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: ente_publico. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_entes() RETURNS SETOF ente_publico
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT e.* FROM ente_publico e ORDER BY e.denominacion,e.rif_institucional;
END $$;

/**
 * @brief Consultar competencias.
 * @spec SDD-TP-03
 * @param p_rif RIF de la entidad (VARCHAR).
 * @return SETOF competencia. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: competencia. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_competencias(p_rif VARCHAR) RETURNS SETOF competencia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT c.* FROM competencia c WHERE c.rif_institucional=p_rif
        ORDER BY c.nombre_estado,c.nombre_municipio;
END $$;

/**
 * @brief Modificar ente.
 * @spec SDD-TP-03
 * @param p_rif RIF de la entidad (VARCHAR).
 * @param p_nuevo_rif nuevo rif (VARCHAR).
 * @param p_denominacion denominacion (VARCHAR).
 * @param p_nivel nivel (VARCHAR).
 * @param p_enlace enlace (VARCHAR).
 * @param p_decreto decreto (VARCHAR).
 * @param p_contrasena Contraseña recibida; no registrar su valor (TEXT).
 * @param p_municipios municipios (JSONB).
 * @details Orígenes consultados: cuenta_ente_publico. Escrituras declaradas: UPDATE
 * ente_publico; UPDATE cuenta. Delega comprobaciones o cálculos en fn_administrador_actual,
 * fn_hash_contrasena_ente, fn_reemplazar_competencias, fn_verificar_ente.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Ente inexistente.
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_ente
 * @see fn_reemplazar_competencias
 * @see fn_verificar_ente
 */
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

/**
 * @brief Eliminar ente.
 * @spec SDD-TP-03
 * @param p_rif RIF de la entidad (VARCHAR).
 * @details Orígenes consultados: ente_publico, pertenece_a, cuenta_ente_publico, competencia,
 * cuenta. Escrituras declaradas: DELETE FROM competencia; DELETE FROM cuenta_ente_publico;
 * DELETE FROM ente_publico; DELETE FROM cuenta. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @note Bloqueos de filas: FOR UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Ente inexistente.
 * @exception foreign_key_violation El ente tiene funcionarios asociados.
 * @see fn_administrador_actual
 */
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
