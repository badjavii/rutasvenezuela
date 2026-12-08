-- ============================================================
/**
 * @file database/03_reglas/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Implementa las restricciones relacionales y las operaciones
 * administrativas de las paradas de transporte, su equipamiento,
 * ubicación, horarios y asociaciones patrimoniales.
 * @spec SDD-MR-02
 *
 * @restriction RR-31, RR-32, RR-33, RR-101
 *
 * @views
 * 1. v_parada_equipamiento
 * 2. v_parada_horarios
 * 3. v_parada_hitos_cercanos
 * 4. v_parada_rutas
 *
 * @functions
 * 1. tf_parada_transporte_con_ubicacion
 * 2. tf_parada_transporte_con_tramo
 * 3. tf_parada_transporte_con_horario
 * 4. tf_funciona_sin_cruce
 * 5. tf_esta_en_via_habilitada
 * 6. fn_consultar_paradas
 * 7. fn_consultar_parada
 *
 * @procedures
 * 1. sp_registrar_parada
 * 2. sp_modificar_parada
 * 3. sp_agregar_hito_cercano
 * 4. sp_quitar_hito_cercano
 * 5. sp_eliminar_parada
 *
 * @triggers
 * 1. tg_parada_transporte_con_ubicacion
 * 2. tg_se_localiza_con_ubicacion
 * 3. tg_parada_transporte_con_tramo
 * 4. tg_esta_en_con_tramo
 * 5. tg_parada_transporte_con_horario
 * 6. tg_funciona_con_horario
 * 7. tg_funciona_sin_cruce
 * 8. tg_esta_en_via_habilitada
 *
 * @pre Las relaciones, claves foráneas y funciones de identidad
 * correspondientes a movilidad, territorio y patrimonio deben existir.
 *
 * @note Implementa las operaciones correspondientes a HU-16.1,
 * HU-16.2, HU-16.3 y HU-16.4.
 *
 * RR-31, RR-32 y RR-33 se comprueban mediante constraint triggers
 * diferidos, permitiendo registrar la parada y sus asociaciones
 * mediante sentencias independientes de una misma transacción.
 *
 * RR-101 y la habilitación de la vía se comprueban mediante
 * triggers AFTER no diferibles.
 *
 * Los catálogos ubicacion_geografica y horario se comparten con
 * otras capacidades del sistema.
 *
 * @security Las operaciones administrativas comprueban la identidad
 * mediante fn_administrador_actual(). Los privilegios de ejecución
 * se establecen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions para
 * los objetos compartidos y de extensiones.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog
 * y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles
 * de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- Qué hace: Revisa que toda parada tenga su ubicación (RR-31).
/**
 * @brief Comprueba que cada parada de transporte existente tenga
 * una ubicación geográfica asociada.
 * @restriction RR-31
 *
 * @details Obtiene el código de terminal mediante NEW cuando el
 * evento proviene de parada_transporte y mediante OLD cuando
 * proviene de se_localiza.
 *
 * Si la parada continúa existiendo, comprueba que posea una
 * asociación en se_localiza.
 *
 * Si la parada fue eliminada, no exige la conservación de su
 * ubicación, puesto que sus asociaciones dependientes pueden
 * eliminarse mediante las acciones referenciales correspondientes.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si la parada existe y no
 * tiene una ubicación geográfica asociada.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see tg_parada_transporte_con_ubicacion
 * @see tg_se_localiza_con_ubicacion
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

-- Qué hace: Al insertar o modificar en parada_transporte: revisa que toda parada tenga su ubicación (RR-31); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación obligatoria de la parada
 * de transporte en se_localiza.
 * @restriction RR-31
 *
 * @event INSERT OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar la parada y asociar su ubicación
 * geográfica mediante sentencias independientes de una misma
 * transacción.
 *
 * La comprobación se realiza al confirmar la transacción, salvo
 * evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_parada_transporte_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_parada_transporte_con_ubicacion
    AFTER INSERT OR UPDATE OF codigo_terminal ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_ubicacion();

-- Qué hace: Al borrar o modificar en se_localiza: revisa que toda parada tenga su ubicación (RR-31); se comprueba al COMMIT.
/**
 * @brief Revalida la ubicación obligatoria al retirar o modificar
 * una asociación en se_localiza.
 * @restriction RR-31
 *
 * @event DELETE OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la parada anteriormente asociada
 * conserve una ubicación geográfica, siempre que continúe
 * existiendo al evaluar la restricción.
 *
 * @see tf_parada_transporte_con_ubicacion
 */
CREATE CONSTRAINT TRIGGER tg_se_localiza_con_ubicacion
    AFTER DELETE OR UPDATE OF codigo_terminal ON se_localiza
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_ubicacion();

