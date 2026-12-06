-- ============================================================
/**
 * @file database/03_reglas/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de evaluaciones publicacion.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

-- ==========================================
-- 03_reglas/evaluaciones-publicacion.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/evaluaciones-publicacion/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-19, RR-95 a RR-100. Verificación al escribir evaluaciones y sus relaciones.
-- También se revisan cambios de los recorridos que respaldan evaluaciones.
-- Cambiar la secuencia de una ruta no altera los pasos históricos registrados.
-- ------------------------------------------
-- Rutina: fn_verificar_evaluacion
-- ------------------------------------------------------------
/**
 * @brief Ejecuta verificar evaluacion según el contrato de la capacidad.
 * @param[in] p_codigo Valor de codigo utilizado en la operación.
 * @return Sin valor de retorno.
 * @throws 23514: incumplimiento de regla de integridad.
 * @rr RR-95, RR-19, RR-96, RR-97, RR-98, RR-99, RR-100
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION fn_verificar_evaluacion(p_codigo VARCHAR) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_evaluacion evaluacion_experiencia%ROWTYPE;
    v_recorrido recorrido%ROWTYPE;
    v_hito BOOLEAN;
    v_ruta BOOLEAN;
BEGIN
    SELECT * INTO v_evaluacion FROM evaluacion_experiencia WHERE codigo_resena = p_codigo FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    PERFORM 1 FROM evalua_hito WHERE codigo_resena = p_codigo;
    v_hito := FOUND;
    PERFORM 1 FROM evalua_ruta WHERE codigo_resena = p_codigo;
    v_ruta := FOUND;
    IF v_hito = v_ruta THEN
        RAISE EXCEPTION 'RR-95: la evaluación requiere exactamente un objetivo' USING ERRCODE = 'check_violation';
    END IF;

    SELECT r.* INTO v_recorrido FROM recorrido r
        JOIN respaldada_por b ON b.id_recorrido = r.id_recorrido
        WHERE b.codigo_resena = p_codigo FOR NO KEY UPDATE OF r;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'RR-19: la evaluación requiere un recorrido' USING ERRCODE = 'check_violation';
    END IF;

    IF v_ruta AND (v_recorrido.estado_recorrido IS DISTINCT FROM 'completado' OR NOT EXISTS (
        SELECT 1 FROM evalua_ruta e JOIN sobre s USING (nombre_estado, nombre_municipio, nombre_ruta)
        WHERE e.codigo_resena = p_codigo AND s.id_recorrido = v_recorrido.id_recorrido
    )) THEN
        RAISE EXCEPTION 'RR-96: la evaluación de ruta requiere un recorrido completado de esa ruta' USING ERRCODE = 'check_violation';
    END IF;

    IF v_hito AND (v_recorrido.estado_recorrido IS NULL OR NOT EXISTS (
        SELECT 1 FROM evalua_hito e JOIN transita t USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        WHERE e.codigo_resena = p_codigo AND t.id_recorrido = v_recorrido.id_recorrido
    )) THEN
        RAISE EXCEPTION 'RR-97: la evaluación de hito requiere un recorrido terminado que pasó por el hito' USING ERRCODE = 'check_violation';
    END IF;

    IF v_evaluacion.fecha_emision < v_recorrido.fecha_hora_fin::date THEN
        RAISE EXCEPTION 'RR-98: la emisión no puede ser anterior al fin del recorrido' USING ERRCODE = 'check_violation';
    END IF;

    IF v_evaluacion.recorrido_verificado <> (v_recorrido.estado_recorrido = 'completado') THEN
        RAISE EXCEPTION 'RR-99: la marca de recorrido verificado es incorrecta' USING ERRCODE = 'check_violation';
    END IF;

    IF (v_ruta AND EXISTS (
        SELECT 1 FROM respaldada_por b JOIN evalua_ruta e USING (codigo_resena)
        WHERE b.id_recorrido = v_recorrido.id_recorrido AND b.codigo_resena <> p_codigo
    )) OR (v_hito AND EXISTS (
        SELECT 1 FROM evalua_hito e JOIN evalua_hito otra USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        JOIN respaldada_por b ON b.codigo_resena = otra.codigo_resena
        WHERE e.codigo_resena = p_codigo AND otra.codigo_resena <> p_codigo AND b.id_recorrido = v_recorrido.id_recorrido
    )) THEN
        RAISE EXCEPTION 'RR-100: ya existe una evaluación del recorrido para ese objetivo' USING ERRCODE = 'check_violation';
    END IF;

END;
$$;

-- ------------------------------------------
-- Rutina: tf_evaluacion_relaciones
-- ------------------------------------------------------------
/**
 * @brief Ejecuta evaluacion relaciones según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_evaluacion_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_evaluacion(OLD.codigo_resena);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_evaluacion(NEW.codigo_resena);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_evaluacion_experiencia_evaluacion
CREATE CONSTRAINT TRIGGER tg_evaluacion_experiencia_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON evaluacion_experiencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- ------------------------------------------
-- Trigger: tg_respaldada_por_evaluacion
CREATE CONSTRAINT TRIGGER tg_respaldada_por_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON respaldada_por
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- ------------------------------------------
-- Trigger: tg_evalua_hito_evaluacion
CREATE CONSTRAINT TRIGGER tg_evalua_hito_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON evalua_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- ------------------------------------------
-- Trigger: tg_evalua_ruta_evaluacion
CREATE CONSTRAINT TRIGGER tg_evalua_ruta_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON evalua_ruta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- RR-96 a RR-100: revalidar el respaldo cuando cambia el recorrido, su ruta
-- o sus pasos históricos. Las cascadas válidas se comprueban al final.
-- ------------------------------------------
-- Rutina: tf_recorrido_verificar_evaluaciones
-- ------------------------------------------------------------
/**
 * @brief Ejecuta recorrido verificar evaluaciones según el contrato de la capacidad.
 * @return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_recorrido_verificar_evaluaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_anterior INTEGER;
    v_actual INTEGER;
    v_codigo VARCHAR(30);
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        v_anterior := OLD.id_recorrido;
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        v_actual := NEW.id_recorrido;
    END IF;
    FOR v_codigo IN
        SELECT codigo_resena FROM respaldada_por
        WHERE id_recorrido IN (v_anterior, v_actual)
        ORDER BY codigo_resena
    LOOP
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_evaluacion(v_codigo);
    END LOOP;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_recorrido_evaluaciones
CREATE CONSTRAINT TRIGGER tg_recorrido_evaluaciones
    AFTER UPDATE ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_verificar_evaluaciones();

-- ------------------------------------------
-- Trigger: tg_sobre_evaluaciones
CREATE CONSTRAINT TRIGGER tg_sobre_evaluaciones
    AFTER UPDATE OR DELETE ON sobre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_verificar_evaluaciones();

-- ------------------------------------------
-- Trigger: tg_transita_evaluaciones
CREATE CONSTRAINT TRIGGER tg_transita_evaluaciones
    AFTER UPDATE OR DELETE ON transita
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_verificar_evaluaciones();

-- ==========================================
-- HU-22: publicación de una evaluación nueva.
-- ==========================================
-- Auxiliar: bloqueo del recorrido y comprobación de pertenencia.
-- El código, la fecha y la marca verificada se generan en el gestor.
-- ------------------------------------------------------------
/**
 * @brief Crea una evaluación respaldada por un recorrido propio.
 * @param[in] p_recorrido Identificador del recorrido de respaldo.
 * @param[in] p_calificacion Valor de calificacion utilizado en la operación.
 * @param[in] p_seguridad Valor de seguridad utilizado en la operación.
 * @param[in] p_opinion Valor de opinion utilizado en la operación.
 * @return Resultado de tipo VARCHAR.
 * @throws 42501: autorización insuficiente.
 * @throws 23514: incumplimiento de regla de integridad.
 * @security Comprueba identidad o autorización mediante fn_visitante_actual.
 * @transaction Participa en la transacción del invocador.
 * @note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION fn_nueva_evaluacion(p_recorrido INTEGER,p_calificacion INTEGER,p_seguridad INTEGER,p_opinion TEXT)
RETURNS VARCHAR LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR:=fn_visitante_actual();
    v_recorrido recorrido%ROWTYPE;
    v_codigo VARCHAR(30);
BEGIN
    SELECT r.* INTO v_recorrido FROM recorrido r JOIN realiza a USING(id_recorrido)
        WHERE r.id_recorrido=p_recorrido AND a.cedula_pasaporte=v_visitante FOR NO KEY UPDATE OF r FOR SHARE OF a;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recorrido no autorizado' USING ERRCODE='insufficient_privilege'; END IF;
    IF v_recorrido.estado_recorrido IS NULL THEN RAISE EXCEPTION 'El recorrido aún no terminó' USING ERRCODE='check_violation'; END IF;
    v_codigo:=substr(replace(gen_random_uuid()::text,'-',''),1,30);
    -- Registrar datos o asociaciones en evaluacion_experiencia.
    INSERT INTO evaluacion_experiencia VALUES(v_codigo,p_calificacion,p_seguridad,p_opinion,(statement_timestamp() AT TIME ZONE 'America/Caracas')::date,v_recorrido.estado_recorrido='completado');
    -- Registrar datos o asociaciones en respaldada_por.
    INSERT INTO respaldada_por VALUES(v_codigo,p_recorrido);
    RETURN v_codigo;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta publicar evaluacion ruta según el contrato de la capacidad.
 * @param[in] p_recorrido Identificador del recorrido de respaldo.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_ruta Valor de ruta utilizado en la operación.
 * @param[in] p_calificacion Valor de calificacion utilizado en la operación.
 * @param[in] p_seguridad Valor de seguridad utilizado en la operación.
 * @param[in] p_opinion Valor de opinion utilizado en la operación.
 * @param[out] p_codigo Valor generado por el procedimiento.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_publicar_evaluacion_ruta(p_recorrido INTEGER,p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR,
    p_calificacion INTEGER,p_seguridad INTEGER,p_opinion TEXT,OUT p_codigo VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    p_codigo:=fn_nueva_evaluacion(p_recorrido,p_calificacion,p_seguridad,p_opinion);
    -- Registrar datos o asociaciones en evalua_ruta.
    INSERT INTO evalua_ruta VALUES(p_codigo,p_estado,p_municipio,p_ruta);
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_evaluacion(p_codigo);
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Ejecuta publicar evaluacion hito según el contrato de la capacidad.
 * @param[in] p_recorrido Identificador del recorrido de respaldo.
 * @param[in] p_estado Valor de estado utilizado en la operación.
 * @param[in] p_municipio Valor de municipio utilizado en la operación.
 * @param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * @param[in] p_hito Valor de hito utilizado en la operación.
 * @param[in] p_calificacion Valor de calificacion utilizado en la operación.
 * @param[in] p_seguridad Valor de seguridad utilizado en la operación.
 * @param[in] p_opinion Valor de opinion utilizado en la operación.
 * @param[out] p_codigo Valor generado por el procedimiento.
 * @transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_publicar_evaluacion_hito(p_recorrido INTEGER,p_estado VARCHAR,p_municipio VARCHAR,p_parroquia VARCHAR,p_hito VARCHAR,
    p_calificacion INTEGER,p_seguridad INTEGER,p_opinion TEXT,OUT p_codigo VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    p_codigo:=fn_nueva_evaluacion(p_recorrido,p_calificacion,p_seguridad,p_opinion);
    -- Registrar datos o asociaciones en evalua_hito.
    INSERT INTO evalua_hito VALUES(p_codigo,p_estado,p_municipio,p_parroquia,p_hito);
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_evaluacion(p_codigo);
END;
$$;

-- ============================================================
-- HU-22: objetivos de evaluación por recorrido
-- ============================================================
-- Vistas de apoyo de fn_consultar_objetivos_evaluacion, en vez de LEFT JOIN LATERAL y
-- de una subconsulta en el SELECT. Sin GRANT: solo las lee la función SECURITY DEFINER.
-- La evaluación de ruta y las de hito que respalda cada recorrido.
CREATE VIEW v_evaluacion_ruta_recorrido AS
SELECT bp.id_recorrido, e.codigo_resena
FROM evalua_ruta e
JOIN respaldada_por bp USING(codigo_resena);

CREATE VIEW v_evaluacion_hito_recorrido AS
SELECT bp.id_recorrido, e.nombre_estado, e.nombre_municipio, e.nombre_parroquia, e.nombre_hito, e.codigo_resena
FROM evalua_hito e
JOIN respaldada_por bp USING(codigo_resena);

-- RR-97 y RR-100: los pasos históricos de cada recorrido, con su evaluación si la tiene.
CREATE VIEW v_recorrido_hitos_evaluables AS
SELECT t.id_recorrido,
       jsonb_agg(jsonb_build_object(
           'nombre_estado', t.nombre_estado,
           'nombre_municipio', t.nombre_municipio,
           'nombre_parroquia', t.nombre_parroquia,
           'nombre_hito', t.nombre_hito,
           'fecha_hora_paso', t.fecha_hora_paso,
           'elegible', r.estado_recorrido IS NOT NULL AND eh.codigo_resena IS NULL,
           'codigo_resena', eh.codigo_resena
       ) ORDER BY t.fecha_hora_paso,t.nombre_estado,t.nombre_municipio,t.nombre_parroquia,t.nombre_hito) AS hitos
FROM transita t
JOIN recorrido r ON r.id_recorrido = t.id_recorrido
LEFT JOIN v_evaluacion_hito_recorrido eh
       ON eh.id_recorrido = t.id_recorrido
      AND (eh.nombre_estado,eh.nombre_municipio,eh.nombre_parroquia,eh.nombre_hito)
        = (t.nombre_estado,t.nombre_municipio,t.nombre_parroquia,t.nombre_hito)
GROUP BY t.id_recorrido;

/**
 * @brief Recupera los recorridos del visitante y sus objetivos evaluables.
 * @return JSONB con identificador, fechas, estado, ruta, hitos transitados,
 * elegibilidad y código de la evaluación anterior de cada objetivo.
 * @security Solo rol_visitante; la identidad se obtiene del contexto.
 * @note Las opciones reflejan una lectura; la publicación vuelve a verificar
 * pertenencia y restricciones bajo bloqueo del recorrido.
 * @hu HU-22
 * @rr RR-96, RR-97, RR-99, RR-100
 */
