-- ============================================================
/**
 * @file database/03_reglas/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Reglas y operaciones de actores identidades.
 * @note Las restricciones conservan la autoridad del gestor.
 * @spec SDD-AC-01
 * @note Las firmas y el SQL de esta fase conservan su implementación original.
 */
-- ============================================================

-- Identidades de actores · Valeria Loreto · issue #34
SET search_path = rutasvzla, pg_temp;

-- RR-61. Serializar sobre la cuenta antes de contar los seis vínculos al cierre.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la especialización total y disjunta de una cuenta entre los seis actores.
 * @spec SDD-AC-01
 * @restriction RR-61
 * @param p_id Identificador de la entidad comprobada (integer).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: cuenta, cuenta_visitante, cuenta_guia, cuenta_comercio,
 * cuenta_ente_publico, cuenta_funcionario, cuenta_administrador.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @exception 23514 RR-61: cada cuenta requiere exactamente un actor.
 *
 * @note Documentación previa conservada:
 * brief Comprueba la exclusividad de las asociaciones de actor de la cuenta.
 * param[in] p_id Valor de id utilizado en la operación.
 * return Sin valor de retorno.
 * rr RR-61
 */
CREATE FUNCTION fn_verificar_cuenta_actor(p_id integer) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    total integer := 0;
    parcial integer;
BEGIN
    PERFORM 1 FROM cuenta WHERE id_cuenta = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- Cuántos actores tiene la cuenta, sumando una categoría a la vez (sin subconsulta en el FROM).
    SELECT count(*) INTO parcial FROM cuenta_visitante WHERE id_cuenta = p_id;
    total := total + parcial;
    SELECT count(*) INTO parcial FROM cuenta_guia WHERE id_cuenta = p_id;
    total := total + parcial;
    SELECT count(*) INTO parcial FROM cuenta_comercio WHERE id_cuenta = p_id;
    total := total + parcial;
    SELECT count(*) INTO parcial FROM cuenta_ente_publico WHERE id_cuenta = p_id;
    total := total + parcial;
    SELECT count(*) INTO parcial FROM cuenta_funcionario WHERE id_cuenta = p_id;
    total := total + parcial;
    SELECT count(*) INTO parcial FROM cuenta_administrador WHERE id_cuenta = p_id;
    total := total + parcial;
    IF total <> 1 THEN
        RAISE EXCEPTION 'RR-61: cada cuenta requiere exactamente un actor' USING ERRCODE = '23514';
    END IF;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición cuenta actor según el contrato de la capacidad.
 * @spec SDD-AC-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: OLD.id_cuenta. Delega comprobaciones o cálculos en
 * fn_verificar_cuenta_actor. Distingue el evento mediante TG_OP y las versiones OLD/NEW
 * cuando están presentes.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_cuenta_actor
 */
CREATE FUNCTION tf_cuenta_actor() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_cuenta_actor(OLD.id_cuenta);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.id_cuenta IS DISTINCT FROM OLD.id_cuenta) THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_cuenta_actor(NEW.id_cuenta);
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta_visitante.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta_guia.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta_comercio.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_comercio_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_comercio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta_ente_publico.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta_funcionario.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

/**
 * @brief Ejecuta tf_cuenta_actor ante cambios en cuenta_administrador.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- RR-62
-- ------------------------------------------------------------
/**
 * @brief Verificar visitante identidad.
 * @spec SDD-AC-01
 * @restriction RR-62
 * @param p_id Identificador de la entidad comprobada (varchar).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: visitante, cuenta_visitante.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @exception 23514 RR-62: falta la cuenta de visitante.
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * return Sin valor de retorno.
 * rr RR-62
 */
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

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición visitante identidad según el contrato de la capacidad.
 * @spec SDD-AC-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: OLD.cedula_pasaporte. Delega comprobaciones o cálculos en
 * fn_verificar_visitante_identidad. Distingue el evento mediante TG_OP y las versiones
 * OLD/NEW cuando están presentes.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_visitante_identidad
 */