-- Qué hace: Revisa que toda parada esté en un tramo de una vía (RR-32).
/**
 * @brief Comprueba que cada parada de transporte existente
 * se encuentre asociada a un tramo de la infraestructura vial.
 * @restriction RR-32
 *
 * @details Obtiene el código de terminal mediante NEW cuando
 * el evento proviene de parada_transporte y mediante OLD
 * cuando proviene de esta_en.
 *
 * Si la parada continúa existiendo, exige la existencia de
 * una asociación correspondiente en esta_en.
 *
 * Las claves foráneas complementan esta comprobación,
 * garantizando que el tramo asociado exista.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si la parada existe y
 * no se encuentra asociada a un tramo.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see tg_parada_transporte_con_tramo
 * @see tg_esta_en_con_tramo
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

-- Qué hace: Al insertar o modificar en parada_transporte: revisa que toda parada esté en un tramo de una vía (RR-32); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación obligatoria de la parada
 * de transporte en esta_en.
 * @restriction RR-32
 *
 * @event INSERT OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar la parada antes de incorporar
 * su asociación con un tramo dentro de la misma transacción.
 *
 * @see tf_parada_transporte_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_parada_transporte_con_tramo
    AFTER INSERT OR UPDATE OF codigo_terminal ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_tramo();

-- Qué hace: Al borrar o modificar en esta_en: revisa que toda parada esté en un tramo de una vía (RR-32); se comprueba al COMMIT.
/**
 * @brief Revalida la asociación obligatoria de la parada
 * con un tramo al modificar esta_en.
 * @restriction RR-32
 *
 * @event DELETE OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la parada anteriormente asociada
 * conserve su participación en esta_en, siempre que continúe
 * existiendo al evaluar la restricción.
 *
 * @see tf_parada_transporte_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_esta_en_con_tramo
    AFTER DELETE OR UPDATE OF codigo_terminal ON esta_en
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_tramo();

-- Qué hace: Revisa que toda parada tenga al menos un horario (RR-33).
/**
 * @brief Comprueba que cada parada de transporte existente
 * tenga al menos un horario de funcionamiento.
 * @restriction RR-33
 *
 * @details Obtiene el código de terminal mediante NEW cuando
 * el evento proviene de parada_transporte y mediante OLD
 * cuando proviene de funciona.
 *
 * Si la parada continúa existiendo, comprueba que posea al
 * menos una asociación en funciona.
 *
 * La comprobación diferida permite sustituir los horarios
 * dentro de una misma transacción, aunque temporalmente la
 * parada no tenga intervalos asociados.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si la parada existe y
 * no tiene horarios de funcionamiento asociados.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see tg_parada_transporte_con_horario
 * @see tg_funciona_con_horario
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

-- Qué hace: Al insertar o modificar en parada_transporte: revisa que toda parada tenga al menos un horario (RR-33); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación mínima de la parada
 * de transporte en funciona.
 * @restriction RR-33
 *
 * @event INSERT OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar la parada y sus horarios mediante
 * sentencias independientes de una misma transacción.
 *
 * @see tf_parada_transporte_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_parada_transporte_con_horario
    AFTER INSERT OR UPDATE OF codigo_terminal ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_horario();

-- Qué hace: Al borrar o modificar en funciona: revisa que toda parada tenga al menos un horario (RR-33); se comprueba al COMMIT.
/**
 * @brief Revalida la disponibilidad mínima de la parada
 * al retirar o modificar sus horarios.
 * @restriction RR-33
 *
 * @event DELETE OR UPDATE OF codigo_terminal
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la parada anteriormente asociada
 * conserve al menos un horario de funcionamiento al evaluar
 * la restricción.
 *
 * @see tf_parada_transporte_con_horario
 */
CREATE CONSTRAINT TRIGGER tg_funciona_con_horario
    AFTER DELETE OR UPDATE OF codigo_terminal ON funciona
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_parada_transporte_con_horario();

-- Qué hace: Impide que una parada tenga dos horarios que se crucen el mismo día (RR-101).
/**
 * @brief Rechaza intervalos de funcionamiento solapados
 * para una misma parada y día de la semana.
 * @restriction RR-101
 *
 * @details Consulta los horarios existentes en funciona para
 * la parada y el día correspondientes a NEW.
 *
 * Excluye el intervalo que posee las mismas horas de apertura
 * y cierre que el registro que activó el trigger.
 *
 * Dos intervalos se consideran solapados cuando la apertura
 * de cada uno es anterior al cierre del otro.
 *
 * Las comparaciones estrictas permiten intervalos consecutivos
 * cuya hora de cierre coincida con la apertura del siguiente.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si existe otro intervalo
 * solapado para la misma parada y día.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note La comprobación consulta los intervalos visibles para
 * la transacción. No adquiere explícitamente un bloqueo común
 * sobre la fila de parada_transporte.
 *
 * @see tg_funciona_sin_cruce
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

-- Qué hace: Al insertar o modificar en funciona: impide que una parada tenga dos horarios que se crucen el mismo día (RR-101).
/**
 * @brief Comprueba la ausencia de solapamientos al registrar
 * o modificar los intervalos de funcionamiento de una parada.
 * @restriction RR-101
 *
 * @event INSERT OR UPDATE OF dia_semana, hora_apertura, hora_cierre
 * @timing AFTER
 * @granularity FOR EACH ROW
 *
 * @details Ejecuta la comprobación al escribir los horarios,
 * sin diferirla hasta COMMIT.
 *
 * @note A diferencia de los constraint triggers de participación
 * mínima, esta comprobación no permite conservar temporalmente
 * intervalos solapados entre sentencias.
 *
 * @see tf_funciona_sin_cruce
 */
