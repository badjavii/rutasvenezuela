-- ============================================================
/**
 * @file database/03_reglas/actores-comercios.sql
 * @author Valeria Loreto
 * @brief Implementa la participación obligatoria y la disponibilidad horaria de los
 * comercios.
 * @spec SDD-AC-02
 *
 * @restriction RR-63, RR-66, RR-67, RR-119
 *
 * @functions
 * 1. tf_comercio_con_cuenta
 * 2. tf_comercio_con_ubicacion
 * 3. tf_comercio_con_horario
 * 4. tf_disponible_sin_cruce
 *
 * @triggers
 * 1. tg_comercio_con_cuenta
 * 2. tg_cuenta_comercio_con_cuenta
 * 3. tg_comercio_con_ubicacion
 * 4. tg_ubicado_con_ubicacion
 * 5. tg_comercio_con_horario
 * 6. tg_disponible_con_horario
 * 7. tg_disponible_sin_cruce
 *
 * @pre Las relaciones y claves foráneas de las fases 01 y 02 deben existir.
 * @note Las participaciones mínimas se verifican mediante constraint triggers
 * diferidos. El solapamiento de horarios se comprueba mediante un trigger AFTER no
 * diferible.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions para los objetos
 * compartidos y de extensiones.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- Qué hace: Revisa que todo comercio tenga su cuenta para entrar al sistema (RR-63).
/**
 * @brief Comprueba que cada comercio existente tenga una cuenta lógica.
 * @restriction RR-63
 *
 * @details Obtiene el RIF de NEW si el evento proviene de comercio y de OLD si
 * proviene de cuenta_comercio.
 *
 * Bloquea la fila del comercio mediante FOR NO KEY UPDATE para coordinar las
 * comprobaciones concurrentes. Si el comercio ya no existe, finaliza sin exigir
 * la asociación. En caso contrario, comprueba que exista una fila en
 * cuenta_comercio.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 * @exception check_violation (23514) Si el comercio existe y no tiene una cuenta
 * lógica.
 *
 * @security SECURITY DEFINER ejecuta con los privilegios del propietario de la
 * rutina. La ruta de búsqueda se fija a rutasvzla, pg_temp.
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

-- Qué hace: Al insertar o modificar en comercio: revisa que todo comercio tenga su cuenta para entrar al sistema (RR-63); se comprueba al COMMIT.
/**
 * @brief Verifica la participación obligatoria del comercio en cuenta_comercio.
 * @restriction RR-63
 *
 * @event INSERT OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details La comprobación diferida permite crear el comercio y su asociación en
 * sentencias distintas de una misma transacción. Se ejecuta al confirmar la
 * transacción o al adelantar la evaluación mediante SET CONSTRAINTS.
 *
 * @see tf_comercio_con_cuenta
 */
CREATE CONSTRAINT TRIGGER tg_comercio_con_cuenta
    AFTER INSERT OR UPDATE OF rif_juridico ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_cuenta();

