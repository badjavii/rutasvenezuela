-- ============================================================
/**
 * @file database/03_reglas/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Implementa las restricciones relacionales, operaciones de
 * publicación y consultas de objetivos evaluables de los recorridos
 * turísticos.
 * @spec SDD-TP-01
 *
 * @restriction RR-19, RR-95, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @views
 * 1. v_evaluacion_ruta_recorrido
 * 2. v_evaluacion_hito_recorrido
 * 3. v_recorrido_hitos_evaluables
 *
 * @functions
 * 1. fn_verificar_evaluacion
 * 2. tf_evaluacion_relaciones
 * 3. tf_recorrido_verificar_evaluaciones
 * 4. fn_nueva_evaluacion
 * 5. fn_consultar_objetivos_evaluacion
 *
 * @procedures
 * 1. sp_publicar_evaluacion_ruta
 * 2. sp_publicar_evaluacion_hito
 *
 * @triggers
 * 1. tg_evaluacion_experiencia_evaluacion
 * 2. tg_respaldada_por_evaluacion
 * 3. tg_evalua_hito_evaluacion
 * 4. tg_evalua_ruta_evaluacion
 * 5. tg_recorrido_evaluaciones
 * 6. tg_sobre_evaluaciones
 * 7. tg_transita_evaluaciones
 *
 * @pre Las relaciones, claves foráneas y restricciones correspondientes
 * a evaluaciones, recorridos, visitantes, rutas e hitos deben existir.
 *
 * @note Implementa las operaciones correspondientes a HU-22.
 * Las evaluaciones se respaldan mediante los pasos históricos del
 * recorrido, independientemente de las modificaciones posteriores
 * de la secuencia de la ruta turística.
 *
 * @security La identidad del visitante se obtiene del contexto
 * transaccional. Los privilegios de ejecución se establecen en
 * la fase 04.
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

-- Qué hace: Revisa que la evaluación tenga un solo objetivo y un recorrido que la respalde (RR-19, RR-95 a RR-100).
/**
 * @brief Comprueba la integridad relacional de una evaluación,
 * su objetivo y el recorrido que la respalda.
 * @restriction RR-19, RR-95, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @param p_codigo Código identificador de la evaluación (VARCHAR).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Recupera y bloquea la evaluación mediante FOR NO KEY
 * UPDATE. Si la evaluación ya no existe, finaliza sin exigir
 * sus asociaciones.
 *
 * Comprueba las siguientes restricciones relacionales:
 *
 * RR-95: La evaluación debe tener exactamente un objetivo,
 * representado por evalua_hito o evalua_ruta, pero no ambos.
 *
 * RR-19: La evaluación debe estar respaldada por un recorrido.
 *
 * RR-96: Una evaluación de ruta requiere un recorrido completado
 * correspondiente a la misma ruta turística evaluada.
 *
 * RR-97: Una evaluación de hito requiere un recorrido terminado
 * que haya registrado un paso por el hito evaluado. Puede tratarse
 * de un recorrido completado o abandonado.
 *
 * RR-98: La fecha de emisión de la evaluación no puede ser anterior
 * a la fecha de finalización del recorrido.
 *
 * RR-99: La marca recorrido_verificado debe corresponder al estado
 * completado del recorrido de respaldo.
 *
 * RR-100: Un recorrido no puede respaldar más de una evaluación
 * de ruta ni más de una evaluación sobre un mismo hito.
 *
 * Bloquea también el recorrido mediante FOR NO KEY UPDATE para
 * coordinar las comprobaciones concurrentes sobre evaluaciones
 * respaldadas por el mismo recorrido.
 *
 * @exception check_violation (23514) Si se incumple alguna de
 * las restricciones relacionales comprobadas.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp. Cuando se ejecuta desde las funciones de
 * disparo o procedimientos SECURITY DEFINER, utiliza el contexto
 * de dichas rutinas.
 *
 * @note La función comprueba la integridad de la evaluación.
 * La autorización del visitante se comprueba durante la publicación
 * mediante fn_nueva_evaluacion().
 *
 * @see tf_evaluacion_relaciones
 * @see tf_recorrido_verificar_evaluaciones
 * @see fn_nueva_evaluacion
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

    -- RR-95: participación total y exclusiva del objetivo evaluado.
    PERFORM 1 FROM evalua_hito WHERE codigo_resena = p_codigo;
    v_hito := FOUND;
    PERFORM 1 FROM evalua_ruta WHERE codigo_resena = p_codigo;
    v_ruta := FOUND;
    IF v_hito = v_ruta THEN
        RAISE EXCEPTION 'RR-95: la evaluación requiere exactamente un objetivo' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-19: existencia del recorrido de respaldo.
    SELECT r.* INTO v_recorrido FROM recorrido r
        JOIN respaldada_por b ON b.id_recorrido = r.id_recorrido
        WHERE b.codigo_resena = p_codigo FOR NO KEY UPDATE OF r;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'RR-19: la evaluación requiere un recorrido' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-96: recorrido completado correspondiente a la ruta evaluada.
    IF v_ruta AND (v_recorrido.estado_recorrido IS DISTINCT FROM 'completado' OR NOT EXISTS (
        SELECT 1 FROM evalua_ruta e JOIN sobre s USING (nombre_estado, nombre_municipio, nombre_ruta)
        WHERE e.codigo_resena = p_codigo AND s.id_recorrido = v_recorrido.id_recorrido
    )) THEN
        RAISE EXCEPTION 'RR-96: la evaluación de ruta requiere un recorrido completado de esa ruta' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-97: recorrido terminado con un paso registrado por el hito.
    IF v_hito AND (v_recorrido.estado_recorrido IS NULL OR NOT EXISTS (
        SELECT 1 FROM evalua_hito e JOIN transita t USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        WHERE e.codigo_resena = p_codigo AND t.id_recorrido = v_recorrido.id_recorrido
    )) THEN
        RAISE EXCEPTION 'RR-97: la evaluación de hito requiere un recorrido terminado que pasó por el hito' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-98: coherencia temporal entre la emisión y el fin del recorrido.
    IF v_evaluacion.fecha_emision < v_recorrido.fecha_hora_fin::date THEN
        RAISE EXCEPTION 'RR-98: la emisión no puede ser anterior al fin del recorrido' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-99: correspondencia entre el estado y la marca de verificación.
    IF v_evaluacion.recorrido_verificado <> (v_recorrido.estado_recorrido = 'completado') THEN
        RAISE EXCEPTION 'RR-99: la marca de recorrido verificado es incorrecta' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-100: unicidad de la evaluación por recorrido y objetivo.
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

-- Qué hace: Revisa las reglas de la evaluación cuando cambian ella o sus vínculos (RR-19, RR-95 a RR-100).
/**
 * @brief Revalida las restricciones relacionales de las evaluaciones
 * ante modificaciones de sus entidades y asociaciones.
 * @restriction RR-19, RR-95, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @details En UPDATE y DELETE comprueba la evaluación identificada
 * mediante OLD.codigo_resena.
 *
 * En INSERT y UPDATE comprueba la evaluación identificada mediante
 * NEW.codigo_resena.
 *
 * Durante UPDATE comprueba ambas versiones, contemplando cambios
 * en la clave de la evaluación o en sus asociaciones.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_evaluacion
 */
