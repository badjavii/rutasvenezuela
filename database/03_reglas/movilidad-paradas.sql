-- ============================================================
/**
 * @file database/03_reglas/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Reglas y operaciones de movilidad paradas.
 * @note Las restricciones conservan la autoridad del gestor.
 * @spec SDD-MR-02
 */
-- ============================================================

-- 03_reglas/movilidad-paradas.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/movilidad-paradas/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-31, RR-32 y RR-33 se verifican al confirmar la transacción (sección 8 de la
-- spec): registrar una parada envía la parada, su ubicación, su tramo y sus
-- horarios juntos. Cada trigger revisa una parada: la insertada o con código nuevo,
-- o la que tenía la fila eliminada o movida. Si esa parada ya no existe, no hay
-- nada que exigir: sus datos se fueron con ella por las claves foráneas.

-- RR-31
-- ------------------------------------------------------------
/**
 * @brief Parada transporte con ubicacion.
 * @spec SDD-MR-02
 * @restriction RR-31
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: parada_transporte, se_localiza.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-31: la parada % debe tener su ubicación..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-31
 */
CREATE FUNCTION tf_parada_transporte_con_ubicacion() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_codigo parada_transporte.codigo_terminal%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'parada_transporte' THEN
        v_codigo := NEW.codigo_terminal;
    ELSE
        v_codigo := OLD.codigo_terminal;
    END IF;
    IF EXISTS (SELECT 1 FROM parada_transporte WHERE codigo_terminal = v_codigo)
       AND NOT EXISTS (SELECT 1 FROM se_localiza WHERE codigo_terminal = v_codigo) THEN
        RAISE EXCEPTION 'RR-31: la parada % debe tener su ubicación.', v_codigo
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_parada_transporte_con_ubicacion ante cambios en parada_transporte.
 * @spec SDD-MR-02
 * @event INSERT OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_parada_transporte_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_parada_transporte_con_ubicacion
    AFTER INSERT OR UPDATE OF codigo_terminal ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_ubicacion();

/**
 * @brief Ejecuta tf_parada_transporte_con_ubicacion ante cambios en se_localiza.
 * @spec SDD-MR-02
 * @event DELETE OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_parada_transporte_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_se_localiza_con_ubicacion
    AFTER DELETE OR UPDATE OF codigo_terminal ON se_localiza
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_ubicacion();

-- RR-32
-- ------------------------------------------------------------
/**
 * @brief Parada transporte con tramo.
 * @spec SDD-MR-02
 * @restriction RR-32
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: parada_transporte, esta_en.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-32: la parada % debe estar en un tramo..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-32
 */
CREATE FUNCTION tf_parada_transporte_con_tramo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_codigo parada_transporte.codigo_terminal%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'parada_transporte' THEN
        v_codigo := NEW.codigo_terminal;
    ELSE
        v_codigo := OLD.codigo_terminal;
    END IF;
    IF EXISTS (SELECT 1 FROM parada_transporte WHERE codigo_terminal = v_codigo)
       AND NOT EXISTS (SELECT 1 FROM esta_en WHERE codigo_terminal = v_codigo) THEN
        RAISE EXCEPTION 'RR-32: la parada % debe estar en un tramo.', v_codigo
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_parada_transporte_con_tramo ante cambios en parada_transporte.
 * @spec SDD-MR-02
 * @event INSERT OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_parada_transporte_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_parada_transporte_con_tramo
    AFTER INSERT OR UPDATE OF codigo_terminal ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_tramo();

/**
 * @brief Ejecuta tf_parada_transporte_con_tramo ante cambios en esta_en.
 * @spec SDD-MR-02
 * @event DELETE OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_parada_transporte_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_esta_en_con_tramo
    AFTER DELETE OR UPDATE OF codigo_terminal ON esta_en
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_tramo();

-- RR-33
-- ------------------------------------------------------------
/**
 * @brief Parada transporte con horario.
 * @spec SDD-MR-02
 * @restriction RR-33
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: parada_transporte, funciona.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-33: la parada % debe tener al menos un horario..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-33
 */
CREATE FUNCTION tf_parada_transporte_con_horario() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_codigo parada_transporte.codigo_terminal%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'parada_transporte' THEN
        v_codigo := NEW.codigo_terminal;
    ELSE
        v_codigo := OLD.codigo_terminal;
    END IF;
    IF EXISTS (SELECT 1 FROM parada_transporte WHERE codigo_terminal = v_codigo)
       AND NOT EXISTS (SELECT 1 FROM funciona WHERE codigo_terminal = v_codigo) THEN
        RAISE EXCEPTION 'RR-33: la parada % debe tener al menos un horario.', v_codigo
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_parada_transporte_con_horario ante cambios en parada_transporte.
 * @spec SDD-MR-02
 * @event INSERT OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_parada_transporte_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_parada_transporte_con_horario
    AFTER INSERT OR UPDATE OF codigo_terminal ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_horario();

