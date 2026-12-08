-- ============================================================
/**
 * @file database/03_reglas/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Implementa las restricciones de identidad de los actores y las funciones
 * de resolución de identidad a partir del contexto transaccional.
 * @spec SDD-AC-01
 *
 * @restriction RR-61, RR-62, RR-64, RR-65, RR-68
 *
 * @functions
 * 1. fn_verificar_cuenta_actor
 * 2. tf_cuenta_actor
 * 3. fn_verificar_visitante_identidad
 * 4. tf_visitante_identidad
 * 5. fn_verificar_funcionario_identidad
 * 6. tf_funcionario_identidad
 * 7. fn_verificar_administrador_identidad
 * 8. tf_administrador_identidad
 * 9. fn_cuenta_actual
 * 10. fn_administrador_actual
 * 11. fn_visitante_actual
 * 12. fn_comercio_actual
 * 13. fn_funcionario_actual
 * 14. fn_ente_actual
 * 15. fn_guia_actual
 *
 * @triggers
 * 1. tg_cuenta_cuenta_actor
 * 2. tg_cuenta_visitante_cuenta_actor
 * 3. tg_cuenta_guia_cuenta_actor
 * 4. tg_cuenta_comercio_cuenta_actor
 * 5. tg_cuenta_ente_publico_cuenta_actor
 * 6. tg_cuenta_funcionario_cuenta_actor
 * 7. tg_cuenta_administrador_cuenta_actor
 * 8. tg_visitante_visitante_identidad
 * 9. tg_cuenta_visitante_visitante_identidad
 * 10. tg_funcionario_funcionario_identidad
 * 11. tg_cuenta_funcionario_funcionario_identidad
 * 12. tg_pertenece_a_funcionario_identidad
 * 13. tg_administrador_administrador_identidad
 * 14. tg_cuenta_administrador_administrador_identidad
 *
 * @pre Las relaciones de identidad y sus claves foráneas deben existir.
 * @note Las restricciones de participación se comprueban mediante constraint
 * triggers diferidos.
 *
 * @security Las funciones de identidad utilizan el contexto transaccional
 * establecido por la capa de aplicación. No autentican contraseñas ni validan
 * directamente la cookie de sesión.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla y sitúa pg_temp al final de los esquemas explícitos
 * para la resolución de relaciones y tipos.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path = rutasvzla, pg_temp;

-- Qué hace: Revisa que cada cuenta pertenezca a uno y solo uno de los seis tipos de actor (RR-61).
/**
 * @brief Comprueba la participación total y exclusiva de una cuenta entre los
 * seis tipos de actor.
 * @restriction RR-61
 *
 * @param p_id Identificador lógico de la cuenta (integer).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Bloquea la fila de cuenta mediante FOR NO KEY UPDATE para coordinar
 * las verificaciones concurrentes. Si la cuenta ya no existe, finaliza sin
 * exigir sus asociaciones.
 *
 * Obtiene por separado la cantidad de asociaciones en cuenta_visitante,
 * cuenta_guia, cuenta_comercio, cuenta_ente_publico, cuenta_funcionario y
 * cuenta_administrador. La suma debe ser exactamente uno.
 *
 * La acumulación de resultados independientes evita utilizar una subconsulta
 * en la cláusula FROM, conforme a las convenciones académicas del proyecto.
 *
 * @exception check_violation (23514) Si la cuenta existente no tiene ningún
 * actor asociado o posee más de uno.
 *
 * @security La función utiliza los privilegios del invocador. Cuando se ejecuta
 * mediante tf_cuenta_actor(), utiliza el contexto de dicha función SECURITY
 * DEFINER.
 *
 * @see tf_cuenta_actor
 */
CREATE FUNCTION fn_verificar_cuenta_actor(p_id integer) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    total integer := 0;
    parcial integer;
BEGIN
    PERFORM 1 FROM cuenta WHERE id_cuenta = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- RR-61: Conteo acumulado de las asociaciones de los seis tipos de actor.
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