CREATE TRIGGER tg_funciona_sin_cruce
    AFTER INSERT OR UPDATE OF dia_semana, hora_apertura, hora_cierre ON funciona
    FOR EACH ROW EXECUTE FUNCTION tf_funciona_sin_cruce();

-- Qué hace: Impide poner o mover una parada a una vía cerrada por mantenimiento.
/**
 * @brief Comprueba que una parada nueva o trasladada se encuentre
 * en un tramo perteneciente a una vía habilitada.
 *
 * @details En operaciones UPDATE comprueba primero si todavía
 * existe el tramo identificado mediante OLD.
 *
 * Si el tramo anterior ya no existe, finaliza sin comprobar
 * nuevamente la habilitación de la vía. Este comportamiento
 * contempla las modificaciones de claves propagadas mediante
 * ON UPDATE CASCADE.
 *
 * En los demás casos, comprueba que la vía correspondiente
 * a NEW posea el estado habilitada.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si la vía de destino no
 * se encuentra habilitada.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.1, criterio 6, y HU-16.3, criterio 3.
 *
 * El cierre posterior de una vía no elimina las paradas existentes.
 * Las modificaciones de las claves de una vía cerrada tampoco
 * deben interpretarse necesariamente como un traslado de la parada.
 *
 * @see tg_esta_en_via_habilitada
 */
CREATE FUNCTION tf_esta_en_via_habilitada() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Permite las modificaciones de claves propagadas desde el tramo.
    IF TG_OP = 'UPDATE' AND NOT EXISTS (
        SELECT 1 FROM tramo
        WHERE nombre_estado = OLD.nombre_estado AND nombre_municipio = OLD.nombre_municipio
          AND nombre_via = OLD.nombre_via AND numero_tramo = OLD.numero_tramo) THEN
        RETURN NULL;
    END IF;

    -- Comprueba la habilitación de la vía correspondiente al nuevo tramo.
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

-- Qué hace: Al insertar o modificar en esta_en: impide poner o mover una parada a una vía cerrada por mantenimiento.
/**
 * @brief Comprueba la habilitación de la vía al registrar
 * o modificar el tramo asociado a una parada.
 *
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio,
 * nombre_via, numero_tramo
 * @timing AFTER
 * @granularity FOR EACH ROW
 *
 * @details Comprueba las nuevas asociaciones en esta_en
 * durante la sentencia que las registra o modifica.
 *
 * @note No se activa directamente al modificar estado_via.
 * Por tanto, el cierre posterior de una vía no elimina
 * ni invalida automáticamente sus paradas existentes.
 *
 * @see tf_esta_en_via_habilitada
 */
CREATE TRIGGER tg_esta_en_via_habilitada
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via, numero_tramo ON esta_en
    FOR EACH ROW EXECUTE FUNCTION tf_esta_en_via_habilitada();