/**
 * @brief Ejecuta tf_parada_transporte_con_horario ante cambios en funciona.
 * @spec SDD-MR-02
 * @event DELETE OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_parada_transporte_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_funciona_con_horario
    AFTER DELETE OR UPDATE OF codigo_terminal ON funciona
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_horario();

-- RR-101: se verifica al escribir el horario. La RR permite que uno empiece justo
-- cuando el otro cierra (≤), así que dos horarios se cruzan si cada uno abre antes
-- de que el otro cierre. La fila escrita ya está en la tabla y se excluye por su clave.
-- ------------------------------------------------------------
/**
 * @brief Funciona sin cruce.
 * @spec SDD-MR-02
 * @restriction RR-101
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: funciona.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-101: el horario de % a % del % se cruza con otro de la parada
 * %..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-101
 */
CREATE FUNCTION tf_funciona_sin_cruce() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM funciona f
               WHERE f.codigo_terminal = NEW.codigo_terminal
                 AND f.dia_semana = NEW.dia_semana
                 AND (f.hora_apertura, f.hora_cierre) <> (NEW.hora_apertura, NEW.hora_cierre)
                 AND f.hora_apertura < NEW.hora_cierre
                 AND NEW.hora_apertura < f.hora_cierre) THEN
        RAISE EXCEPTION 'RR-101: el horario de % a % del % se cruza con otro de la parada %.',
            NEW.hora_apertura, NEW.hora_cierre, NEW.dia_semana, NEW.codigo_terminal
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_funciona_sin_cruce ante cambios en funciona.
 * @spec SDD-MR-02
 * @event INSERT OR UPDATE OF dia_semana, hora_apertura, hora_cierre
 * @timing AFTER
 * @granularity FOR EACH ROW
 * @details Se activa en el momento indicado para el evento declarado.
 * @see tf_funciona_sin_cruce
 */
CREATE TRIGGER tg_funciona_sin_cruce
    AFTER INSERT OR UPDATE OF dia_semana, hora_apertura, hora_cierre ON funciona
    FOR EACH ROW EXECUTE FUNCTION tf_funciona_sin_cruce();

-- HU-16.1, criterio 6, y HU-16.3, criterio 3: la parada se registra, o se cambia
-- de tramo, en una vía habilitada. Si la vía se cierra después, la parada se
-- conserva (sección 8 de la spec). Cuando el UPDATE viene de renombrar la vía o el
-- tramo (ON UPDATE CASCADE), el tramo anterior ya no existe: la parada no se movió
-- y no se revisa, para que una vía cerrada se pueda renombrar.
-- ------------------------------------------------------------
/**
 * @brief Esta en via habilitada.
 * @spec SDD-MR-02
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: tramo, via. Distingue eventos mediante TG_OP y versiones
 * OLD/NEW.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation La parada % debe estar en una vía habilitada, y la vía % no lo
 * está..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 */
CREATE FUNCTION tf_esta_en_via_habilitada() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND NOT EXISTS (
        SELECT 1 FROM tramo
        WHERE nombre_estado = OLD.nombre_estado AND nombre_municipio = OLD.nombre_municipio
          AND nombre_via = OLD.nombre_via AND numero_tramo = OLD.numero_tramo) THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM via
                   WHERE nombre_estado = NEW.nombre_estado AND nombre_municipio = NEW.nombre_municipio
                     AND nombre_via = NEW.nombre_via AND estado_via = 'habilitada') THEN
        RAISE EXCEPTION 'La parada % debe estar en una vía habilitada, y la vía % no lo está.',
            NEW.codigo_terminal, NEW.nombre_via
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_esta_en_via_habilitada ante cambios en esta_en.
 * @spec SDD-MR-02
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via, numero_tramo
 * @timing AFTER
 * @granularity FOR EACH ROW
 * @details Se activa en el momento indicado para el evento declarado.
 * @see tf_esta_en_via_habilitada
 */
CREATE TRIGGER tg_esta_en_via_habilitada
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via, numero_tramo ON esta_en
    FOR EACH ROW EXECUTE FUNCTION tf_esta_en_via_habilitada();