CREATE FUNCTION tf_visitante_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_visitante_identidad(OLD.cedula_pasaporte);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_pasaporte IS DISTINCT FROM OLD.cedula_pasaporte) THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_visitante_identidad(NEW.cedula_pasaporte);
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_visitante_identidad ante cambios en visitante.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_visitante_identidad
 */
CREATE CONSTRAINT TRIGGER tg_visitante_visitante_identidad
AFTER INSERT OR UPDATE OR DELETE ON visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

/**
 * @brief Ejecuta tf_visitante_identidad ante cambios en cuenta_visitante.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_visitante_identidad
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_visitante_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

-- RR-64
-- ------------------------------------------------------------
/**
 * @brief Verificar funcionario identidad.
 * @spec SDD-AC-01
 * @restriction RR-64, RR-68
 * @param p_id Identificador de la entidad comprobada (varchar).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: funcionario, cuenta_funcionario, pertenece_a.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @exception 23514 RR-64: falta la cuenta de funcionario; RR-68: falta el ente del
 * funcionario.
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * return Sin valor de retorno.
 * rr RR-64, RR-68
 */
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

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición funcionario identidad según el contrato de la capacidad.
 * @spec SDD-AC-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: OLD.cedula_funcionario. Delega comprobaciones o cálculos en
 * fn_verificar_funcionario_identidad. Distingue el evento mediante TG_OP y las versiones
 * OLD/NEW cuando están presentes.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_funcionario_identidad
 */
CREATE FUNCTION tf_funcionario_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_funcionario_identidad(OLD.cedula_funcionario);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_funcionario IS DISTINCT FROM OLD.cedula_funcionario) THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_funcionario_identidad(NEW.cedula_funcionario);
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_funcionario_identidad ante cambios en funcionario.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_funcionario_identidad
 */
CREATE CONSTRAINT TRIGGER tg_funcionario_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

/**
 * @brief Ejecuta tf_funcionario_identidad ante cambios en cuenta_funcionario.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_funcionario_identidad
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

/**
 * @brief Ejecuta tf_funcionario_identidad ante cambios en pertenece_a.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_funcionario_identidad
 */
CREATE CONSTRAINT TRIGGER tg_pertenece_a_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON pertenece_a
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

-- RR-65
-- ------------------------------------------------------------
/**
 * @brief Verificar administrador identidad.
 * @spec SDD-AC-01
 * @restriction RR-65
 * @param p_id Identificador de la entidad comprobada (varchar).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: administrador, cuenta_administrador.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @exception 23514 RR-65: falta la cuenta de administrador.
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * return Sin valor de retorno.
 * rr RR-65
 */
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

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición administrador identidad según el contrato de la capacidad.
 * @spec SDD-AC-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: OLD.cedula_admin. Delega comprobaciones o cálculos en
 * fn_verificar_administrador_identidad. Distingue el evento mediante TG_OP y las versiones
 * OLD/NEW cuando están presentes.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_administrador_identidad
 */
CREATE FUNCTION tf_administrador_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_administrador_identidad(OLD.cedula_admin);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_admin IS DISTINCT FROM OLD.cedula_admin) THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_administrador_identidad(NEW.cedula_admin);
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_administrador_identidad ante cambios en administrador.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_administrador_identidad
 */
CREATE CONSTRAINT TRIGGER tg_administrador_administrador_identidad
AFTER INSERT OR UPDATE OR DELETE ON administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

/**
 * @brief Ejecuta tf_administrador_identidad ante cambios en cuenta_administrador.
 * @spec SDD-AC-01
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_administrador_identidad
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_administrador_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

-- Contexto establecido por la aplicación para esta transacción.
-- ------------------------------------------------------------
/**
 * @brief Resuelve la cuenta lógica desde el contexto transaccional de la aplicación.
 * @spec SDD-AC-01
 * @return integer. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception 42501 No hay una sesión válida.
 *
 * @note Documentación previa conservada:
 * brief Valida y recupera la cuenta del contexto transaccional.
 * return Resultado de tipo integer.
 */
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