-- Qué hace: Revisa que la cuenta siga siendo de un solo actor (RR-61).
/**
 * @brief Revalida las asociaciones de una cuenta ante modificaciones de las
 * relaciones de identidad.
 * @restriction RR-61
 *
 * @details Comprueba OLD.id_cuenta en operaciones UPDATE y DELETE. Comprueba
 * NEW.id_cuenta en operaciones INSERT o cuando UPDATE modifica el identificador.
 *
 * IS DISTINCT FROM evita repetir la comprobación de una misma cuenta cuando
 * su identificador permanece intacto.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_cuenta_actor
 */
CREATE FUNCTION tf_cuenta_actor() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Revalida la cuenta anterior, que pudo perder una asociación.
        PERFORM fn_verificar_cuenta_actor(OLD.id_cuenta);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.id_cuenta IS DISTINCT FROM OLD.id_cuenta) THEN
        -- Revalida la cuenta nueva cuando se inserta o cambia su identificador.
        PERFORM fn_verificar_cuenta_actor(NEW.id_cuenta);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en cuenta: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación total y exclusiva al modificar cuenta.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite crear la cuenta y asociarla posteriormente con un actor
 * dentro de una misma transacción. La comprobación se realiza al confirmar
 * la transacción o mediante SET CONSTRAINTS.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Al insertar, modificar o borrar en cuenta_visitante: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Revalida la especialización de cuenta al modificar cuenta_visitante.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las cuentas afectadas mantengan exactamente una
 * asociación de actor al finalizar la transacción.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Al insertar, modificar o borrar en cuenta_guia: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Revalida la especialización de cuenta al modificar cuenta_guia.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las cuentas afectadas mantengan exactamente una
 * asociación de actor al finalizar la transacción.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Al insertar, modificar o borrar en cuenta_comercio: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Revalida la especialización de cuenta al modificar cuenta_comercio.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las cuentas afectadas mantengan exactamente una
 * asociación de actor al finalizar la transacción.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_comercio_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_comercio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Al insertar, modificar o borrar en cuenta_ente_publico: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Revalida la especialización de cuenta al modificar cuenta_ente_publico.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las cuentas afectadas mantengan exactamente una
 * asociación de actor al finalizar la transacción.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Al insertar, modificar o borrar en cuenta_funcionario: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Revalida la especialización de cuenta al modificar cuenta_funcionario.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las cuentas afectadas mantengan exactamente una
 * asociación de actor al finalizar la transacción.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Al insertar, modificar o borrar en cuenta_administrador: revisa que la cuenta siga siendo de un solo actor (RR-61); se comprueba al COMMIT.
/**
 * @brief Revalida la especialización de cuenta al modificar
 * cuenta_administrador.
 * @restriction RR-61
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las cuentas afectadas mantengan exactamente una
 * asociación de actor al finalizar la transacción.
 *
 * @see tf_cuenta_actor
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_cuenta_actor
AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_cuenta_actor();

-- Qué hace: Revisa que el visitante tenga su cuenta (RR-62).
/**
 * @brief Comprueba que cada visitante existente tenga una cuenta lógica.
 * @restriction RR-62
 *
 * @param p_id Cédula o pasaporte del visitante (varchar).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Bloquea la fila de visitante mediante FOR NO KEY UPDATE para
 * coordinar las comprobaciones concurrentes.
 *
 * Si el visitante ya no existe, finaliza sin exigir la asociación. En caso
 * contrario, comprueba la existencia de una fila en cuenta_visitante.
 *
 * @exception check_violation (23514) Si el visitante existe y no tiene una
 * cuenta lógica asociada.
 *
 * @security Utiliza los privilegios del invocador. Su ejecución mediante
 * tf_visitante_identidad() proporciona el contexto SECURITY DEFINER.
 *
 * @see tf_visitante_identidad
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

-- Qué hace: Revisa que el visitante no se quede sin cuenta (RR-62).
/**
 * @brief Revalida la participación obligatoria del visitante en
 * cuenta_visitante.
 * @restriction RR-62
 *
 * @details Comprueba la identidad anterior en UPDATE y DELETE, y la identidad
 * nueva en INSERT o cuando se modifica la cédula o pasaporte.
 *
 * Delega las comprobaciones de existencia y participación en
 * fn_verificar_visitante_identidad().
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_visitante_identidad
 */
