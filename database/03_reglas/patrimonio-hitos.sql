-- ============================================================
/**
 * @file database/03_reglas/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de patrimonio hitos.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

-- ==========================================
-- 03_reglas/patrimonio-hitos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/patrimonio-hitos/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-13, RR-14, RR-75 y RR-77: verificar el estado final del hito.
-- Las relaciones se escriben juntas en una transacción. Si el hito ya no
-- existe (eliminado o renombrado), sus reglas no requieren verificación.
-- ------------------------------------------
-- Rutina: fn_verificar_hito
-- ------------------------------------------------------------
/**
 * @brief Ejecuta verificar hito según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-13, RR-14, RR-75, RR-77
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION fn_verificar_hito(
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_libre BOOLEAN;
    v_tiene_horario BOOLEAN;
BEGIN
    SELECT libre_acceso INTO v_libre
    FROM hito
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
      AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito
    FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RETURN;
    END IF;

    -- RR-13
    IF NOT EXISTS (SELECT 1 FROM clasifica
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito) THEN
        RAISE EXCEPTION 'RR-13: el hito % debe tener al menos una categoría.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-14
    IF NOT EXISTS (SELECT 1 FROM registra
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito) THEN
        RAISE EXCEPTION 'RR-14: el hito % debe tener su ubicación.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-75
    PERFORM 1 FROM abre
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito;
    v_tiene_horario := FOUND;
    IF v_tiene_horario = v_libre THEN
        RAISE EXCEPTION 'RR-75: el hito % debe tener horario si y solo si no es de libre acceso.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-77: dos horarios del mismo día se cruzan si sus intervalos se
    -- intersectan; se permite que el primero cierre al abrir el segundo.
    IF EXISTS (
        SELECT 1
        FROM abre a
        JOIN abre b ON (a.nombre_estado, a.nombre_municipio, a.nombre_parroquia, a.nombre_hito, a.dia_semana)
                     = (b.nombre_estado, b.nombre_municipio, b.nombre_parroquia, b.nombre_hito, b.dia_semana)
        WHERE a.nombre_estado = p_estado AND a.nombre_municipio = p_municipio
          AND a.nombre_parroquia = p_parroquia AND a.nombre_hito = p_hito
          AND (a.hora_apertura, a.hora_cierre) < (b.hora_apertura, b.hora_cierre)
          AND a.hora_apertura < b.hora_cierre AND b.hora_apertura < a.hora_cierre
    ) THEN
        RAISE EXCEPTION 'RR-77: el hito % tiene horarios solapados.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Revisar el hito anterior y el nuevo cuando una asociación cambia de dueño.
-- ------------------------------------------
-- Rutina: tf_hito_verificar_relaciones
-- ------------------------------------------------------------
/**
 * @brief Ejecuta hito verificar relaciones según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_hito_verificar_relaciones() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_hito(OLD.nombre_estado, OLD.nombre_municipio,
                                  OLD.nombre_parroquia, OLD.nombre_hito);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_hito(NEW.nombre_estado, NEW.nombre_municipio,
                                  NEW.nombre_parroquia, NEW.nombre_hito);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_hito_verificar_hito
CREATE CONSTRAINT TRIGGER tg_hito_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- ------------------------------------------
-- Trigger: tg_clasifica_verificar_hito
CREATE CONSTRAINT TRIGGER tg_clasifica_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON clasifica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- ------------------------------------------
-- Trigger: tg_registra_verificar_hito
CREATE CONSTRAINT TRIGGER tg_registra_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON registra
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- ------------------------------------------
-- Trigger: tg_abre_verificar_hito
CREATE CONSTRAINT TRIGGER tg_abre_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON abre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- RR-79: comprobar el estado final de la relación, no las etapas intermedias
-- de una cascada que actualiza los nombres de municipio o estado.
-- ------------------------------------------
-- Rutina: tf_se_ubica_en_municipio
-- ------------------------------------------------------------
/**
 * @brief Ejecuta se ubica en municipio según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-79
 */
CREATE FUNCTION tf_se_ubica_en_municipio() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM se_ubica_en
        WHERE (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
            = (NEW.estado_hito, NEW.municipio_hito, NEW.parroquia_hito, NEW.nombre_hito)
          AND (estado_hito, municipio_hito) <> (estado_tramo, municipio_tramo)
    ) THEN
        RAISE EXCEPTION 'RR-79: el tramo debe pertenecer al municipio del hito.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_se_ubica_en_municipio