-- ==========================================
-- Rutinas de HU-16.1 a HU-16.4 (paradas)
-- ==========================================
-- Solo el administrador las ejecuta (04_seguridad/movilidad-paradas.sql). Cada una
-- empieza por fn_administrador_actual(), de actores-identidades (Valeria), que rechaza
-- una cuenta que no sea de administrador. Las reglas siguen en las restricciones y los
-- triggers de arriba; las rutinas traducen sus rechazos a mensajes que la interfaz
-- puede mostrar, con el mismo código de error y la misma restricción.
--
-- Los horarios llegan como tres listas paralelas: p_dias[i], p_aperturas[i] y
-- p_cierres[i] son el horario i. La ubicación y los horarios son catálogos de
-- patrimonio-hitos (Javier): se insertan si todavía no existen (sección 8 de la spec).
-- nivel_adecuacion lo valida su CHECK (baja, media o alta, 01_tablas).

-- ------------------------------------------
-- HU-16.1: la parada se registra con su equipamiento (criterio 4), su ubicación
-- (criterio 5), su tramo en una vía habilitada (criterio 6) y sus horarios
-- (criterio 2) en la misma operación. RR-31, RR-32 y RR-33 se verifican al confirmar;
-- RR-101 y la vía habilitada, al escribir. Los hitos cercanos (criterio 7) se agregan
-- con sp_agregar_hito_cercano, y las rutas que la usan, desde rutas-gestion.
-- ------------------------------------------------------------
/**
 * @brief Registra la parada y sus asociaciones de ubicación, tramo y horarios.
 * @spec SDD-MR-02
 * @param p_codigo_terminal codigo terminal (VARCHAR).
 * @param p_nombre_parada nombre parada (VARCHAR).
 * @param p_modalidad modalidad (VARCHAR).
 * @param p_tarifa_basica tarifa basica (NUMERIC).
 * @param p_nivel_adecuacion nivel adecuacion (VARCHAR).
 * @param p_estado_parada estado parada (VARCHAR).
 * @param p_frecuencia_paso frecuencia paso (INTEGER).
 * @param p_aforo_maximo aforo maximo (INTEGER).
 * @param p_equipamiento equipamiento (VARCHAR[]).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_elevacion elevacion (NUMERIC).
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_numero_tramo numero tramo (INTEGER).
 * @param p_dias dias (VARCHAR[]).
 * @param p_aperturas aperturas (TIME[]).
 * @param p_cierres cierres (TIME[]).
 * @details Orígenes consultados: cardinality, unnest. Escrituras declaradas: INSERT INTO
 * parada_transporte; INSERT INTO equipamiento_urbano; INSERT INTO ubicacion_geografica;
 * INSERT INTO se_localiza; INSERT INTO esta_en; INSERT INTO horario; INSERT INTO funciona.
 * Delega comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_parameter_value Cada horario tiene día, hora de apertura y hora de
 * cierre..
 * @exception unique_violation Ya existe una parada con el código de terminal %..
 * @exception foreign_key_violation El tramo % de la vía % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_codigo_terminal Valor de codigo terminal utilizado en la operación.
 * param[in] p_nombre_parada Valor de nombre parada utilizado en la operación.
 * param[in] p_modalidad Valor de modalidad utilizado en la operación.
 * param[in] p_tarifa_basica Valor de tarifa basica utilizado en la operación.
 * param[in] p_nivel_adecuacion Valor de nivel adecuacion utilizado en la operación.
 * param[in] p_estado_parada Valor de estado parada utilizado en la operación.
 * param[in] p_frecuencia_paso Valor de frecuencia paso utilizado en la operación.
 * param[in] p_aforo_maximo Valor de aforo maximo utilizado en la operación.
 * param[in] p_equipamiento Valor de equipamiento utilizado en la operación.
 * param[in] p_latitud Valor de latitud utilizado en la operación.
 * param[in] p_longitud Valor de longitud utilizado en la operación.
 * param[in] p_elevacion Valor de elevacion utilizado en la operación.
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_numero_tramo Valor de numero tramo utilizado en la operación.
 * param[in] p_dias Valor de dias utilizado en la operación.
 * param[in] p_aperturas Valor de aperturas utilizado en la operación.
 * param[in] p_cierres Valor de cierres utilizado en la operación.
 * throws 22023: parámetro no válido.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_parada(
    p_codigo_terminal VARCHAR, p_nombre_parada VARCHAR, p_modalidad VARCHAR, p_tarifa_basica NUMERIC,
    p_nivel_adecuacion VARCHAR, p_estado_parada VARCHAR, p_frecuencia_paso INTEGER, p_aforo_maximo INTEGER,
    p_equipamiento VARCHAR[],
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC,
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR, p_numero_tramo INTEGER,
    p_dias VARCHAR[], p_aperturas TIME[], p_cierres TIME[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    IF cardinality(p_dias) IS DISTINCT FROM cardinality(p_aperturas)
       OR cardinality(p_dias) IS DISTINCT FROM cardinality(p_cierres) THEN
        RAISE EXCEPTION 'Cada horario tiene día, hora de apertura y hora de cierre.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    BEGIN
        -- Registrar datos o asociaciones en parada_transporte.
        INSERT INTO parada_transporte (codigo_terminal, nombre_parada, modalidad, tarifa_basica,
                                       nivel_adecuacion, estado_parada, frecuencia_paso, aforo_maximo)
            VALUES (p_codigo_terminal, p_nombre_parada, p_modalidad, p_tarifa_basica,
                    p_nivel_adecuacion, p_estado_parada, p_frecuencia_paso, p_aforo_maximo);
    -- HU-16.1, criterio 1.
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe una parada con el código de terminal %.', p_codigo_terminal
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_parada_transporte';
    END;

    -- Registrar datos o asociaciones en equipamiento_urbano.
    INSERT INTO equipamiento_urbano (codigo_terminal, tipo_equipamiento)
        SELECT DISTINCT p_codigo_terminal, e.tipo
        FROM unnest(p_equipamiento) AS e(tipo);

    -- Registrar datos o asociaciones en ubicacion_geografica.
    INSERT INTO ubicacion_geografica (latitud, longitud, elevacion)
        VALUES (p_latitud, p_longitud, p_elevacion)
        ON CONFLICT DO NOTHING;
    -- Registrar datos o asociaciones en se_localiza.
    INSERT INTO se_localiza (codigo_terminal, latitud, longitud, elevacion)
        VALUES (p_codigo_terminal, p_latitud, p_longitud, p_elevacion);

    BEGIN
        -- Registrar datos o asociaciones en esta_en.
        INSERT INTO esta_en (codigo_terminal, nombre_estado, nombre_municipio, nombre_via, numero_tramo)
            VALUES (p_codigo_terminal, p_nombre_estado, p_nombre_municipio, p_nombre_via, p_numero_tramo);
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'El tramo % de la vía % no existe.', p_numero_tramo, p_nombre_via
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_esta_en_tramo';
    END;

    -- Registrar datos o asociaciones en horario.
    INSERT INTO horario (dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
        ON CONFLICT DO NOTHING;
    -- Registrar datos o asociaciones en funciona.
    INSERT INTO funciona (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT p_codigo_terminal, h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre);
END;
$$;

-- ------------------------------------------
-- HU-16.2, criterio 1: las paradas de una vía con su estado y su tramo. Con la vía en
-- NULL lista todas las paradas; para V16 devuelve además la vía, la tarifa, la
-- frecuencia y el aforo (sección 8 de la spec).
-- ------------------------------------------------------------
/**
 * @brief Consultar paradas.
 * @spec SDD-MR-02
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @return TABLE (codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR,
 * estado_parada VARCHAR, numero_tramo INTEGER, nombre_estado VARCHAR, nombre_municipio
 * VARCHAR, nombre_via VARCHAR, tarifa_basica NUMERIC, frecuencia_paso INTEGER, aforo_maximo
 * INTEGER). Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: parada_transporte, esta_en. Delega comprobaciones o cálculos
 * en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Estado de la vía, o NULL para todas.
 * param[in] p_nombre_municipio Municipio de la vía, o NULL para todas.
 * param[in] p_nombre_via Nombre de la vía, o NULL para todas.
 * return Resultado de tipo TABLE (codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad
 * VARCHAR, estado_parada VARCHAR, numero_tramo INTEGER, nombre_estado VARCHAR,
 * nombre_municipio VARCHAR, nombre_via VARCHAR, tarifa_basica NUMERIC, frecuencia_paso
 * INTEGER, aforo_maximo INTEGER).
 * security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_paradas(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR)
RETURNS TABLE (codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR, estado_parada VARCHAR,
               numero_tramo INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_via VARCHAR,
               tarifa_basica NUMERIC, frecuencia_paso INTEGER, aforo_maximo INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT p.codigo_terminal, p.nombre_parada, p.modalidad, p.estado_parada, e.numero_tramo,
               e.nombre_estado, e.nombre_municipio, e.nombre_via, p.tarifa_basica::NUMERIC,
               p.frecuencia_paso, p.aforo_maximo
        FROM parada_transporte p
        JOIN esta_en e ON e.codigo_terminal = p.codigo_terminal
        WHERE (p_nombre_estado IS NULL OR e.nombre_estado = p_nombre_estado)
          AND (p_nombre_municipio IS NULL OR e.nombre_municipio = p_nombre_municipio)
          AND (p_nombre_via IS NULL OR e.nombre_via = p_nombre_via)
        ORDER BY e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo, p.nombre_parada;
END;
$$;

-- ------------------------------------------
-- Vistas de apoyo de la ficha de una parada: cada lista hija resumida por parada, para
-- unirlas con LEFT JOIN en vez de poner una subconsulta en el SELECT. Sin GRANT: solo
-- las leen las funciones SECURITY DEFINER.
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de parada equipamiento.
 * @spec SDD-MR-02
 * @details Vista convencional. Orígenes expresos: equipamiento_urbano. Agrupa filas por
 * clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_equipamiento AS
SELECT q.codigo_terminal, array_agg(q.tipo_equipamiento ORDER BY q.tipo_equipamiento) AS equipamiento
FROM equipamiento_urbano q
GROUP BY q.codigo_terminal;

-- Los horarios van de lunes a domingo, no en orden alfabético.
/**
 * @brief Expone la relación auxiliar de parada horarios.
 * @spec SDD-MR-02
 * @details Vista convencional. Orígenes expresos: funciona. Agrupa filas por clave. Construye
 * agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_horarios AS
SELECT f.codigo_terminal,
       jsonb_agg(jsonb_build_object('dia', f.dia_semana, 'apertura', f.hora_apertura, 'cierre', f.hora_cierre)
                 ORDER BY array_position(ARRAY['lunes', 'martes', 'miércoles', 'jueves',
                                               'viernes', 'sábado', 'domingo']::VARCHAR[], f.dia_semana),
                          f.hora_apertura) AS horarios
FROM funciona f
GROUP BY f.codigo_terminal;

/**
 * @brief Expone la relación auxiliar de parada hitos cercanos.
 * @spec SDD-MR-02
 * @details Vista convencional. Orígenes expresos: cercana. Agrupa filas por clave. Construye
 * agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_hitos_cercanos AS
SELECT c.codigo_terminal,
       jsonb_agg(jsonb_build_object('estado', c.nombre_estado, 'municipio', c.nombre_municipio,
                                    'parroquia', c.nombre_parroquia, 'hito', c.nombre_hito)
                 ORDER BY c.nombre_hito) AS hitos_cercanos
FROM cercana c
GROUP BY c.codigo_terminal;

/**
 * @brief Expone la relación auxiliar de parada rutas.
 * @spec SDD-MR-02
 * @details Vista convencional. Orígenes expresos: usa. Agrupa filas por clave. Construye
 * agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_parada_rutas AS
SELECT u.codigo_terminal,
       jsonb_agg(jsonb_build_object('estado', u.nombre_estado, 'municipio', u.nombre_municipio,
                                    'ruta', u.nombre_ruta, 'orden', u.orden)
                 ORDER BY u.nombre_ruta) AS rutas
FROM usa u
GROUP BY u.codigo_terminal;

-- ------------------------------------------
-- HU-16.2, criterio 2: todos los datos de una parada, su tramo, los hitos cercanos y
-- las rutas que la usan. Sin filas si la parada no existe.
-- ------------------------------------------------------------
/**
 * @brief Consultar parada.
 * @spec SDD-MR-02
 * @param p_codigo_terminal codigo terminal (VARCHAR).
 * @return TABLE (codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR,
 * tarifa_basica NUMERIC, nivel_adecuacion VARCHAR, estado_parada VARCHAR, frecuencia_paso
 * INTEGER, aforo_maximo INTEGER, equipamiento VARCHAR[], latitud NUMERIC, longitud NUMERIC,
 * elevacion NUMERIC, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_via VARCHAR,
 * numero_tramo INTEGER, horarios JSONB, hitos_cercanos JSONB, rutas JSONB). Resultado según
 * los parámetros de la rutina.
 * @details Orígenes consultados: parada_transporte, se_localiza, esta_en,
 * v_parada_equipamiento, v_parada_horarios, v_parada_hitos_cercanos, v_parada_rutas. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_codigo_terminal Valor de codigo terminal utilizado en la operación.
 * return Resultado de tipo TABLE (codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad
 * VARCHAR, tarifa_basica NUMERIC, nivel_adecuacion VARCHAR, estado_parada VARCHAR,
 * frecuencia_paso INTEGER, aforo_maximo INTEGER, equipamiento VARCHAR[], latitud NUMERIC,
 * longitud NUMERIC, elevacion NUMERIC, nombre_estado VARCHAR, nombre_municipio VARCHAR,
 * nombre_via VARCHAR, numero_tramo INTEGER, horarios JSONB, hitos_cercanos JSONB, rutas
 * JSONB).
 * security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_parada(p_codigo_terminal VARCHAR)
RETURNS TABLE (codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR, tarifa_basica NUMERIC,
               nivel_adecuacion VARCHAR, estado_parada VARCHAR, frecuencia_paso INTEGER, aforo_maximo INTEGER,
               equipamiento VARCHAR[],
               latitud NUMERIC, longitud NUMERIC, elevacion NUMERIC,
               nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER,
               horarios JSONB, hitos_cercanos JSONB, rutas JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT p.codigo_terminal, p.nombre_parada, p.modalidad, p.tarifa_basica::NUMERIC,
               p.nivel_adecuacion, p.estado_parada, p.frecuencia_paso, p.aforo_maximo,
               coalesce(q.equipamiento, '{}'),
               s.latitud::NUMERIC, s.longitud::NUMERIC, s.elevacion::NUMERIC,
               e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo,
               coalesce(f.horarios, '[]'::jsonb), coalesce(c.hitos_cercanos, '[]'::jsonb),
               coalesce(u.rutas, '[]'::jsonb)
        FROM parada_transporte p
        LEFT JOIN se_localiza s ON s.codigo_terminal = p.codigo_terminal
        LEFT JOIN esta_en e ON e.codigo_terminal = p.codigo_terminal
        LEFT JOIN v_parada_equipamiento q ON q.codigo_terminal = p.codigo_terminal
        LEFT JOIN v_parada_horarios f ON f.codigo_terminal = p.codigo_terminal
        LEFT JOIN v_parada_hitos_cercanos c ON c.codigo_terminal = p.codigo_terminal
        LEFT JOIN v_parada_rutas u ON u.codigo_terminal = p.codigo_terminal
        WHERE p.codigo_terminal = p_codigo_terminal;
END;
$$;

-- ------------------------------------------
-- HU-16.3: datos, estado y código (criterios 1 y 2), equipamiento, ubicación, tramo
-- (criterio 3) y horarios. Las listas son completas: lo que falta se quita. El tramo
-- solo se escribe si cambia: si la vía se cerró después, la parada conserva su tramo
-- y sus otros datos se pueden modificar (sección 8 de la spec).
-- ------------------------------------------------------------
/**
 * @brief Modificar parada.
 * @spec SDD-MR-02
 * @restriction RR-101, RR-33
 * @param p_codigo_terminal codigo terminal (VARCHAR).
 * @param p_nuevo_codigo nuevo codigo (VARCHAR).
 * @param p_nombre_parada nombre parada (VARCHAR).
 * @param p_modalidad modalidad (VARCHAR).
 * @param p_tarifa_basica tarifa basica (NUMERIC).
 * @param p_nivel_adecuacion nivel adecuacion (VARCHAR).
 * @param p_estado_parada estado parada (VARCHAR).
 * @param p_frecuencia_paso frecuencia paso (INTEGER).
 * @param p_aforo_maximo aforo maximo (INTEGER).
 * @param p_equipamiento equipamiento (VARCHAR[]).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_elevacion elevacion (NUMERIC).
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_numero_tramo numero tramo (INTEGER).
 * @param p_dias dias (VARCHAR[]).
 * @param p_aperturas aperturas (TIME[]).
 * @param p_cierres cierres (TIME[]).
 * @details Orígenes consultados: cardinality, equipamiento_urbano, unnest, funciona.
 * Escrituras declaradas: UPDATE parada_transporte; DELETE FROM equipamiento_urbano; INSERT
 * INTO equipamiento_urbano; INSERT INTO ubicacion_geografica; UPDATE se_localiza; UPDATE
 * esta_en; INSERT INTO horario; DELETE FROM funciona; INSERT INTO funciona. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_parameter_value Cada horario tiene día, hora de apertura y hora de
 * cierre..
 * @exception unique_violation Ya existe una parada con el código de terminal %..
 * @exception no_data_found La parada % no existe..
 * @exception foreign_key_violation El tramo % de la vía % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_codigo_terminal Valor de codigo terminal utilizado en la operación.
 * param[in] p_nuevo_codigo Valor de nuevo codigo utilizado en la operación.
 * param[in] p_nombre_parada Valor de nombre parada utilizado en la operación.
 * param[in] p_modalidad Valor de modalidad utilizado en la operación.
 * param[in] p_tarifa_basica Valor de tarifa basica utilizado en la operación.
 * param[in] p_nivel_adecuacion Valor de nivel adecuacion utilizado en la operación.
 * param[in] p_estado_parada Valor de estado parada utilizado en la operación.
 * param[in] p_frecuencia_paso Valor de frecuencia paso utilizado en la operación.
 * param[in] p_aforo_maximo Valor de aforo maximo utilizado en la operación.
 * param[in] p_equipamiento Valor de equipamiento utilizado en la operación.
 * param[in] p_latitud Valor de latitud utilizado en la operación.
 * param[in] p_longitud Valor de longitud utilizado en la operación.
 * param[in] p_elevacion Valor de elevacion utilizado en la operación.
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_numero_tramo Valor de numero tramo utilizado en la operación.
 * param[in] p_dias Valor de dias utilizado en la operación.
 * param[in] p_aperturas Valor de aperturas utilizado en la operación.
 * param[in] p_cierres Valor de cierres utilizado en la operación.
 * throws 22023: parámetro no válido.
 * throws P0002: registro inexistente.
 * rr RR-101, RR-33
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_parada(
    p_codigo_terminal VARCHAR, p_nuevo_codigo VARCHAR,
    p_nombre_parada VARCHAR, p_modalidad VARCHAR, p_tarifa_basica NUMERIC,
    p_nivel_adecuacion VARCHAR, p_estado_parada VARCHAR, p_frecuencia_paso INTEGER, p_aforo_maximo INTEGER,
    p_equipamiento VARCHAR[],
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC,
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR, p_numero_tramo INTEGER,
    p_dias VARCHAR[], p_aperturas TIME[], p_cierres TIME[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    IF cardinality(p_dias) IS DISTINCT FROM cardinality(p_aperturas)
       OR cardinality(p_dias) IS DISTINCT FROM cardinality(p_cierres) THEN
        RAISE EXCEPTION 'Cada horario tiene día, hora de apertura y hora de cierre.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Un código nuevo pasa a los datos de la parada y a sus rutas (ON UPDATE CASCADE).
    BEGIN
        -- Actualizar parada_transporte dentro de la transacción.
        UPDATE parada_transporte
        SET codigo_terminal = p_nuevo_codigo, nombre_parada = p_nombre_parada, modalidad = p_modalidad,
            tarifa_basica = p_tarifa_basica, nivel_adecuacion = p_nivel_adecuacion,
            estado_parada = p_estado_parada, frecuencia_paso = p_frecuencia_paso, aforo_maximo = p_aforo_maximo
        WHERE codigo_terminal = p_codigo_terminal;
    -- HU-16.3, criterio 2.
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe una parada con el código de terminal %.', p_nuevo_codigo
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_parada_transporte';
    END;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La parada % no existe.', p_codigo_terminal
            USING ERRCODE = 'no_data_found';
    END IF;

    -- Retirar de equipamiento_urbano las asociaciones o registros indicados.
    DELETE FROM equipamiento_urbano q
    WHERE q.codigo_terminal = p_nuevo_codigo
      AND NOT (q.tipo_equipamiento = ANY (coalesce(p_equipamiento, ARRAY[]::VARCHAR[])));
    -- Registrar datos o asociaciones en equipamiento_urbano.
    INSERT INTO equipamiento_urbano (codigo_terminal, tipo_equipamiento)
        SELECT DISTINCT p_nuevo_codigo, e.tipo
        FROM unnest(p_equipamiento) AS e(tipo)
        ON CONFLICT DO NOTHING;

    -- Registrar datos o asociaciones en ubicacion_geografica.
    INSERT INTO ubicacion_geografica (latitud, longitud, elevacion)
        VALUES (p_latitud, p_longitud, p_elevacion)
        ON CONFLICT DO NOTHING;
    UPDATE se_localiza s
    SET latitud = p_latitud, longitud = p_longitud, elevacion = p_elevacion
    WHERE s.codigo_terminal = p_nuevo_codigo
      AND (s.latitud, s.longitud, s.elevacion) IS DISTINCT FROM (p_latitud, p_longitud, p_elevacion);

    BEGIN
        UPDATE esta_en e
        SET nombre_estado = p_nombre_estado, nombre_municipio = p_nombre_municipio,
            nombre_via = p_nombre_via, numero_tramo = p_numero_tramo
        WHERE e.codigo_terminal = p_nuevo_codigo
          AND (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)
              IS DISTINCT FROM (p_nombre_estado, p_nombre_municipio, p_nombre_via, p_numero_tramo);
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'El tramo % de la vía % no existe.', p_numero_tramo, p_nombre_via
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_esta_en_tramo';
    END;

    -- Primero se quitan los horarios que ya no están, para que RR-101 compare los nuevos
    -- solo con los que se conservan. RR-33 se verifica al confirmar.
    -- Registrar datos o asociaciones en horario.
    INSERT INTO horario (dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
        ON CONFLICT DO NOTHING;
    -- Retirar de funciona las asociaciones o registros indicados.
    DELETE FROM funciona f
    WHERE f.codigo_terminal = p_nuevo_codigo
      AND NOT EXISTS (SELECT 1 FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
                      WHERE h.dia = f.dia_semana AND h.apertura = f.hora_apertura AND h.cierre = f.hora_cierre);
    -- Registrar datos o asociaciones en funciona.
    INSERT INTO funciona (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT p_nuevo_codigo, h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
        ON CONFLICT DO NOTHING;
END;
$$;

-- ------------------------------------------
-- HU-16.1, criterio 7, y HU-16.3, criterio 4: asociar un hito cercano a la parada.
-- ------------------------------------------------------------
/**
 * @brief Agregar hito cercano.
 * @spec SDD-MR-02
 * @param p_codigo_terminal codigo terminal (VARCHAR).
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_parroquia nombre parroquia (VARCHAR).
 * @param p_nombre_hito nombre hito (VARCHAR).
 * @details Escrituras declaradas: INSERT INTO cercana. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception unique_violation El hito % ya es cercano a la parada %..
 * @exception foreign_key_violation La parada % o el hito % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_codigo_terminal Valor de codigo terminal utilizado en la operación.
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_parroquia Valor de nombre parroquia utilizado en la operación.
 * param[in] p_nombre_hito Valor de nombre hito utilizado en la operación.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_agregar_hito_cercano(
    p_codigo_terminal VARCHAR, p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR,
    p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Registrar datos o asociaciones en cercana.
    INSERT INTO cercana (codigo_terminal, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        VALUES (p_codigo_terminal, p_nombre_estado, p_nombre_municipio, p_nombre_parroquia, p_nombre_hito);
EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'El hito % ya es cercano a la parada %.', p_nombre_hito, p_codigo_terminal
        USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_cercana';
WHEN foreign_key_violation THEN
    RAISE EXCEPTION 'La parada % o el hito % no existe.', p_codigo_terminal, p_nombre_hito
        USING ERRCODE = 'foreign_key_violation';
END;
$$;

-- ------------------------------------------
-- HU-16.3, criterio 4: quitar un hito cercano.
-- ------------------------------------------------------------
/**
 * @brief Quitar hito cercano.
 * @spec SDD-MR-02
 * @param p_codigo_terminal codigo terminal (VARCHAR).
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_parroquia nombre parroquia (VARCHAR).
 * @param p_nombre_hito nombre hito (VARCHAR).
 * @details Orígenes consultados: cercana. Escrituras declaradas: DELETE FROM cercana. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found El hito % no es cercano a la parada %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_codigo_terminal Valor de codigo terminal utilizado en la operación.
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_parroquia Valor de nombre parroquia utilizado en la operación.
 * param[in] p_nombre_hito Valor de nombre hito utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_quitar_hito_cercano(
    p_codigo_terminal VARCHAR, p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR,
    p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de cercana las asociaciones o registros indicados.
    DELETE FROM cercana
    WHERE codigo_terminal = p_codigo_terminal AND nombre_estado = p_nombre_estado
      AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia
      AND nombre_hito = p_nombre_hito;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El hito % no es cercano a la parada %.', p_nombre_hito, p_codigo_terminal
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- ------------------------------------------
-- HU-16.4: la parada se elimina con sus datos (criterio 1), salvo que forme parte de
-- una ruta (criterio 2): lo rechaza fk_usa_parada_transporte (ON DELETE RESTRICT).
-- ------------------------------------------------------------
/**
 * @brief Eliminar parada.
 * @spec SDD-MR-02
 * @param p_codigo_terminal codigo terminal (VARCHAR).
 * @details Orígenes consultados: parada_transporte. Escrituras declaradas: DELETE FROM
 * parada_transporte. Delega comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found La parada % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_codigo_terminal Valor de codigo terminal utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_eliminar_parada(p_codigo_terminal VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de parada_transporte las asociaciones o registros indicados.
    DELETE FROM parada_transporte WHERE codigo_terminal = p_codigo_terminal;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La parada % no existe.', p_codigo_terminal
            USING ERRCODE = 'no_data_found';
    END IF;
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'La parada % no se elimina porque forma parte de una ruta.', p_codigo_terminal
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;