-- Qué hace: Registra una parada con su equipamiento, ubicación, tramo y horarios (RR-31 a RR-33).
/**
 * @brief Registra una parada de transporte junto con su equipamiento,
 * ubicación geográfica, tramo y horarios de funcionamiento.
 * @restriction RR-31, RR-32, RR-33, RR-101
 *
 * @param p_codigo_terminal Código identificador de la parada (VARCHAR).
 * @param p_nombre_parada Denominación de la parada (VARCHAR).
 * @param p_modalidad Modalidad de transporte ofrecida (VARCHAR).
 * @param p_tarifa_basica Tarifa básica del servicio (NUMERIC).
 * @param p_nivel_adecuacion Nivel de adecuación de la parada (VARCHAR).
 * Admite los valores establecidos por su restricción CHECK:
 * baja, media o alta.
 *
 * @param p_estado_parada Estado operativo de la parada (VARCHAR).
 * @param p_frecuencia_paso Frecuencia de paso del transporte (INTEGER).
 * @param p_aforo_maximo Capacidad máxima de la parada (INTEGER).
 * @param p_equipamiento Arreglo de tipos de equipamiento urbano
 * disponibles en la parada (VARCHAR[]).
 *
 * @param p_latitud Latitud de la ubicación geográfica (NUMERIC).
 * @param p_longitud Longitud de la ubicación geográfica (NUMERIC).
 * @param p_elevacion Elevación de la ubicación geográfica (NUMERIC).
 *
 * @param p_nombre_estado Estado al que pertenece el tramo (VARCHAR).
 * @param p_nombre_municipio Municipio del tramo (VARCHAR).
 * @param p_nombre_via Nombre de la vía correspondiente (VARCHAR).
 * @param p_numero_tramo Número identificador del tramo (INTEGER).
 *
 * @param p_dias Arreglo de días de funcionamiento (VARCHAR[]).
 * @param p_aperturas Arreglo de horas de apertura (TIME[]).
 * @param p_cierres Arreglo de horas de cierre (TIME[]).
 *
 * Las tres listas de horarios deben tener la misma cardinalidad.
 * Los elementos de una misma posición constituyen un intervalo.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El tramo indicado debe existir y pertenecer a una vía habilitada.
 *
 * @details La operación comprende las siguientes etapas:
 *
 * 1. Comprueba la identidad administrativa y la cardinalidad
 *    de los arreglos de horarios.
 *
 * 2. Registra los atributos principales de la parada en
 *    parada_transporte.
 *
 * 3. Registra los tipos de equipamiento urbano, eliminando
 *    duplicados de la entrada mediante SELECT DISTINCT.
 *
 * 4. Incorpora la ubicación al catálogo ubicacion_geografica
 *    si todavía no existe y establece la asociación en se_localiza.
 *
 * 5. Asocia la parada con el tramo indicado mediante esta_en.
 *
 * 6. Incorpora los intervalos al catálogo horario y establece
 *    sus asociaciones de funcionamiento en funciona.
 *
 * Los catálogos compartidos se reutilizan mediante
 * ON CONFLICT DO NOTHING.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, la parada queda registrada con su ubicación,
 * tramo y horarios obligatorios.
 *
 * @exception invalid_parameter_value (22023) Si los arreglos
 * de horarios poseen cardinalidades diferentes.
 *
 * @exception unique_violation (23505) Si el código de terminal
 * ya identifica otra parada.
 *
 * @exception foreign_key_violation (23503) Si el tramo indicado
 * no existe.
 *
 * @exception check_violation (23514) Si la vía no está habilitada,
 * existen horarios solapados o se incumplen otras restricciones
 * declarativas o diferidas.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.1. Los hitos cercanos se incorporan
 * mediante sp_agregar_hito_cercano(). Las asociaciones con rutas
 * turísticas se administran desde la capacidad rutas-gestion.
 *
 * Todas las escrituras participan en la transacción del llamador.
 *
 * @see fn_administrador_actual
 * @see sp_agregar_hito_cercano
 * @see tf_funciona_sin_cruce
 * @see tf_esta_en_via_habilitada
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
    PERFORM fn_administrador_actual();

    -- Cada posición de los tres arreglos representa un mismo intervalo.
    IF cardinality(p_dias) IS DISTINCT FROM cardinality(p_aperturas)
       OR cardinality(p_dias) IS DISTINCT FROM cardinality(p_cierres) THEN
        RAISE EXCEPTION 'Cada horario tiene día, hora de apertura y hora de cierre.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    BEGIN
        INSERT INTO parada_transporte (codigo_terminal, nombre_parada, modalidad, tarifa_basica,
                                       nivel_adecuacion, estado_parada, frecuencia_paso, aforo_maximo)
            VALUES (p_codigo_terminal, p_nombre_parada, p_modalidad, p_tarifa_basica,
                    p_nivel_adecuacion, p_estado_parada, p_frecuencia_paso, p_aforo_maximo);
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe una parada con el código de terminal %.', p_codigo_terminal
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_parada_transporte';
    END;

    -- Registra los tipos de equipamiento sin repetir valores de entrada.
    INSERT INTO equipamiento_urbano (codigo_terminal, tipo_equipamiento)
        SELECT DISTINCT p_codigo_terminal, e.tipo
        FROM unnest(p_equipamiento) AS e(tipo);

    -- RR-31: reutiliza la ubicación del catálogo y establece su asociación.
    INSERT INTO ubicacion_geografica (latitud, longitud, elevacion)
        VALUES (p_latitud, p_longitud, p_elevacion)
        ON CONFLICT DO NOTHING;
    INSERT INTO se_localiza (codigo_terminal, latitud, longitud, elevacion)
        VALUES (p_codigo_terminal, p_latitud, p_longitud, p_elevacion);

    -- RR-32: establece la asociación obligatoria con el tramo.
    BEGIN
        INSERT INTO esta_en (codigo_terminal, nombre_estado, nombre_municipio, nombre_via, numero_tramo)
            VALUES (p_codigo_terminal, p_nombre_estado, p_nombre_municipio, p_nombre_via, p_numero_tramo);
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'El tramo % de la vía % no existe.', p_numero_tramo, p_nombre_via
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_esta_en_tramo';
    END;

    -- Incorpora al catálogo los intervalos que todavía no existen.
    INSERT INTO horario (dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
        ON CONFLICT DO NOTHING;

    -- RR-33 y RR-101: establece los horarios de funcionamiento.
    INSERT INTO funciona (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT p_codigo_terminal, h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre);
END;
$$;

-- Qué hace: Lista las paradas con filtros por territorio y vía (V16).
/**
 * @brief Consulta las paradas de transporte registradas,
 * aplicando filtros territoriales y de infraestructura vial.
 *
 * @param p_nombre_estado Estado de la vía (VARCHAR).
 * NULL omite el filtro por estado.
 *
 * @param p_nombre_municipio Municipio de la vía (VARCHAR).
 * NULL omite el filtro por municipio.
 *
 * @param p_nombre_via Nombre de la vía (VARCHAR).
 * NULL omite el filtro por vía.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - codigo_terminal: Identificador de la parada.
 * - nombre_parada: Denominación de la parada.
 * - modalidad: Modalidad de transporte.
 * - estado_parada: Estado operativo de la parada.
 * - numero_tramo: Número del tramo asociado.
 * - nombre_estado: Estado al que pertenece la vía.
 * - nombre_municipio: Municipio al que pertenece la vía.
 * - nombre_via: Denominación de la vía.
 * - tarifa_basica: Tarifa básica del servicio.
 * - frecuencia_paso: Frecuencia registrada del transporte.
 * - aforo_maximo: Capacidad máxima de la parada.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Une parada_transporte y esta_en mediante codigo_terminal.
 * Aplica cada filtro de manera independiente cuando su parámetro
 * correspondiente no es NULL.
 *
 * Ordena los resultados por estado, municipio, vía, número de
 * tramo y nombre de la parada.
 *
 * Si ninguna parada satisface los filtros, devuelve un
 * conjunto vacío.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.2, criterio 1, y proporciona el contrato
 * de lectura utilizado por V16.
 *
 * @see fn_administrador_actual
 * @see fn_consultar_parada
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

/**
 * @brief Agrupa los tipos de equipamiento urbano de cada parada
 * de transporte.
 *
 * @details Agrupa equipamiento_urbano mediante codigo_terminal
 * y construye un arreglo ordenado de tipos de equipamiento.
 *
 * La agregación previa permite incorporar el equipamiento
 * mediante LEFT JOIN sin multiplicar las filas de otras
 * asociaciones de la parada.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_parada
 */