CREATE FUNCTION tf_visitante_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Revalida la identidad anterior, que pudo perder su asociación.
        PERFORM fn_verificar_visitante_identidad(OLD.cedula_pasaporte);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_pasaporte IS DISTINCT FROM OLD.cedula_pasaporte) THEN
        -- Revalida la identidad nueva cuando se inserta o cambia la clave.
        PERFORM fn_verificar_visitante_identidad(NEW.cedula_pasaporte);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en visitante: revisa que el visitante no se quede sin cuenta (RR-62); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación obligatoria al modificar visitante.
 * @restriction RR-62
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar el visitante y asociar su cuenta mediante
 * sentencias independientes dentro de una misma transacción.
 *
 * @see tf_visitante_identidad
 */
CREATE CONSTRAINT TRIGGER tg_visitante_visitante_identidad
AFTER INSERT OR UPDATE OR DELETE ON visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

-- Qué hace: Al insertar, modificar o borrar en cuenta_visitante: revisa que el visitante no se quede sin cuenta (RR-62); se comprueba al COMMIT.
/**
 * @brief Revalida la participación del visitante al modificar su asociación
 * en cuenta_visitante.
 * @restriction RR-62
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que los visitantes afectados conserven una cuenta lógica
 * al evaluar la restricción, siempre que continúen existiendo.
 *
 * @see tf_visitante_identidad
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_visitante_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_visitante_identidad();

-- Qué hace: Revisa que el funcionario tenga cuenta y pertenezca a un ente (RR-64, RR-68).
/**
 * @brief Comprueba que cada funcionario existente tenga una cuenta lógica
 * y una adscripción institucional.
 * @restriction RR-64, RR-68
 *
 * @param p_id Cédula del funcionario (varchar).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Bloquea la fila de funcionario mediante FOR NO KEY UPDATE para
 * coordinar las comprobaciones concurrentes.
 *
 * Si el funcionario ya no existe, finaliza sin exigir sus asociaciones.
 * En caso contrario, comprueba la existencia de una fila en cuenta_funcionario
 * y otra en pertenece_a.
 *
 * @exception check_violation (23514) Si falta la cuenta lógica exigida por
 * RR-64 o la adscripción institucional exigida por RR-68.
 *
 * @security Utiliza los privilegios del invocador. Su ejecución mediante
 * tf_funcionario_identidad() proporciona el contexto SECURITY DEFINER.
 *
 * @see tf_funcionario_identidad
 */
CREATE FUNCTION fn_verificar_funcionario_identidad(p_id varchar) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM funcionario WHERE cedula_funcionario = p_id FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- RR-64: Participación obligatoria del funcionario en cuenta_funcionario.
    IF NOT EXISTS (SELECT FROM cuenta_funcionario WHERE cedula_funcionario = p_id) THEN
        RAISE EXCEPTION 'RR-64: falta la cuenta de funcionario' USING ERRCODE = '23514';
    END IF;
    -- RR-68: Participación obligatoria del funcionario en pertenece_a.
    IF NOT EXISTS (SELECT FROM pertenece_a WHERE cedula_funcionario = p_id) THEN
        RAISE EXCEPTION 'RR-68: falta el ente del funcionario' USING ERRCODE = '23514';
    END IF;
END;
$$;