-- Qué hace: Al borrar o modificar en cuenta_comercio: revisa que todo comercio tenga su cuenta para entrar al sistema (RR-63); se comprueba al COMMIT.
/**
 * @brief Revalida la participación del comercio al retirar o modificar su vínculo
 * en cuenta_comercio.
 * @restriction RR-63
 *
 * @event DELETE OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el comercio anteriormente asociado conserve una cuenta
 * lógica, siempre que continúe existiendo al evaluar la restricción.
 *
 * La evaluación diferida permite reemplazar asociaciones durante la transacción
 * sin exigir su existencia en cada estado intermedio.
 *
 * @see tf_comercio_con_cuenta
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_comercio_con_cuenta
    AFTER DELETE OR UPDATE OF rif_juridico ON cuenta_comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_cuenta();

-- Qué hace: Revisa que todo comercio tenga registrada su ubicación (RR-66).
/**
 * @brief Comprueba que cada comercio existente tenga una ubicación geográfica.
 * @restriction RR-66
 *
 * @details Obtiene el RIF de NEW si el evento proviene de comercio y de OLD si
 * proviene de ubicado.
 *
 * Bloquea la fila del comercio mediante FOR NO KEY UPDATE para coordinar las
 * comprobaciones concurrentes. Si el comercio ya no existe, finaliza sin exigir
 * la asociación. En caso contrario, comprueba que exista una fila en ubicado.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 * @exception check_violation (23514) Si el comercio existe y no tiene una
 * ubicación geográfica.
 *
 * @security SECURITY DEFINER ejecuta con los privilegios del propietario de la
 * rutina. La ruta de búsqueda se fija a rutasvzla, pg_temp.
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

-- Qué hace: Al insertar o modificar en comercio: revisa que todo comercio tenga registrada su ubicación (RR-66); se comprueba al COMMIT.
/**
 * @brief Verifica la participación obligatoria del comercio en ubicado.
 * @restriction RR-66
 *
 * @event INSERT OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details La comprobación diferida permite registrar el comercio y asociar su
 * ubicación geográfica mediante sentencias distintas de una misma transacción.
 *
 * @see tf_comercio_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_comercio_con_ubicacion
    AFTER INSERT OR UPDATE OF rif_juridico ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_ubicacion();

-- Qué hace: Al borrar o modificar en ubicado: revisa que todo comercio tenga registrada su ubicación (RR-66); se comprueba al COMMIT.
/**
 * @brief Revalida la ubicación obligatoria al retirar o modificar una asociación
 * en ubicado.
 * @restriction RR-66
 *
 * @event DELETE OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el comercio anteriormente asociado conserve una ubicación
 * geográfica, siempre que continúe existiendo al evaluar la restricción.
 *
 * @see tf_comercio_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_ubicado_con_ubicacion
    AFTER DELETE OR UPDATE OF rif_juridico ON ubicado
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_ubicacion();

-- Qué hace: Revisa que todo comercio tenga al menos un horario de atención (RR-67).
/**
 * @brief Comprueba que cada comercio existente tenga al menos un intervalo de
 * disponibilidad.
 * @restriction RR-67
 *
 * @details Obtiene el RIF de NEW si el evento proviene de comercio y de OLD si
 * proviene de disponible.
 *
 * Bloquea la fila del comercio mediante FOR NO KEY UPDATE para coordinar las
 * comprobaciones concurrentes. Si el comercio ya no existe, finaliza sin exigir
 * la asociación. En caso contrario, comprueba que exista al menos una fila en
 * disponible.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 * @exception check_violation (23514) Si el comercio existe y no tiene horarios
 * asociados.
 *
 * @security SECURITY DEFINER ejecuta con los privilegios del propietario de la
 * rutina. La ruta de búsqueda se fija a rutasvzla, pg_temp.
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

-- Qué hace: Al insertar o modificar en comercio: revisa que todo comercio tenga al menos un horario de atención (RR-67); se comprueba al COMMIT.
/**
 * @brief Verifica la participación mínima del comercio en disponible.
 * @restriction RR-67
 *
 * @event INSERT OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar el comercio antes de incorporar sus horarios dentro
 * de una misma transacción. La participación mínima se verifica al confirmar
 * la transacción, salvo evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_comercio_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_comercio_con_horario
    AFTER INSERT OR UPDATE OF rif_juridico ON comercio
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_horario();

-- Qué hace: Al borrar o modificar en disponible: revisa que todo comercio tenga al menos un horario de atención (RR-67); se comprueba al COMMIT.
/**
 * @brief Revalida la disponibilidad mínima al retirar o modificar los horarios
 * asociados a un comercio.
 * @restriction RR-67
 *
 * @event DELETE OR UPDATE OF rif_juridico
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Impide que un comercio existente quede sin horarios al confirmar la
 * transacción. La evaluación diferida permite sustituir todos sus intervalos
 * mediante operaciones coordinadas de eliminación e inserción.
 *
 * @see tf_comercio_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_disponible_con_horario
    AFTER DELETE OR UPDATE OF rif_juridico ON disponible
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_comercio_con_horario();

-- Qué hace: Impide que un comercio tenga dos horarios que se crucen el mismo día (RR-119).
/**
 * @brief Rechaza horarios solapados de un mismo comercio y día.
 * @restriction RR-119
 *
 * @details Bloquea la fila del comercio mediante FOR NO KEY UPDATE antes de
 * consultar disponible.
 *
 * Compara el intervalo NEW con los demás intervalos del mismo comercio y día,
 * excluyendo aquel que posee las mismas horas de apertura y cierre.
 *
 * Existe solapamiento cuando la apertura de cada intervalo es anterior al cierre
 * del otro. Las comparaciones estrictas permiten intervalos adyacentes, en los
 * que la hora de cierre de uno coincide con la apertura del siguiente.
 *
 * @return NULL. El valor de retorno se ignora en un trigger AFTER.
 * @exception check_violation (23514) Si se detecta otro intervalo solapado.
 *
 * @security SECURITY DEFINER ejecuta con los privilegios del propietario de la
 * rutina. La ruta de búsqueda se fija a rutasvzla, pg_temp.
 *
 * @see tg_disponible_sin_cruce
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

-- Qué hace: Al insertar o modificar en disponible: impide que un comercio tenga dos horarios que se crucen el mismo día (RR-119).
/**
 * @brief Comprueba la ausencia de solapamientos al insertar o modificar un horario.
 * @restriction RR-119
 *
 * @event INSERT OR UPDATE OF rif_juridico, dia_semana, hora_apertura, hora_cierre
 * @timing AFTER
 * @granularity FOR EACH ROW
 *
 * @details Ejecuta la comprobación de los intervalos modificados sin diferirla
 * hasta COMMIT, a diferencia de los constraint triggers de participación mínima.
 *
 * @see tf_disponible_sin_cruce
 */
CREATE TRIGGER tg_disponible_sin_cruce
    AFTER INSERT OR UPDATE OF rif_juridico, dia_semana, hora_apertura, hora_cierre ON disponible
    FOR EACH ROW EXECUTE FUNCTION tf_disponible_sin_cruce();