CREATE VIEW v_parada_equipamiento AS
SELECT q.codigo_terminal, array_agg(q.tipo_equipamiento ORDER BY q.tipo_equipamiento) AS equipamiento
FROM equipamiento_urbano q
GROUP BY q.codigo_terminal;

/**
 * @brief Agrupa los horarios de funcionamiento de cada parada.
 *
 * @details Agrupa funciona mediante codigo_terminal y construye
 * un arreglo JSONB de objetos con las siguientes propiedades:
 *
 * - dia: Día de la semana.
 * - apertura: Hora de apertura.
 * - cierre: Hora de cierre.
 *
 * Utiliza array_position() para ordenar los días desde lunes
 * hasta domingo, en lugar de aplicar un orden alfabético.
 *
 * Los intervalos de un mismo día se ordenan por hora de apertura.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_parada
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
 * @brief Agrupa los hitos patrimoniales asociados como cercanos
 * a cada parada de transporte.
 *
 * @details Consulta cercana y construye un arreglo JSONB
 * de objetos con las siguientes propiedades:
 *
 * - estado: Estado al que pertenece el hito.
 * - municipio: Municipio al que pertenece el hito.
 * - parroquia: Parroquia a la que pertenece el hito.
 * - hito: Nombre del hito patrimonial.
 *
 * Agrupa los registros mediante codigo_terminal y ordena
 * los elementos por nombre del hito.
 *
 * @note Recupera las asociaciones de cercanía registradas.
 * No calcula automáticamente distancias geográficas.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_parada
 * @see sp_agregar_hito_cercano
 */
CREATE VIEW v_parada_hitos_cercanos AS
SELECT c.codigo_terminal,
       jsonb_agg(jsonb_build_object('estado', c.nombre_estado, 'municipio', c.nombre_municipio,
                                    'parroquia', c.nombre_parroquia, 'hito', c.nombre_hito)
                 ORDER BY c.nombre_hito) AS hitos_cercanos
FROM cercana c
GROUP BY c.codigo_terminal;

/**
 * @brief Agrupa las rutas turísticas que utilizan cada parada
 * de transporte.
 *
 * @details Consulta usa y construye un arreglo JSONB de objetos
 * con las siguientes propiedades:
 *
 * - estado: Estado de origen de la ruta.
 * - municipio: Municipio de origen de la ruta.
 * - ruta: Nombre de la ruta turística.
 * - orden: Posición de la parada dentro de la secuencia.
 *
 * Agrupa los registros mediante codigo_terminal y ordena
 * los elementos por nombre de la ruta.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_parada
 */