-- Qué hace: Revisa que el funcionario no se quede sin cuenta ni sin ente (RR-64, RR-68).
/**
 * @brief Revalida la cuenta lógica y adscripción institucional del funcionario.
 * @restriction RR-64, RR-68
 *
 * @details Comprueba la identidad anterior en UPDATE y DELETE, y la identidad
 * nueva en INSERT o cuando se modifica la cédula del funcionario.
 *
 * Delega las comprobaciones de participación en
 * fn_verificar_funcionario_identidad().
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_funcionario_identidad
 */
CREATE FUNCTION tf_funcionario_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Revalida la identidad anterior, que pudo perder alguna asociación.
        PERFORM fn_verificar_funcionario_identidad(OLD.cedula_funcionario);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_funcionario IS DISTINCT FROM OLD.cedula_funcionario) THEN
        -- Revalida la identidad nueva cuando se inserta o cambia la clave.
        PERFORM fn_verificar_funcionario_identidad(NEW.cedula_funcionario);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en funcionario: revisa que el funcionario no se quede sin cuenta ni sin ente (RR-64, RR-68); se comprueba al COMMIT.
/**
 * @brief Comprueba las participaciones obligatorias al modificar funcionario.
 * @restriction RR-64, RR-68
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar el funcionario, su cuenta y su adscripción
 * institucional mediante sentencias independientes de una misma transacción.
 *
 * @see tf_funcionario_identidad
 */
CREATE CONSTRAINT TRIGGER tg_funcionario_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

-- Qué hace: Al insertar, modificar o borrar en cuenta_funcionario: revisa que el funcionario no se quede sin cuenta ni sin ente (RR-64, RR-68); se comprueba al COMMIT.
/**
 * @brief Revalida la identidad del funcionario al modificar cuenta_funcionario.
 * @restriction RR-64, RR-68
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que los funcionarios afectados conserven una cuenta
 * lógica y una adscripción institucional al evaluar la restricción.
 *
 * @see tf_funcionario_identidad
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

-- Qué hace: Al insertar, modificar o borrar en pertenece_a: revisa que el funcionario no se quede sin cuenta ni sin ente (RR-64, RR-68); se comprueba al COMMIT.
/**
 * @brief Revalida la identidad institucional del funcionario al modificar
 * pertenece_a.
 * @restriction RR-64, RR-68
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite reemplazar la adscripción institucional durante una
 * transacción, comprobando que el funcionario existente conserve su cuenta
 * y su adscripción al evaluar la restricción.
 *
 * @see tf_funcionario_identidad
 */
CREATE CONSTRAINT TRIGGER tg_pertenece_a_funcionario_identidad
AFTER INSERT OR UPDATE OR DELETE ON pertenece_a
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_funcionario_identidad();

-- Qué hace: Revisa que el administrador tenga su cuenta (RR-65).
/**
 * @brief Comprueba que cada administrador existente tenga una cuenta lógica.
 * @restriction RR-65
 *
 * @param p_id Cédula del administrador (varchar).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Bloquea la fila de administrador mediante FOR NO KEY UPDATE para
 * coordinar las comprobaciones concurrentes.
 *
 * Si el administrador ya no existe, finaliza sin exigir la asociación. En
 * caso contrario, comprueba la existencia de una fila en cuenta_administrador.
 *
 * @exception check_violation (23514) Si el administrador existe y no tiene
 * una cuenta lógica asociada.
 *
 * @security Utiliza los privilegios del invocador. Su ejecución mediante
 * tf_administrador_identidad() proporciona el contexto SECURITY DEFINER.
 *
 * @see tf_administrador_identidad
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

-- Qué hace: Revisa que el administrador no se quede sin cuenta (RR-65).
/**
 * @brief Revalida la participación obligatoria del administrador en
 * cuenta_administrador.
 * @restriction RR-65
 *
 * @details Comprueba la identidad anterior en UPDATE y DELETE, y la identidad
 * nueva en INSERT o cuando se modifica la cédula del administrador.
 *
 * Delega las comprobaciones en fn_verificar_administrador_identidad().
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_administrador_identidad
 */