CREATE FUNCTION fn_consultar_objetivos_evaluacion()
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR := fn_visitante_actual();
    v_objetivos JSONB;
BEGIN
    -- Restringir la consulta a los recorridos propios, incluidos los no terminados
    -- para explicar su estado sin habilitar una publicación inválida.
    SELECT coalesce(jsonb_agg(
        jsonb_build_object(
            'id_recorrido', r.id_recorrido,
            'fecha_hora_inicio', r.fecha_hora_inicio,
            'fecha_hora_fin', r.fecha_hora_fin,
            'estado_recorrido', r.estado_recorrido,
            'ruta', jsonb_build_object(
                'nombre_estado', s.nombre_estado,
                'nombre_municipio', s.nombre_municipio,
                'nombre_ruta', s.nombre_ruta,
                'elegible', coalesce(r.estado_recorrido = 'completado', false) AND er.codigo_resena IS NULL,
                'codigo_resena', er.codigo_resena
            ),
            'hitos', coalesce(h.hitos, '[]'::jsonb)
        ) ORDER BY r.fecha_hora_inicio DESC,r.id_recorrido DESC
    ),'[]'::jsonb)
    INTO v_objetivos
    FROM recorrido r
    JOIN realiza a USING(id_recorrido)
    JOIN sobre s USING(id_recorrido)
    LEFT JOIN v_evaluacion_ruta_recorrido er ON er.id_recorrido = r.id_recorrido
    LEFT JOIN v_recorrido_hitos_evaluables h ON h.id_recorrido = r.id_recorrido
    WHERE a.cedula_pasaporte=v_visitante;
    RETURN v_objetivos;
END;
$$;