CREATE FUNCTION tf_evaluacion_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Revalida la evaluación anteriormente asociada.
        PERFORM fn_verificar_evaluacion(OLD.codigo_resena);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Revalida la evaluación correspondiente al nuevo registro.
        PERFORM fn_verificar_evaluacion(NEW.codigo_resena);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en evaluacion_experiencia: revisa las reglas de la evaluación cuando cambian ella o sus vínculos (RR-19, RR-95 a RR-100); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad relacional al modificar una
 * evaluación de experiencia.
 * @restriction RR-19, RR-95, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar la evaluación, su recorrido de respaldo
 * y su objetivo mediante sentencias independientes de una misma
 * transacción.
 *
 * Las restricciones se comprueban al confirmar la transacción,
 * salvo evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_evaluacion_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_evaluacion_experiencia_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON evaluacion_experiencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- Qué hace: Al insertar, modificar o borrar en respaldada_por: revisa las reglas de la evaluación cuando cambian ella o sus vínculos (RR-19, RR-95 a RR-100); se comprueba al COMMIT.
/**
 * @brief Revalida las evaluaciones al modificar sus asociaciones
 * con los recorridos de respaldo.
 * @restriction RR-19, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las evaluaciones afectadas conserven un
 * recorrido de respaldo válido y satisfagan las restricciones
 * derivadas de dicho recorrido.
 *
 * @see tf_evaluacion_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_respaldada_por_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON respaldada_por
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- Qué hace: Al insertar, modificar o borrar en evalua_hito: revisa las reglas de la evaluación cuando cambian ella o sus vínculos (RR-19, RR-95 a RR-100); se comprueba al COMMIT.
/**
 * @brief Revalida las evaluaciones al modificar sus asociaciones
 * con hitos patrimoniales.
 * @restriction RR-95, RR-97, RR-100
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la exclusividad del objetivo, la existencia
 * de un paso histórico por el hito y la ausencia de evaluaciones
 * duplicadas sobre el mismo objetivo dentro del recorrido.
 *
 * @see tf_evaluacion_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_evalua_hito_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON evalua_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- Qué hace: Al insertar, modificar o borrar en evalua_ruta: revisa las reglas de la evaluación cuando cambian ella o sus vínculos (RR-19, RR-95 a RR-100); se comprueba al COMMIT.
/**
 * @brief Revalida las evaluaciones al modificar sus asociaciones
 * con rutas turísticas.
 * @restriction RR-95, RR-96, RR-100
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la exclusividad del objetivo, la correspondencia
 * con un recorrido completado de la ruta y la ausencia de otra
 * evaluación de ruta respaldada por el mismo recorrido.
 *
 * @see tf_evaluacion_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_evalua_ruta_evaluacion
    AFTER INSERT OR UPDATE OR DELETE ON evalua_ruta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_evaluacion_relaciones();

-- Qué hace: Revisa que las evaluaciones sigan siendo válidas si cambia el recorrido que las respalda (RR-96 a RR-100).
/**
 * @brief Revalida las evaluaciones respaldadas por los recorridos
 * afectados por una modificación.
 * @restriction RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @details Recupera los identificadores de recorrido correspondientes
 * a OLD y NEW según el evento que activa la función.
 *
 * Consulta respaldada_por para identificar las evaluaciones
 * relacionadas con los recorridos afectados.
 *
 * Recorre los códigos de evaluación mediante un ciclo FOR,
 * ordenándolos por codigo_resena para establecer un orden
 * determinista de comprobación.
 *
 * Cada evaluación se comprueba mediante fn_verificar_evaluacion().
 * De esta forma, las modificaciones del recorrido, su ruta o sus
 * pasos históricos no eluden las restricciones de las evaluaciones
 * previamente publicadas.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_evaluacion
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

    -- Revalida las evaluaciones de los recorridos afectados en orden de código.
    FOR v_codigo IN
        SELECT codigo_resena FROM respaldada_por
        WHERE id_recorrido IN (v_anterior, v_actual)
        ORDER BY codigo_resena
    LOOP
        PERFORM fn_verificar_evaluacion(v_codigo);
    END LOOP;
    RETURN NULL;
END;
$$;

-- Qué hace: Al modificar en recorrido: revisa que las evaluaciones sigan siendo válidas si cambia el recorrido que las respalda (RR-96 a RR-100); se comprueba al COMMIT.
/**
 * @brief Revalida las evaluaciones cuando se modifica su recorrido
 * de respaldo.
 * @restriction RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @event UPDATE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que los cambios en el estado, fechas o identidad
 * del recorrido no invaliden las evaluaciones previamente publicadas.
 *
 * La evaluación diferida permite comprobar el resultado de las
 * modificaciones y cascadas al finalizar la transacción.
 *
 * @see tf_recorrido_verificar_evaluaciones
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_evaluaciones
    AFTER UPDATE ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_verificar_evaluaciones();

-- Qué hace: Al modificar o borrar en sobre: revisa que las evaluaciones sigan siendo válidas si cambia el recorrido que las respalda (RR-96 a RR-100); se comprueba al COMMIT.
/**
 * @brief Revalida las evaluaciones cuando se modifica o elimina
 * la asociación de un recorrido con su ruta turística.
 * @restriction RR-96, RR-100
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las evaluaciones de ruta continúen
 * respaldadas por un recorrido correspondiente a la ruta evaluada.
 *
 * @see tf_recorrido_verificar_evaluaciones
 */