-- ------------------------------------------------------------
/**
 * @brief Resuelve la cédula administrativa de la cuenta actual.
 * @spec SDD-AC-01
 * @return varchar. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta_administrador. Delega comprobaciones o cálculos en
 * fn_cuenta_actual.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 La cuenta no corresponde a un administrador.
 * @see fn_cuenta_actual
 *
 * @note Documentación previa conservada:
 * brief Resuelve la cédula administrativa de la cuenta actual.
 * return Resultado de tipo varchar.
 * security Resuelve la identidad mediante fn_cuenta_actual.
 */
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

-- ------------------------------------------------------------
/**
 * @brief Resuelve la cédula o pasaporte del visitante.
 * @spec SDD-AC-01
 * @return varchar. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta_visitante. Delega comprobaciones o cálculos en
 * fn_cuenta_actual.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 La cuenta no corresponde al actor solicitado.
 * @see fn_cuenta_actual
 *
 * @note Documentación previa conservada:
 * brief Resuelve la cédula o pasaporte del visitante.
 * return Resultado de tipo varchar.
 * security Resuelve la identidad mediante fn_cuenta_actual.
 */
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

-- ------------------------------------------------------------
/**
 * @brief Resuelve el RIF jurídico del comercio.
 * @spec SDD-AC-01
 * @return varchar. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta_comercio. Delega comprobaciones o cálculos en
 * fn_cuenta_actual.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 La cuenta no corresponde al actor solicitado.
 * @see fn_cuenta_actual
 *
 * @note Documentación previa conservada:
 * brief Resuelve el RIF jurídico del comercio.
 * return Resultado de tipo varchar.
 * security Resuelve la identidad mediante fn_cuenta_actual.
 */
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

-- ------------------------------------------------------------
/**
 * @brief Resuelve la cédula del funcionario.
 * @spec SDD-AC-01
 * @return varchar. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta_funcionario. Delega comprobaciones o cálculos en
 * fn_cuenta_actual.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 La cuenta no corresponde al actor solicitado.
 * @see fn_cuenta_actual
 *
 * @note Documentación previa conservada:
 * brief Resuelve la cédula del funcionario.
 * return Resultado de tipo varchar.
 * security Resuelve la identidad mediante fn_cuenta_actual.
 */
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

-- ------------------------------------------------------------
/**
 * @brief Resuelve el RIF institucional de la cuenta.
 * @spec SDD-AC-01
 * @return varchar. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta_ente_publico. Delega comprobaciones o cálculos en
 * fn_cuenta_actual.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 La cuenta no corresponde al actor solicitado.
 * @see fn_cuenta_actual
 *
 * @note Documentación previa conservada:
 * brief Resuelve el RIF institucional de la cuenta.
 * return Resultado de tipo varchar.
 * security Resuelve la identidad mediante fn_cuenta_actual.
 */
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
-- ------------------------------------------------------------
/**
 * @brief Recupera RTN y licencia del guía.
 * @spec SDD-AC-01
 * @return TABLE (rtn varchar, codigo_licencia varchar). Resultado según los parámetros y las
 * comprobaciones de la rutina.
 * @details Orígenes consultados: cuenta_guia. Delega comprobaciones o cálculos en
 * fn_cuenta_actual.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 La cuenta no corresponde al actor solicitado.
 * @see fn_cuenta_actual
 *
 * @note Documentación previa conservada:
 * brief Recupera RTN y licencia del guía.
 * return Resultado de tipo TABLE (rtn varchar, codigo_licencia varchar).
 * security Resuelve la identidad mediante fn_cuenta_actual.
 */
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
