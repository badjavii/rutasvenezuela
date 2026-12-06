-- ============================================================
/**
 * @file database/03_reglas/actores-comercios.sql
 * @author Valeria Loreto
 * @brief Reglas y operaciones de actores comercios.
 * @note Las restricciones conservan la autoridad del gestor.
 * @spec SDD-AC-02
 * @note Las firmas y el SQL de esta fase conservan su implementación original.
 */
-- ============================================================

-- 03_reglas/actores-comercios.sql · Responsable: Valeria Loreto
-- Spec: specs/actors-commerce/actores-comercios/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-63: todo comercio tiene su cuenta.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición comercio con cuenta según el contrato de la capacidad.
 * @spec SDD-AC-02
 * @restriction RR-63
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: comercio, cuenta_comercio.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception check_violation RR-63: el comercio % debe tener una cuenta..
 *
 * @note Documentación previa conservada:
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-63
 */
CREATE FUNCTION tf_comercio_con_cuenta() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_rif comercio.rif_juridico%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'comercio' THEN
        v_rif := NEW.rif_juridico;
    ELSE
        v_rif := OLD.rif_juridico;
    END IF;
    PERFORM 1 FROM comercio WHERE rif_juridico = v_rif FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM cuenta_comercio WHERE rif_juridico = v_rif) THEN
        RAISE EXCEPTION 'RR-63: el comercio % debe tener una cuenta.', v_rif
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_comercio_con_cuenta ante cambios en comercio.
 * @spec SDD-AC-02
 * @event INSERT OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_comercio_con_cuenta
 */
CREATE CONSTRAINT TRIGGER tg_comercio_con_cuenta
    AFTER INSERT OR UPDATE OF rif_juridico ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_cuenta();

/**
 * @brief Ejecuta tf_comercio_con_cuenta ante cambios en cuenta_comercio.
 * @spec SDD-AC-02
 * @event DELETE OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_comercio_con_cuenta
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_comercio_con_cuenta
    AFTER DELETE OR UPDATE OF rif_juridico ON cuenta_comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_cuenta();

-- RR-66: todo comercio tiene su ubicación.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición comercio con ubicacion según el contrato de la capacidad.
 * @spec SDD-AC-02
 * @restriction RR-66
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: comercio, ubicado.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception check_violation RR-66: el comercio % debe tener su ubicación..
 *
 * @note Documentación previa conservada:
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-66
 */
CREATE FUNCTION tf_comercio_con_ubicacion() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_rif comercio.rif_juridico%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'comercio' THEN
        v_rif := NEW.rif_juridico;
    ELSE
        v_rif := OLD.rif_juridico;
    END IF;
    PERFORM 1 FROM comercio WHERE rif_juridico = v_rif FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ubicado WHERE rif_juridico = v_rif) THEN
        RAISE EXCEPTION 'RR-66: el comercio % debe tener su ubicación.', v_rif
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_comercio_con_ubicacion ante cambios en comercio.
 * @spec SDD-AC-02
 * @event INSERT OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_comercio_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_comercio_con_ubicacion
    AFTER INSERT OR UPDATE OF rif_juridico ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_ubicacion();

/**
 * @brief Ejecuta tf_comercio_con_ubicacion ante cambios en ubicado.
 * @spec SDD-AC-02
 * @event DELETE OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_comercio_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_ubicado_con_ubicacion
    AFTER DELETE OR UPDATE OF rif_juridico ON ubicado
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_ubicacion();

-- RR-67: todo comercio tiene al menos un horario.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición comercio con horario según el contrato de la capacidad.
 * @spec SDD-AC-02
 * @restriction RR-67
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: comercio, disponible.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception check_violation RR-67: el comercio % debe tener al menos un horario..
 *
 * @note Documentación previa conservada:
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-67
 */
CREATE FUNCTION tf_comercio_con_horario() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_rif comercio.rif_juridico%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'comercio' THEN
        v_rif := NEW.rif_juridico;
    ELSE
        v_rif := OLD.rif_juridico;
    END IF;
    PERFORM 1 FROM comercio WHERE rif_juridico = v_rif FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM disponible WHERE rif_juridico = v_rif) THEN
        RAISE EXCEPTION 'RR-67: el comercio % debe tener al menos un horario.', v_rif
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_comercio_con_horario ante cambios en comercio.
 * @spec SDD-AC-02
 * @event INSERT OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_comercio_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_comercio_con_horario
    AFTER INSERT OR UPDATE OF rif_juridico ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_horario();

/**
 * @brief Ejecuta tf_comercio_con_horario ante cambios en disponible.
 * @spec SDD-AC-02
 * @event DELETE OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_comercio_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_disponible_con_horario
    AFTER DELETE OR UPDATE OF rif_juridico ON disponible
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_horario();

-- RR-119: dos horarios del mismo comercio y el mismo día no se cruzan (<= permitido).
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición disponible sin cruce según el contrato de la capacidad.
 * @spec SDD-AC-02
 * @restriction RR-119
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: comercio, disponible.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception check_violation RR-119: el horario de % a % del % se cruza con otro del comercio
 * %..
 *
 * @note Documentación previa conservada:
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-119
 */
CREATE FUNCTION tf_disponible_sin_cruce() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM 1 FROM comercio WHERE rif_juridico = NEW.rif_juridico FOR NO KEY UPDATE;
    IF EXISTS (
        SELECT 1 FROM disponible d
        WHERE d.rif_juridico = NEW.rif_juridico
          AND d.dia_semana = NEW.dia_semana
          AND (d.hora_apertura, d.hora_cierre) <> (NEW.hora_apertura, NEW.hora_cierre)
          AND d.hora_apertura < NEW.hora_cierre
          AND NEW.hora_apertura < d.hora_cierre
    ) THEN
        RAISE EXCEPTION 'RR-119: el horario de % a % del % se cruza con otro del comercio %.',
            NEW.hora_apertura, NEW.hora_cierre, NEW.dia_semana, NEW.rif_juridico
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_disponible_sin_cruce ante cambios en disponible.
 * @spec SDD-AC-02
 * @event INSERT OR UPDATE OF rif_juridico, dia_semana, hora_apertura, hora_cierre
 * @timing AFTER
 * @granularity FOR EACH ROW
 * @details Se activa en el momento indicado para el evento declarado.
 * @see tf_disponible_sin_cruce
 */
CREATE TRIGGER tg_disponible_sin_cruce
    AFTER INSERT OR UPDATE OF rif_juridico, dia_semana, hora_apertura, hora_cierre ON disponible
    FOR EACH ROW EXECUTE FUNCTION tf_disponible_sin_cruce();