CREATE CONSTRAINT TRIGGER tg_sobre_evaluaciones
    AFTER UPDATE OR DELETE ON sobre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_verificar_evaluaciones();

-- Qué hace: Al modificar o borrar en transita: revisa que las evaluaciones sigan siendo válidas si cambia el recorrido que las respalda (RR-96 a RR-100); se comprueba al COMMIT.
/**
 * @brief Revalida las evaluaciones cuando se modifican o eliminan
 * los pasos históricos de un recorrido.
 * @restriction RR-97, RR-100
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las evaluaciones de hitos continúen
 * respaldadas por pasos registrados en el recorrido correspondiente.
 *
 * @note La comprobación utiliza transita, no la secuencia actual
 * de hitos que conforman la ruta turística.
 *
 * @see tf_recorrido_verificar_evaluaciones
 */
CREATE CONSTRAINT TRIGGER tg_transita_evaluaciones
    AFTER UPDATE OR DELETE ON transita
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_verificar_evaluaciones();

-- Qué hace: Crea la evaluación respaldada por un recorrido terminado del visitante de la sesión (RR-19, RR-98, RR-99).
/**
 * @brief Crea una evaluación de experiencia respaldada por un
 * recorrido perteneciente al visitante actual.
 * @restriction RR-19, RR-98, RR-99
 *
 * @param p_recorrido Identificador del recorrido de respaldo (INTEGER).
 *
 * @param p_calificacion Puntuación general asignada a la experiencia
 * turística (INTEGER), comprendida entre 1 y 5.
 *
 * @param p_seguridad Puntuación de seguridad percibida (INTEGER),
 * comprendida entre 1 y 5.
 *
 * @param p_opinion Opinión textual registrada por el visitante (TEXT).
 *
 * @return VARCHAR. Código generado para la evaluación, compuesto
 * por 30 caracteres hexadecimales.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre El recorrido debe pertenecer al visitante actual y haber
 * finalizado.
 *
 * @details Recupera el recorrido mediante realiza y comprueba
 * que pertenezca al visitante identificado desde el contexto
 * transaccional.
 *
 * Bloquea el recorrido mediante FOR NO KEY UPDATE y su asociación
 * en realiza mediante FOR SHARE.
 *
 * Genera el código de la evaluación a partir de un UUID aleatorio.
 * La fecha de emisión se obtiene mediante statement_timestamp()
 * convertido a la fecha local de Venezuela.
 *
 * La marca recorrido_verificado se deriva del estado completado
 * del recorrido y no se recibe como parámetro.
 *
 * Registra la evaluación en evaluacion_experiencia y su asociación
 * con el recorrido en respaldada_por.
 *
 * @post La evaluación y su recorrido de respaldo quedan registrados
 * dentro de la transacción. El procedimiento que invoca esta función
 * debe incorporar el objetivo correspondiente antes de completar
 * la publicación.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no
 * corresponde a un visitante válido o el recorrido no le pertenece.
 *
 * @exception check_violation (23514) Si el recorrido no ha finalizado
 * o se incumplen las restricciones declarativas de la evaluación.
 *
 * @exception unique_violation (23505) Si el código generado coincide
 * con una evaluación existente.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp. La identidad del visitante se obtiene
 * mediante fn_visitante_actual().
 *
 * @note Función auxiliar de publicación. No determina por sí sola
 * el objetivo definitivo de la evaluación ni ejecuta un COMMIT.
 *
 * @see fn_visitante_actual
 * @see sp_publicar_evaluacion_ruta
 * @see sp_publicar_evaluacion_hito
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

    -- Genera el código y deriva los atributos de emisión y verificación.
    v_codigo:=substr(replace(gen_random_uuid()::text,'-',''),1,30);
    INSERT INTO evaluacion_experiencia VALUES(v_codigo,p_calificacion,p_seguridad,p_opinion,(statement_timestamp() AT TIME ZONE 'America/Caracas')::date,v_recorrido.estado_recorrido='completado');

    -- RR-19: establece el recorrido que respalda la evaluación.
    INSERT INTO respaldada_por VALUES(v_codigo,p_recorrido);
    RETURN v_codigo;
END;
$$;

-- Qué hace: Publica la evaluación de una ruta que el visitante completó (RR-96).
/**
 * @brief Publica una evaluación sobre una ruta turística respaldada
 * por un recorrido completado del visitante actual.
 * @restriction RR-19, RR-95, RR-96, RR-98, RR-99, RR-100
 *
 * @param p_recorrido Identificador del recorrido de respaldo (INTEGER).
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta turística evaluada (VARCHAR).
 * @param p_calificacion Puntuación general entre 1 y 5 (INTEGER).
 * @param p_seguridad Puntuación de seguridad entre 1 y 5 (INTEGER).
 * @param p_opinion Opinión textual del visitante (TEXT).
 *
 * @param[out] p_codigo Código generado para la evaluación (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre El recorrido debe pertenecer al visitante actual, estar
 * completado y corresponder a la ruta evaluada.
 *
 * @details Crea la evaluación y establece su recorrido de respaldo
 * mediante fn_nueva_evaluacion().
 *
 * Registra la ruta evaluada en evalua_ruta utilizando su clave
 * natural compuesta.
 *
 * Ejecuta explícitamente fn_verificar_evaluacion() para comprobar
 * la integridad de la evaluación antes de finalizar el procedimiento,
 * sin depender exclusivamente de los constraint triggers diferidos.
 *
 * @post Si la operación y las restricciones de la transacción se
 * satisfacen, queda registrada una evaluación de ruta respaldada
 * por el recorrido proporcionado.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no
 * corresponde a un visitante válido o el recorrido no le pertenece.
 *
 * @exception check_violation (23514) Si el recorrido no está
 * completado, no corresponde a la ruta, ya existe una evaluación
 * de ruta para dicho recorrido o se incumplen otras restricciones.
 *
 * @exception foreign_key_violation (23503) Si la ruta indicada
 * no existe.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * Delega la comprobación de identidad y propiedad del recorrido
 * en fn_nueva_evaluacion().
 *
 * @note El procedimiento participa en la transacción del llamador.
 * No ejecuta un COMMIT propio.
 *
 * @see fn_nueva_evaluacion
 * @see fn_verificar_evaluacion
 */