CREATE FUNCTION tf_administrador_identidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        -- Revalida la identidad anterior, que pudo perder su asociación.
        PERFORM fn_verificar_administrador_identidad(OLD.cedula_admin);
    END IF;
    IF TG_OP = 'INSERT' OR (TG_OP = 'UPDATE' AND NEW.cedula_admin IS DISTINCT FROM OLD.cedula_admin) THEN
        -- Revalida la identidad nueva cuando se inserta o cambia la clave.
        PERFORM fn_verificar_administrador_identidad(NEW.cedula_admin);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en administrador: revisa que el administrador no se quede sin cuenta (RR-65); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación obligatoria al modificar administrador.
 * @restriction RR-65
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar el administrador y asociar su cuenta mediante
 * sentencias independientes de una misma transacción.
 *
 * @see tf_administrador_identidad
 */
CREATE CONSTRAINT TRIGGER tg_administrador_administrador_identidad
AFTER INSERT OR UPDATE OR DELETE ON administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

-- Qué hace: Al insertar, modificar o borrar en cuenta_administrador: revisa que el administrador no se quede sin cuenta (RR-65); se comprueba al COMMIT.
/**
 * @brief Revalida la participación del administrador al modificar
 * cuenta_administrador.
 * @restriction RR-65
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que los administradores afectados conserven una cuenta
 * lógica al evaluar la restricción, siempre que continúen existiendo.
 *
 * @see tf_administrador_identidad
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_administrador_administrador_identidad
AFTER INSERT OR UPDATE OR DELETE ON cuenta_administrador
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_administrador_identidad();

-- Qué hace: Devuelve el id de la cuenta que inició sesión, leído del contexto que fija la web en la transacción.
/**
 * @brief Recupera la identidad lógica de la cuenta desde el contexto
 * transaccional de la aplicación.
 *
 * @pre La aplicación debe establecer app.id_cuenta a partir de una sesión
 * previamente autenticada y validada.
 *
 * @return Identificador de una cuenta existente (integer).
 *
 * @details Recupera el parámetro de configuración app.id_cuenta mediante
 * current_setting, permitiendo que el parámetro no exista.
 *
 * Convierte el valor a integer y comprueba la existencia de la cuenta.
 * El bloqueo FOR SHARE protege la fila contra modificaciones y eliminaciones
 * incompatibles durante la transacción del llamador.
 *
 * @exception insufficient_privilege (42501) Si el contexto está ausente,
 * vacío, contiene un identificador inválido, excede el rango de integer o
 * no corresponde a una cuenta existente.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La función confía en el contexto establecido por la aplicación autorizada.
 * No comprueba contraseñas, firmas de cookies ni la vigencia de sesion_web.
 *
 * @see fn_validar_sesion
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

-- Qué hace: Devuelve la cédula del administrador de la sesión; falla si la cuenta no es de administrador.
/**
 * @brief Resuelve la identidad del administrador asociado a la cuenta actual.
 *
 * @pre El contexto app.id_cuenta debe identificar una cuenta válida.
 *
 * @return Cédula del administrador (varchar).
 *
 * @details Recupera el identificador lógico mediante fn_cuenta_actual() y
 * consulta cuenta_administrador para obtener cedula_admin.
 *
 * El bloqueo FOR SHARE protege la asociación durante la transacción del
 * llamador, evitando modificaciones o eliminaciones incompatibles.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no es válida o no
 * corresponde a un administrador.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La identidad no se recibe
 * como parámetro de la operación de negocio.
 *
 * @see fn_cuenta_actual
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

-- Qué hace: Devuelve la cédula o pasaporte del visitante de la sesión; falla si no es visitante.
/**
 * @brief Resuelve la identidad del visitante asociado a la cuenta actual.
 *
 * @pre El contexto app.id_cuenta debe identificar una cuenta válida.
 *
 * @return Cédula o pasaporte del visitante (varchar).
 *
 * @details Recupera el identificador lógico mediante fn_cuenta_actual() y
 * consulta cuenta_visitante para obtener cedula_pasaporte.
 *
 * El bloqueo FOR SHARE protege la asociación durante la transacción del
 * llamador.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no es válida o no
 * corresponde a un visitante.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La identidad se obtiene
 * del contexto transaccional, no de parámetros proporcionados por el cliente.
 *
 * @see fn_cuenta_actual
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

-- Qué hace: Devuelve el RIF del comercio de la sesión; falla si la cuenta no es de comercio.
/**
 * @brief Resuelve la identidad del comercio asociado a la cuenta actual.
 *
 * @pre El contexto app.id_cuenta debe identificar una cuenta válida.
 *
 * @return RIF jurídico del comercio (varchar).
 *
 * @details Recupera el identificador lógico mediante fn_cuenta_actual() y
 * consulta cuenta_comercio para obtener rif_juridico.
 *
 * El bloqueo FOR SHARE protege la asociación durante la transacción del
 * llamador.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no es válida o no
 * corresponde a un comercio.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. Permite resolver la
 * identidad del comercio sin recibir su RIF como parámetro de autorización.
 *
 * @see fn_cuenta_actual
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

-- Qué hace: Devuelve la cédula del funcionario de la sesión; falla si no es funcionario.
/**
 * @brief Resuelve la identidad del funcionario asociado a la cuenta actual.
 *
 * @pre El contexto app.id_cuenta debe identificar una cuenta válida.
 *
 * @return Cédula del funcionario (varchar).
 *
 * @details Recupera el identificador lógico mediante fn_cuenta_actual() y
 * consulta cuenta_funcionario para obtener cedula_funcionario.
 *
 * El bloqueo FOR SHARE protege la asociación durante la transacción del
 * llamador.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no es válida o no
 * corresponde a un funcionario.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note La identificación del funcionario no constituye por sí sola una
 * comprobación de su competencia territorial.
 *
 * @see fn_cuenta_actual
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

-- Qué hace: Devuelve el RIF del ente público de la sesión; falla si no es un ente.
/**
 * @brief Resuelve la identidad del ente público asociado a la cuenta actual.
 *
 * @pre El contexto app.id_cuenta debe identificar una cuenta válida.
 *
 * @return RIF institucional del ente público (varchar).
 *
 * @details Recupera el identificador lógico mediante fn_cuenta_actual() y
 * consulta cuenta_ente_publico para obtener rif_institucional.
 *
 * El bloqueo FOR SHARE protege la asociación durante la transacción del
 * llamador.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no es válida o no
 * corresponde a un ente público.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note La competencia territorial debe comprobarse mediante las reglas y
 * políticas correspondientes a cada operación institucional.
 *
 * @see fn_cuenta_actual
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

-- Qué hace: Devuelve el RTN y la licencia del guía de la sesión; falla si no es guía.
/**
 * @brief Resuelve la identidad profesional del guía asociado a la cuenta
 * actual.
 *
 * @pre El contexto app.id_cuenta debe identificar una cuenta válida.
 *
 * @return TABLE (rtn varchar, codigo_licencia varchar). Contiene ambos
 * componentes de la clave natural del guía.
 *
 * @details Recupera el identificador lógico mediante fn_cuenta_actual() y
 * consulta cuenta_guia para obtener el registro turístico nacional y el
 * código de licencia.
 *
 * A diferencia de los demás actores, la identidad natural del guía está
 * representada mediante una clave compuesta, por lo que se recuperan ambos
 * atributos mediante RETURN QUERY.
 *
 * El bloqueo FOR SHARE protege la asociación durante la transacción del
 * llamador.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no es válida o no
 * corresponde a un guía.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La identidad profesional
 * se obtiene del contexto transaccional.
 *
 * @see fn_cuenta_actual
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