CREATE VIEW v_parada_rutas AS
SELECT u.codigo_terminal,
       jsonb_agg(jsonb_build_object('estado', u.nombre_estado, 'municipio', u.nombre_municipio,
                                    'ruta', u.nombre_ruta, 'orden', u.orden)
                 ORDER BY u.nombre_ruta) AS rutas
FROM usa u
GROUP BY u.codigo_terminal;

-- Qué hace: Devuelve todos los datos de una parada para editarla.
/**
 * @brief Consulta la información administrativa completa
 * de una parada de transporte.
 *
 * @param p_codigo_terminal Código identificador de la parada
 * que se desea consultar (VARCHAR).
 *
 * @return TABLE con los siguientes grupos de atributos:
 *
 * - Identidad: codigo_terminal y nombre_parada.
 * - Servicio: modalidad, tarifa_basica, nivel_adecuacion,
 *   estado_parada, frecuencia_paso y aforo_maximo.
 * - Equipamiento: arreglo de tipos de equipamiento urbano.
 * - Ubicación: latitud, longitud y elevacion.
 * - Tramo: nombre_estado, nombre_municipio, nombre_via
 *   y numero_tramo.
 * - Horarios: arreglo JSONB de intervalos de funcionamiento.
 * - Hitos cercanos: arreglo JSONB de claves patrimoniales.
 * - Rutas: arreglo JSONB de rutas que utilizan la parada.
 *
 * Si el código indicado no corresponde a una parada existente,
 * devuelve un conjunto vacío.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera los atributos de parada_transporte e
 * incorpora su ubicación y tramo mediante LEFT JOIN.
 *
 * Las vistas auxiliares agregan previamente el equipamiento,
 * horarios, hitos cercanos y rutas para evitar la multiplicación
 * de registros entre las distintas asociaciones.
 *
 * Utiliza COALESCE para representar las colecciones inexistentes
 * mediante arreglos vacíos.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.2, criterio 2. Las vistas auxiliares
 * permiten construir el resultado sin subconsultas en la lista
 * SELECT, conforme a las convenciones académicas del proyecto.
 *
 * @see fn_administrador_actual
 * @see v_parada_equipamiento
 * @see v_parada_horarios
 * @see v_parada_hitos_cercanos
 * @see v_parada_rutas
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

-- Qué hace: Edita una parada: datos, equipamiento, ubicación, tramo y horarios.
/**
 * @brief Modifica los datos de una parada de transporte,
 * incluyendo su identidad, equipamiento, ubicación, tramo
 * y horarios de funcionamiento.
 * @restriction RR-31, RR-32, RR-33, RR-101
 *
 * @param p_codigo_terminal Código actual de la parada (VARCHAR).
 * @param p_nuevo_codigo Nuevo código identificador (VARCHAR).
 * @param p_nombre_parada Nueva denominación de la parada (VARCHAR).
 * @param p_modalidad Modalidad de transporte ofrecida (VARCHAR).
 * @param p_tarifa_basica Tarifa básica del servicio (NUMERIC).
 * @param p_nivel_adecuacion Nivel de adecuación (VARCHAR).
 * @param p_estado_parada Estado operativo de la parada (VARCHAR).
 * @param p_frecuencia_paso Frecuencia de paso del transporte (INTEGER).
 * @param p_aforo_maximo Capacidad máxima de la parada (INTEGER).
 *
 * @param p_equipamiento Arreglo completo de tipos de equipamiento
 * que deben permanecer asociados a la parada (VARCHAR[]).
 *
 * @param p_latitud Latitud de la ubicación geográfica (NUMERIC).
 * @param p_longitud Longitud de la ubicación geográfica (NUMERIC).
 * @param p_elevacion Elevación de la ubicación geográfica (NUMERIC).
 *
 * @param p_nombre_estado Estado del tramo asociado (VARCHAR).
 * @param p_nombre_municipio Municipio del tramo (VARCHAR).
 * @param p_nombre_via Nombre de la vía correspondiente (VARCHAR).
 * @param p_numero_tramo Número identificador del tramo (INTEGER).
 *
 * @param p_dias Arreglo completo de días de funcionamiento (VARCHAR[]).
 * @param p_aperturas Arreglo completo de horas de apertura (TIME[]).
 * @param p_cierres Arreglo completo de horas de cierre (TIME[]).
 *
 * Las tres listas de horarios deben tener la misma cardinalidad.
 * Cada posición representa un intervalo de funcionamiento.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La parada que se desea modificar debe existir.
 *
 * @details Actualiza los atributos principales de la parada.
 * Las claves foráneas ON UPDATE CASCADE propagan los cambios
 * del código de terminal hacia las relaciones dependientes.
 *
 * Sustituye el equipamiento mediante la eliminación de tipos
 * que no pertenecen al nuevo conjunto y la incorporación de
 * aquellos que todavía no se encuentran asociados.
 *
 * Incorpora la nueva ubicación al catálogo geográfico cuando
 * todavía no existe. Actualiza se_localiza únicamente si
 * cambian las coordenadas.
 *
 * Actualiza esta_en únicamente cuando cambia la clave del tramo.
 * Esto permite modificar los demás atributos de una parada
 * situada en una vía que fue cerrada después de su registro.
 *
 * Incorpora los nuevos intervalos al catálogo horario. Después
 * elimina de funciona los intervalos que no deben conservarse
 * y registra los intervalos del nuevo conjunto.
 *
 * La eliminación previa de los horarios obsoletos permite
 * que RR-101 compare los nuevos intervalos únicamente con
 * aquellos que deben permanecer asociados.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, la parada conserva sus participaciones
 * obligatorias y presenta los datos actualizados.
 *
 * @exception invalid_parameter_value (22023) Si los arreglos
 * de horarios poseen cardinalidades diferentes.
 *
 * @exception unique_violation (23505) Si el nuevo código de
 * terminal ya identifica otra parada.
 *
 * @exception no_data_found (P0002) Si la parada no existe.
 *
 * @exception foreign_key_violation (23503) Si el nuevo tramo
 * no corresponde a un registro existente.
 *
 * @exception check_violation (23514) Si el traslado no satisface
 * la condición de vía habilitada, existen horarios solapados
 * o se incumplen otras restricciones de integridad.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.3. Las listas de equipamiento y horarios
 * representan el conjunto final deseado, no únicamente los
 * elementos que se quieren incorporar.
 *
 * RR-33 se comprueba mediante los constraint triggers diferidos.
 * El procedimiento participa en la transacción del llamador.
 *
 * @see fn_administrador_actual
 * @see tf_funciona_sin_cruce
 * @see tf_esta_en_via_habilitada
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
    PERFORM fn_administrador_actual();

    -- Comprueba la correspondencia posicional de los horarios.
    IF cardinality(p_dias) IS DISTINCT FROM cardinality(p_aperturas)
       OR cardinality(p_dias) IS DISTINCT FROM cardinality(p_cierres) THEN
        RAISE EXCEPTION 'Cada horario tiene día, hora de apertura y hora de cierre.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- ON UPDATE CASCADE propaga los cambios del código de terminal.
    BEGIN
        UPDATE parada_transporte
        SET codigo_terminal = p_nuevo_codigo, nombre_parada = p_nombre_parada, modalidad = p_modalidad,
            tarifa_basica = p_tarifa_basica, nivel_adecuacion = p_nivel_adecuacion,
            estado_parada = p_estado_parada, frecuencia_paso = p_frecuencia_paso, aforo_maximo = p_aforo_maximo
        WHERE codigo_terminal = p_codigo_terminal;
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe una parada con el código de terminal %.', p_nuevo_codigo
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_parada_transporte';
    END;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La parada % no existe.', p_codigo_terminal
            USING ERRCODE = 'no_data_found';
    END IF;

    -- Retira el equipamiento obsoleto y conserva las asociaciones vigentes.
    DELETE FROM equipamiento_urbano q
    WHERE q.codigo_terminal = p_nuevo_codigo
      AND NOT (q.tipo_equipamiento = ANY (coalesce(p_equipamiento, ARRAY[]::VARCHAR[])));

    -- Incorpora los nuevos tipos de equipamiento sin duplicar asociaciones.
    INSERT INTO equipamiento_urbano (codigo_terminal, tipo_equipamiento)
        SELECT DISTINCT p_nuevo_codigo, e.tipo
        FROM unnest(p_equipamiento) AS e(tipo)
        ON CONFLICT DO NOTHING;

    -- RR-31: actualiza la ubicación únicamente cuando cambian las coordenadas.
    INSERT INTO ubicacion_geografica (latitud, longitud, elevacion)
        VALUES (p_latitud, p_longitud, p_elevacion)
        ON CONFLICT DO NOTHING;
    UPDATE se_localiza s
    SET latitud = p_latitud, longitud = p_longitud, elevacion = p_elevacion
    WHERE s.codigo_terminal = p_nuevo_codigo
      AND (s.latitud, s.longitud, s.elevacion) IS DISTINCT FROM (p_latitud, p_longitud, p_elevacion);

    -- RR-32: modifica el tramo únicamente cuando cambia su clave natural.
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

    -- Incorpora al catálogo los nuevos intervalos de funcionamiento.
    INSERT INTO horario (dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
        ON CONFLICT DO NOTHING;

    -- RR-101: retira los horarios obsoletos antes de insertar los nuevos.
    DELETE FROM funciona f
    WHERE f.codigo_terminal = p_nuevo_codigo
      AND NOT EXISTS (SELECT 1 FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
                      WHERE h.dia = f.dia_semana AND h.apertura = f.hora_apertura AND h.cierre = f.hora_cierre);

    -- RR-33: establece el conjunto final de horarios de la parada.
    INSERT INTO funciona (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
        SELECT DISTINCT p_nuevo_codigo, h.dia, h.apertura, h.cierre
        FROM unnest(p_dias, p_aperturas, p_cierres) AS h(dia, apertura, cierre)
        ON CONFLICT DO NOTHING;
END;
$$;

-- Qué hace: Marca un hito como cercano a una parada.
/**
 * @brief Registra la asociación de cercanía entre una parada
 * de transporte y un hito patrimonial.
 *
 * @param p_codigo_terminal Código identificador de la parada (VARCHAR).
 * @param p_nombre_estado Estado al que pertenece el hito (VARCHAR).
 * @param p_nombre_municipio Municipio del hito (VARCHAR).
 * @param p_nombre_parroquia Parroquia del hito (VARCHAR).
 * @param p_nombre_hito Nombre del hito patrimonial (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La parada y el hito indicados deben existir.
 *
 * @details Registra la asociación en cercana mediante el código
 * de terminal y la clave territorial completa del hito.
 *
 * Las claves primaria y foráneas comprueban la unicidad
 * de la asociación y la existencia de las entidades relacionadas.
 *
 * @post Si la operación se confirma, el hito queda registrado
 * como cercano a la parada.
 *
 * @exception unique_violation (23505) Si la asociación ya existe.
 *
 * @exception foreign_key_violation (23503) Si la parada
 * o el hito patrimonial no existen.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.1, criterio 7, y HU-16.3, criterio 4.
 * La cercanía se establece mediante una asociación explícita;
 * el procedimiento no calcula una distancia geográfica.
 *
 * @see fn_administrador_actual
 * @see sp_quitar_hito_cercano
 */