CREATE PROCEDURE sp_publicar_evaluacion_ruta(p_recorrido INTEGER,p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR,
    p_calificacion INTEGER,p_seguridad INTEGER,p_opinion TEXT,OUT p_codigo VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    p_codigo:=fn_nueva_evaluacion(p_recorrido,p_calificacion,p_seguridad,p_opinion);

    -- RR-95 y RR-96: establece la ruta como objetivo de la evaluación.
    INSERT INTO evalua_ruta VALUES(p_codigo,p_estado,p_municipio,p_ruta);

    -- Comprueba la integridad de la evaluación completa.
    PERFORM fn_verificar_evaluacion(p_codigo);
END;
$$;

-- Qué hace: Publica la evaluación de un hito por el que el visitante pasó (RR-97).
/**
 * @brief Publica una evaluación sobre un hito patrimonial visitado
 * durante un recorrido terminado del visitante actual.
 * @restriction RR-19, RR-95, RR-97, RR-98, RR-99, RR-100
 *
 * @param p_recorrido Identificador del recorrido de respaldo (INTEGER).
 * @param p_estado Estado al que pertenece el hito (VARCHAR).
 * @param p_municipio Municipio al que pertenece el hito (VARCHAR).
 * @param p_parroquia Parroquia al que pertenece el hito (VARCHAR).
 * @param p_hito Nombre del hito patrimonial evaluado (VARCHAR).
 * @param p_calificacion Puntuación general entre 1 y 5 (INTEGER).
 * @param p_seguridad Puntuación de seguridad entre 1 y 5 (INTEGER).
 * @param p_opinion Opinión textual del visitante (TEXT).
 *
 * @param[out] p_codigo Código generado para la evaluación (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre El recorrido debe pertenecer al visitante actual, haber
 * finalizado y contener un paso registrado por el hito evaluado.
 *
 * @details Crea la evaluación y establece su recorrido de respaldo
 * mediante fn_nueva_evaluacion().
 *
 * Registra el hito evaluado en evalua_hito utilizando su clave
 * territorial compuesta.
 *
 * Ejecuta explícitamente fn_verificar_evaluacion() para comprobar
 * la integridad de la evaluación antes de finalizar el procedimiento.
 *
 * A diferencia de la evaluación de ruta, se admite un recorrido
 * abandonado siempre que haya finalizado y contenga un paso
 * histórico por el hito evaluado.
 *
 * @post Si la operación y las restricciones de la transacción se
 * satisfacen, queda registrada una evaluación del hito respaldada
 * por el recorrido proporcionado.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no
 * corresponde a un visitante válido o el recorrido no le pertenece.
 *
 * @exception check_violation (23514) Si el recorrido no ha
 * finalizado, no contiene un paso por el hito, ya existe una
 * evaluación del mismo hito para dicho recorrido o se incumplen
 * otras restricciones de integridad.
 *
 * @exception foreign_key_violation (23503) Si el hito indicado
 * no existe.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * Delega la comprobación de identidad y propiedad del recorrido
 * en fn_nueva_evaluacion().
 *
 * @note El procedimiento participa en la transacción del llamador.
 * No ejecuta un COMMIT propio.
 *
 * @see fn_nueva_evaluacion
 * @see fn_verificar_evaluacion
 */
CREATE PROCEDURE sp_publicar_evaluacion_hito(p_recorrido INTEGER,p_estado VARCHAR,p_municipio VARCHAR,p_parroquia VARCHAR,p_hito VARCHAR,
    p_calificacion INTEGER,p_seguridad INTEGER,p_opinion TEXT,OUT p_codigo VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    p_codigo:=fn_nueva_evaluacion(p_recorrido,p_calificacion,p_seguridad,p_opinion);

    -- RR-95 y RR-97: establece el hito como objetivo de la evaluación.
    INSERT INTO evalua_hito VALUES(p_codigo,p_estado,p_municipio,p_parroquia,p_hito);

    -- Comprueba la integridad de la evaluación completa.
    PERFORM fn_verificar_evaluacion(p_codigo);
END;
$$;

/**
 * @brief Identifica las evaluaciones de ruta previamente publicadas
 * para cada recorrido.
 * @restriction RR-96, RR-100
 *
 * @details Une evalua_ruta con respaldada_por mediante codigo_resena
 * para obtener el identificador del recorrido y el código de su
 * evaluación de ruta.
 *
 * Permite comprobar si un recorrido ya respalda una evaluación
 * de ruta al construir las opciones de publicación.
 *
 * @note Vista convencional que sustituye una consulta auxiliar
 * correlacionada, conforme a las convenciones académicas del proyecto.
 *
 * @security Vista de uso interno, sin concesiones directas de
 * privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_objetivos_evaluacion
 */
CREATE VIEW v_evaluacion_ruta_recorrido AS
SELECT bp.id_recorrido, e.codigo_resena
FROM evalua_ruta e
JOIN respaldada_por bp USING(codigo_resena);

/**
 * @brief Identifica las evaluaciones de hitos previamente publicadas
 * para cada recorrido.
 * @restriction RR-97, RR-100
 *
 * @details Une evalua_hito con respaldada_por mediante codigo_resena.
 * Recupera el identificador del recorrido, la clave territorial
 * completa del hito y el código de la evaluación.
 *
 * Permite determinar si un hito ya fue evaluado mediante el mismo
 * recorrido de respaldo.
 *
 * @note La clave territorial completa distingue hitos homónimos
 * ubicados en diferentes divisiones territoriales.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see v_recorrido_hitos_evaluables
 */
CREATE VIEW v_evaluacion_hito_recorrido AS
SELECT bp.id_recorrido, e.nombre_estado, e.nombre_municipio, e.nombre_parroquia, e.nombre_hito, e.codigo_resena
FROM evalua_hito e
JOIN respaldada_por bp USING(codigo_resena);

/**
 * @brief Agrupa los hitos transitados durante cada recorrido y
 * determina su elegibilidad para una nueva evaluación.
 * @restriction RR-97, RR-100
 *
 * @details Recupera los pasos históricos registrados en transita
 * y el estado del recorrido correspondiente.
 *
 * Incorpora mediante LEFT JOIN las evaluaciones existentes de
 * cada hito utilizando v_evaluacion_hito_recorrido.
 *
 * Agrupa los registros mediante id_recorrido y construye un
 * arreglo JSONB de objetos con las siguientes propiedades:
 *
 * - nombre_estado: Estado del hito.
 * - nombre_municipio: Municipio del hito.
 * - nombre_parroquia: Parroquia del hito.
 * - nombre_hito: Nombre del hito patrimonial.
 * - fecha_hora_paso: Instante registrado del paso por el hito.
 * - elegible: Indica si el recorrido ha finalizado y el hito
 *   todavía no ha sido evaluado mediante dicho recorrido.
 * - codigo_resena: Código de la evaluación existente, cuando
 *   corresponde.
 *
 * Los elementos se ordenan por fecha y hora de paso, seguidas
 * de los componentes de la clave territorial.
 *
 * @note Utiliza los pasos históricos y no la secuencia actual
 * de la ruta. La elegibilidad representa el resultado de una
 * consulta y debe comprobarse nuevamente al publicar.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see v_evaluacion_hito_recorrido
 * @see fn_consultar_objetivos_evaluacion
 */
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

-- Qué hace: Lista los recorridos del visitante y qué rutas e hitos puede evaluar todavía.
/**
 * @brief Consulta los recorridos del visitante actual y determina
 * las rutas e hitos que pueden ser evaluados.
 * @restriction RR-96, RR-97, RR-100
 *
 * @return JSONB. Arreglo de recorridos con las siguientes propiedades:
 *
 * - id_recorrido: Identificador del recorrido.
 * - fecha_hora_inicio: Fecha y hora de inicio.
 * - fecha_hora_fin: Fecha y hora de finalización.
 * - estado_recorrido: Estado registrado del recorrido.
 * - ruta: Objeto con la clave natural de la ruta, su elegibilidad
 *   y el código de su evaluación existente, cuando corresponde.
 * - hitos: Arreglo de hitos transitados, sus fechas de paso,
 *   elegibilidad y evaluaciones existentes.
 *
 * Devuelve un arreglo vacío cuando el visitante no posee recorridos
 * que satisfagan las relaciones consultadas.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 *
 * @details Recupera los recorridos asociados al visitante mediante
 * realiza y sus rutas correspondientes mediante sobre.
 *
 * Incorpora las evaluaciones de ruta existentes y los hitos evaluables
 * mediante LEFT JOIN con las vistas auxiliares.
 *
 * Una ruta es elegible cuando el recorrido está completado y
 * todavía no posee una evaluación de ruta.
 *
 * Los hitos son elegibles cuando el recorrido ha finalizado y
 * no existe una evaluación previa del mismo hito respaldada
 * por dicho recorrido.
 *
 * Incluye los recorridos en curso para informar su estado, pero
 * no los presenta como objetivos elegibles para publicación.
 *
 * Ordena los recorridos por fecha de inicio descendente y, en
 * caso de coincidencia, por identificador descendente.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un visitante válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * Restringe la consulta a los recorridos pertenecientes al visitante
 * identificado mediante fn_visitante_actual().
 *
 * @note Implementa la consulta de objetivos correspondiente a HU-22.
 * Los resultados reflejan el estado observado durante la consulta.
 * La publicación vuelve a comprobar la pertenencia y las restricciones
 * bajo los bloqueos correspondientes.
 *
 * Las vistas auxiliares permiten construir el resultado mediante
 * JOIN y agregaciones, evitando subconsultas en la lista SELECT
 * y asociaciones mediante LEFT JOIN LATERAL.
 *
 * @see fn_visitante_actual
 * @see v_evaluacion_ruta_recorrido
 * @see v_recorrido_hitos_evaluables
 * @see sp_publicar_evaluacion_ruta
 * @see sp_publicar_evaluacion_hito
 */
CREATE FUNCTION fn_consultar_objetivos_evaluacion()
RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR := fn_visitante_actual();
    v_objetivos JSONB;
BEGIN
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