CREATE CONSTRAINT TRIGGER tg_se_ubica_en_municipio
    AFTER INSERT OR UPDATE ON se_ubica_en
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_se_ubica_en_municipio();

-- ==========================================
-- HU-10/11: contrato administrativo
-- ==========================================
-- Las rutinas públicas validan la cuenta administrativa. Los auxiliares
-- internos no reciben GRANT EXECUTE. Las restricciones y triggers conservan
-- la autoridad sobre el estado final; no se modifica el modelo relacional.

-- ------------------------------------------
-- HU-11.1: registrar una categoría.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta registrar categoria según el contrato de la capacidad.
 * @param[in] p_denominacion Valor de denominacion utilizado en la operación.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_categoria(p_denominacion VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Registrar datos o asociaciones en categoria.
    INSERT INTO categoria(denominacion) VALUES (p_denominacion);
END;
$$;

-- HU-11.2: listado de categorías.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta consultar categorias según el contrato de la capacidad.
 * @return Resultado de tipo SETOF categoria.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_categorias() RETURNS SETOF categoria
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT c.* FROM categoria c ORDER BY c.denominacion;
END;
$$;

-- HU-11.3: el cambio de clave se propaga por las FK.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta modificar categoria según el contrato de la capacidad.
 * @param[in] p_anterior Valor de anterior utilizado en la operación.
 * @param[in] p_nueva Valor de nueva utilizado en la operación.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_categoria(p_anterior VARCHAR, p_nueva VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Actualizar categoria dentro de la transacción.
    UPDATE categoria SET denominacion=p_nueva WHERE denominacion=p_anterior;
    IF NOT FOUND THEN RAISE EXCEPTION 'Categoría inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- HU-11.4 / RR-13: no quitar la última categoría de ningún hito.
-- ------------------------------------------------------------
/**
 * @brief Elimina una categoría sin dejar hitos sin clasificación.
 * @param[in] p_denominacion Valor de denominacion utilizado en la operación.
 * @throws P0002: registro inexistente.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-13
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_eliminar_categoria(p_denominacion VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM categoria WHERE denominacion=p_denominacion FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Categoría inexistente' USING ERRCODE='no_data_found'; END IF;

    -- Serializar modificaciones del mismo hito antes de comprobar las categorías.
    PERFORM 1 FROM hito h JOIN clasifica c USING (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)
    WHERE c.denominacion=p_denominacion
    ORDER BY h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito
    FOR NO KEY UPDATE OF h;
    IF EXISTS (
        SELECT 1 FROM clasifica c WHERE c.denominacion=p_denominacion
        AND NOT EXISTS (SELECT 1 FROM clasifica otra
            WHERE (otra.nombre_estado,otra.nombre_municipio,otra.nombre_parroquia,otra.nombre_hito)
                =(c.nombre_estado,c.nombre_municipio,c.nombre_parroquia,c.nombre_hito)
              AND otra.denominacion<>p_denominacion)
    ) THEN
        RAISE EXCEPTION 'RR-13: la categoría es la única de un hito' USING ERRCODE='check_violation';
    END IF;
    -- Retirar de clasifica las asociaciones o registros indicados.
    DELETE FROM clasifica WHERE denominacion=p_denominacion;
    -- Retirar de categoria las asociaciones o registros indicados.
    DELETE FROM categoria WHERE denominacion=p_denominacion;
END;
$$;

-- ------------------------------------------
-- Auxiliar: reemplazar únicamente asociaciones propias del hito.
-- Los catálogos de ubicación y horario son compartidos con movilidad.
-- p_horarios: array de objetos dia_semana/hora_apertura/hora_cierre.
-- p_tramo: NULL o un objeto estado_tramo/municipio_tramo/nombre_via/numero_tramo.
-- ------------------------------------------------------------
/**
 * @brief Reemplaza las asociaciones del hito sin eliminar catálogos compartidos.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_elevacion Valor de elevacion utilizado en la operación.
 * @param[in] p_categorias Categorías asociadas al hito.
 * @param[in] p_horarios Horarios asociados al hito.
 * @param[in] p_tramo Tramo asociado, cuando corresponda.
 * @return Sin valor de retorno.
 * @throws 22023: parámetro no válido.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-79
 * @transaction Participa en la transacción del invocador.
 */
CREATE FUNCTION fn_asociar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR,
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC,
    p_categorias VARCHAR[], p_horarios JSONB, p_tramo JSONB) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_horarios IS NULL OR jsonb_typeof(p_horarios) <> 'array'
       OR (p_tramo IS NOT NULL AND jsonb_typeof(p_tramo) <> 'object') THEN
        RAISE EXCEPTION 'Formato de horarios o tramo inválido' USING ERRCODE='invalid_parameter_value';
    END IF;

    -- Retirar de clasifica las asociaciones o registros indicados.
    DELETE FROM clasifica WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de registra las asociaciones o registros indicados.
    DELETE FROM registra WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de abre las asociaciones o registros indicados.
    DELETE FROM abre WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de se_ubica_en las asociaciones o registros indicados.
    DELETE FROM se_ubica_en WHERE (estado_hito,municipio_hito,parroquia_hito,nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);

    -- Registrar datos o asociaciones en ubicacion_geografica.
    INSERT INTO ubicacion_geografica VALUES (p_latitud,p_longitud,p_elevacion) ON CONFLICT DO NOTHING;
    -- Registrar datos o asociaciones en registra.
    INSERT INTO registra VALUES (p_estado, p_municipio, p_parroquia, p_hito,p_latitud,p_longitud,p_elevacion);
    -- Registrar datos o asociaciones en clasifica.
    INSERT INTO clasifica
        SELECT p_estado, p_municipio, p_parroquia, p_hito, c FROM unnest(p_categorias) AS categorias(c);

    -- Registrar datos o asociaciones en horario.
    INSERT INTO horario(dia_semana,hora_apertura,hora_cierre)
        SELECT h.dia_semana,h.hora_apertura,h.hora_cierre
        FROM jsonb_to_recordset(p_horarios) AS h(dia_semana VARCHAR,hora_apertura TIME,hora_cierre TIME)
        ON CONFLICT DO NOTHING;
    -- Registrar datos o asociaciones en abre.
    INSERT INTO abre
        SELECT p_estado, p_municipio, p_parroquia, p_hito,h.dia_semana,h.hora_apertura,h.hora_cierre
        FROM jsonb_to_recordset(p_horarios) AS h(dia_semana VARCHAR,hora_apertura TIME,hora_cierre TIME);

    IF p_tramo IS NOT NULL THEN
        IF (p_tramo->>'estado_tramo',p_tramo->>'municipio_tramo') IS DISTINCT FROM (p_estado::text,p_municipio::text) THEN
            RAISE EXCEPTION 'RR-79: el tramo debe pertenecer al municipio del hito' USING ERRCODE='check_violation';
        END IF;
        -- Registrar datos o asociaciones en se_ubica_en.
        INSERT INTO se_ubica_en VALUES (p_estado, p_municipio, p_parroquia, p_hito,p_tramo->>'estado_tramo',p_tramo->>'municipio_tramo',
            p_tramo->>'nombre_via',(p_tramo->>'numero_tramo')::integer);
    END IF;
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_hito(p_estado, p_municipio, p_parroquia, p_hito);
END;
$$;

-- HU-10.1: alta atómica del hito con categoría, ubicación, horario y tramo.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta registrar hito según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_descripcion Valor de descripcion utilizado en la operación.
 * @param[in] p_libre Valor de libre utilizado en la operación.
 * @param[in] p_estado_operativo Valor de estado operativo utilizado en la operación.
 * @param[in] p_altura Valor de altura utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_elevacion Valor de elevacion utilizado en la operación.
 * @param[in] p_categorias Categorías asociadas al hito.
 * @param[in] p_horarios Horarios asociados al hito.
 * @param[in] p_tramo Tramo asociado, cuando corresponda.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_descripcion TEXT, p_libre BOOLEAN, p_estado_operativo VARCHAR, p_altura NUMERIC, p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC, p_categorias VARCHAR[], p_horarios JSONB, p_tramo JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Registrar datos o asociaciones en hito.
    INSERT INTO hito VALUES (p_estado, p_municipio, p_parroquia, p_hito,p_descripcion,p_libre,p_estado_operativo,p_altura);
    PERFORM fn_asociar_hito(p_estado, p_municipio, p_parroquia, p_hito,p_latitud, p_longitud, p_elevacion, p_categorias, p_horarios, p_tramo);
END;
$$;

-- HU-10.2: listado y ficha integral. El detalle conserva las claves compuestas.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta consultar hitos según el contrato de la capacidad.
 * @return Resultado de tipo SETOF hito.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_hitos() RETURNS SETOF hito
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT h.* FROM hito h ORDER BY h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta detalle hito según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @throws P0002: registro inexistente.
 */
CREATE FUNCTION fn_detalle_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_ficha JSONB;
    v_categorias JSONB;
    v_ubicacion JSONB;
    v_horarios JSONB;
    v_tramo JSONB;
BEGIN
    -- Por pasos: la ficha y cada lista con su SELECT … INTO, sin subconsultas en el SELECT.
    SELECT to_jsonb(h) INTO v_ficha FROM hito h
    WHERE (h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    IF NOT FOUND THEN RAISE EXCEPTION 'Hito inexistente' USING ERRCODE='no_data_found'; END IF;
    SELECT coalesce(jsonb_agg(c.denominacion ORDER BY c.denominacion),'[]'::jsonb) INTO v_categorias
    FROM clasifica c WHERE (c.nombre_estado,c.nombre_municipio,c.nombre_parroquia,c.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    SELECT jsonb_build_object('latitud',r.latitud,'longitud',r.longitud,'elevacion',r.elevacion) INTO v_ubicacion
    FROM registra r WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_parroquia,r.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    SELECT coalesce(jsonb_agg(jsonb_build_object('dia_semana',a.dia_semana,'hora_apertura',a.hora_apertura,'hora_cierre',a.hora_cierre)
        ORDER BY a.dia_semana,a.hora_apertura),'[]'::jsonb) INTO v_horarios
    FROM abre a WHERE (a.nombre_estado,a.nombre_municipio,a.nombre_parroquia,a.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    SELECT jsonb_build_object('estado_tramo',s.estado_tramo,'municipio_tramo',s.municipio_tramo,'nombre_via',s.nombre_via,'numero_tramo',s.numero_tramo)
    INTO v_tramo
    FROM se_ubica_en s WHERE (s.estado_hito,s.municipio_hito,s.parroquia_hito,s.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    RETURN v_ficha || jsonb_build_object('categorias',v_categorias,'ubicacion',v_ubicacion,
                                         'horarios',v_horarios,'tramo',v_tramo);
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta consultar hito según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    RETURN fn_detalle_hito(p_estado, p_municipio, p_parroquia, p_hito);
END;
$$;

-- HU-10.3: modificar clave y asociaciones; preservar dependencias externas.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta modificar hito según el contrato de la capacidad.
 * @param[in] p_anterior_estado Valor de anterior estado utilizado en la operación.
 * @param[in] p_anterior_municipio Valor de anterior municipio utilizado en la operación.
 * @param[in] p_anterior_parroquia Valor de anterior parroquia utilizado en la operación.
 * @param[in] p_anterior_hito Valor de anterior hito utilizado en la operación.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_descripcion Valor de descripcion utilizado en la operación.
 * @param[in] p_libre Valor de libre utilizado en la operación.
 * @param[in] p_estado_operativo Valor de estado operativo utilizado en la operación.
 * @param[in] p_altura Valor de altura utilizado en la operación.
 * @param[in] p_latitud Valor de latitud utilizado en la operación.
 * @param[in] p_longitud Valor de longitud utilizado en la operación.
 * @param[in] p_elevacion Valor de elevacion utilizado en la operación.
 * @param[in] p_categorias Categorías asociadas al hito.
 * @param[in] p_horarios Horarios asociados al hito.
 * @param[in] p_tramo Tramo asociado, cuando corresponda.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_hito(
    p_anterior_estado VARCHAR, p_anterior_municipio VARCHAR, p_anterior_parroquia VARCHAR, p_anterior_hito VARCHAR,
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_descripcion TEXT, p_libre BOOLEAN, p_estado_operativo VARCHAR, p_altura NUMERIC, p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC, p_categorias VARCHAR[], p_horarios JSONB, p_tramo JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Actualizar hito dentro de la transacción.
    UPDATE hito SET nombre_estado=p_estado,nombre_municipio=p_municipio,nombre_parroquia=p_parroquia,nombre_hito=p_hito,
        descripcion=p_descripcion,libre_acceso=p_libre,estado_operativo=p_estado_operativo,altura_dentro_estructura=p_altura
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)=(p_anterior_estado,p_anterior_municipio,p_anterior_parroquia,p_anterior_hito);
    IF NOT FOUND THEN RAISE EXCEPTION 'Hito inexistente' USING ERRCODE='no_data_found'; END IF;
    PERFORM fn_asociar_hito(p_estado, p_municipio, p_parroquia, p_hito,p_latitud, p_longitud, p_elevacion, p_categorias, p_horarios, p_tramo);
END;
$$;

-- HU-10.4: eliminar asociaciones propias. Las FK impiden borrar un hito
-- referenciado; la transacción revierte también las eliminaciones previas.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta eliminar hito según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @throws P0002: registro inexistente.
 * @security Comprueba identidad o autorización mediante fn_administrador_actual.
 * @transaction Participa en la transacción del invocador.
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_eliminar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM hito WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Hito inexistente' USING ERRCODE='no_data_found'; END IF;
    -- Retirar de se_ubica_en las asociaciones o registros indicados.
    DELETE FROM se_ubica_en WHERE (estado_hito,municipio_hito,parroquia_hito,nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de abre las asociaciones o registros indicados.
    DELETE FROM abre WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de registra las asociaciones o registros indicados.
    DELETE FROM registra WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de clasifica las asociaciones o registros indicados.
    DELETE FROM clasifica WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar de hito las asociaciones o registros indicados.
    DELETE FROM hito WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
END;
$$;

-- ==========================================
-- HU-01: ficha para el visitante autenticado.
-- ==========================================
-- Solo rutas fijas, dinámicas públicas o dinámicas propias.
-- Auxiliar interno compartido con VA-4, no concedido a actores.
-- ------------------------------------------------------------
/**
 * @brief Ejecuta ruta visible según el contrato de la capacidad.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @param[in] p_visitante Valor de visitante utilizado en la operación.
 * @return Resultado de tipo BOOLEAN.
 */
CREATE FUNCTION fn_ruta_visible(p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR,p_visitante VARCHAR)
RETURNS BOOLEAN LANGUAGE plpgsql STABLE SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    RETURN EXISTS (SELECT 1 FROM ruta_fija f WHERE (f.nombre_estado,f.nombre_municipio,f.nombre_ruta)=(p_estado,p_municipio,p_ruta))
       OR EXISTS (SELECT 1 FROM ruta_dinamica d LEFT JOIN crea c USING(nombre_estado,nombre_municipio,nombre_ruta)
        WHERE (d.nombre_estado,d.nombre_municipio,d.nombre_ruta)=(p_estado,p_municipio,p_ruta)
          AND (d.visibilidad='pública' OR c.cedula_pasaporte=p_visitante));
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Devuelve ficha, eventos y rutas visibles al visitante.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @return Resultado de tipo JSONB.
 * @security Comprueba identidad o autorización mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_ficha_hito(p_estado VARCHAR,p_municipio VARCHAR,p_parroquia VARCHAR,p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR:=fn_visitante_actual();
    v_ficha JSONB;
    v_eventos JSONB;
    v_rutas JSONB;
BEGIN
    v_ficha:=fn_detalle_hito(p_estado,p_municipio,p_parroquia,p_hito);
    SELECT coalesce(jsonb_agg(to_jsonb(e) ORDER BY e.fecha_inicio,e.nombre_evento),'[]'::jsonb) INTO v_eventos
    FROM evento e WHERE (e.nombre_estado,e.nombre_municipio,e.nombre_parroquia,e.nombre_hito)=(p_estado,p_municipio,p_parroquia,p_hito);
    SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY r.nombre_estado,r.nombre_municipio,r.nombre_ruta),'[]'::jsonb) INTO v_rutas
    FROM conforma c JOIN ruta_turistica r ON (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=(c.estado_ruta,c.municipio_ruta,c.nombre_ruta)
    WHERE (c.estado_hito,c.municipio_hito,c.parroquia_hito,c.nombre_hito)=(p_estado,p_municipio,p_parroquia,p_hito)
    AND fn_ruta_visible(r.nombre_estado,r.nombre_municipio,r.nombre_ruta,v_visitante);
    RETURN v_ficha || jsonb_build_object('eventos',v_eventos,'rutas',v_rutas);
END;
$$;