CREATE PROCEDURE sp_agregar_hito_cercano(
    p_codigo_terminal VARCHAR, p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR,
    p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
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

-- Qué hace: Quita la marca de hito cercano de una parada.
/**
 * @brief Retira la asociación de cercanía entre una parada
 * de transporte y un hito patrimonial.
 *
 * @param p_codigo_terminal Código identificador de la parada (VARCHAR).
 * @param p_nombre_estado Estado al que pertenece el hito (VARCHAR).
 * @param p_nombre_municipio Municipio del hito (VARCHAR).
 * @param p_nombre_parroquia Parroquia del hito (VARCHAR).
 * @param p_nombre_hito Nombre del hito patrimonial (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La asociación de cercanía debe existir.
 *
 * @details Elimina la asociación en cercana utilizando
 * el código de terminal y la clave territorial completa
 * del hito patrimonial.
 *
 * No elimina la parada ni el hito correspondiente.
 *
 * @post Si la operación se confirma, la asociación de cercanía
 * indicada deja de existir.
 *
 * @exception no_data_found (P0002) Si no existe la asociación.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.3, criterio 4.
 *
 * @see fn_administrador_actual
 * @see sp_agregar_hito_cercano
 */
CREATE PROCEDURE sp_quitar_hito_cercano(
    p_codigo_terminal VARCHAR, p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR,
    p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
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

-- Qué hace: Borra una parada si no forma parte de ninguna ruta.
/**
 * @brief Elimina una parada de transporte cuando las restricciones
 * de integridad referencial lo permiten.
 *
 * @param p_codigo_terminal Código identificador de la parada
 * que se desea eliminar (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La parada debe existir y no formar parte de una ruta turística.
 *
 * @details Elimina la fila correspondiente en parada_transporte.
 *
 * Las claves foráneas ON DELETE CASCADE retiran las asociaciones
 * dependientes que permiten dicha acción referencial.
 *
 * La restricción fk_usa_parada_transporte, mediante ON DELETE
 * RESTRICT, impide eliminar una parada que forma parte de
 * la secuencia de una ruta turística.
 *
 * Captura las violaciones de integridad referencial y recupera
 * el nombre de la restricción mediante GET STACKED DIAGNOSTICS,
 * conservando el código de error original.
 *
 * @post Si la operación y las restricciones se satisfacen,
 * la parada y sus asociaciones eliminables dejan de existir.
 *
 * Los registros de los catálogos compartidos no se eliminan
 * explícitamente mediante este procedimiento.
 *
 * @exception no_data_found (P0002) Si la parada no existe.
 *
 * @exception foreign_key_violation (23503) Si una referencia
 * impide eliminar la parada.
 *
 * @exception restrict_violation (23001) Si se incumple una
 * restricción referencial de tipo RESTRICT.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-16.4. El procedimiento participa en
 * la transacción del llamador y no confirma parcialmente
 * sus operaciones.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_parada(p_codigo_terminal VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();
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