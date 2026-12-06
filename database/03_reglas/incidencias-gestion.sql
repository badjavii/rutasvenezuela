-- ============================================================
/**
 * @file database/03_reglas/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de incidencias gestion.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 * @spec SDD-TP-02
 * @note Las firmas y el SQL de esta fase conservan su implementación original.
 */
-- ============================================================

-- ==========================================
-- 03_reglas/incidencias-gestion.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/incidencias-gestion/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-18, RR-84, RR-85, RR-87/88 (estado y verificación), RR-89 y RR-92.
-- RR-86 a RR-90: tipos de cuenta y competencia institucional.
-- RR-85 también se verifica al modificar CONECTA.
-- ------------------------------------------
-- Rutina: fn_verificar_incidencia
-- ------------------------------------------------------------
/**
 * @brief Comprueba la coherencia relacional y temporal de un reporte de incidencia.
 * @spec SDD-TP-02
 * @restriction RR-84, RR-18, RR-85, RR-87, RR-88, RR-89, RR-92, RR-86, RR-90
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: incidencia, afecta_hito, afecta_tramo, genera, tramo,
 * conecta, verifica, cierra, prorroga, cuenta_funcionario, cuenta_visitante, cuenta_guia,
 * pertenece_a, competencia.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @exception check_violation RR-84: la incidencia debe afectar un hito o tramos, no ambos;
 * RR-18: la incidencia requiere una cuenta generadora; RR-85: cada tramo afectado debe
 * conectarse con otro afectado; RR-87: una preliminar no puede tener verificación ni cierre;
 * entre otras condiciones.
 *
 * @note Documentación previa conservada:
 * param[in] p_reporte Número identificador de la incidencia.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de regla de integridad.
 * rr RR-84, RR-18, RR-85, RR-87, RR-88, RR-89, RR-92, RR-86, RR-90
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION fn_verificar_incidencia(p_reporte INTEGER) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_incidencia incidencia%ROWTYPE;
    v_hito BOOLEAN;
    v_tramos INTEGER;
    v_cuenta INTEGER;
    v_funcionario BOOLEAN;
    v_visitante_guia BOOLEAN;
    v_verificada BOOLEAN;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte = p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    PERFORM 1 FROM afecta_hito WHERE numero_reporte = p_reporte;
    v_hito := FOUND;
    SELECT count(*) INTO v_tramos FROM afecta_tramo WHERE numero_reporte = p_reporte;
    IF v_hito = (v_tramos > 0) THEN
        RAISE EXCEPTION 'RR-84: la incidencia debe afectar un hito o tramos, no ambos' USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM genera WHERE numero_reporte = p_reporte) THEN
        RAISE EXCEPTION 'RR-18: la incidencia requiere una cuenta generadora' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-85: compartir el bloqueo de los tramos con el trigger de CONECTA.
    -- Una lectura posterior al bloqueo ve la conexión confirmada bajo READ COMMITTED.
    IF v_tramos > 1 THEN
        PERFORM 1 FROM tramo t
        WHERE EXISTS (SELECT 1 FROM afecta_tramo a WHERE a.numero_reporte=p_reporte
            AND (a.nombre_estado,a.nombre_municipio,a.nombre_via,a.numero_tramo)
              =(t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo))
        ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo
        FOR NO KEY UPDATE OF t;
    END IF;
    IF v_tramos > 1 AND EXISTS (
        SELECT 1 FROM afecta_tramo a WHERE a.numero_reporte = p_reporte
        AND NOT EXISTS (
            SELECT 1 FROM afecta_tramo b JOIN conecta c ON (
                ((c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen) = (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
                 AND (c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino) = (b.nombre_estado, b.nombre_municipio, b.nombre_via, b.numero_tramo))
                OR
                ((c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino) = (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
                 AND (c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen) = (b.nombre_estado, b.nombre_municipio, b.nombre_via, b.numero_tramo))
            )
            WHERE b.numero_reporte = p_reporte
              AND (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo) <> (b.nombre_estado, b.nombre_municipio, b.nombre_via, b.numero_tramo)
        )
    ) THEN
        RAISE EXCEPTION 'RR-85: cada tramo afectado debe conectarse con otro afectado' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-87 y RR-88: parte independiente del tipo de cuenta.
    IF v_incidencia.estado_operativo = 'preliminar' AND (
        EXISTS (SELECT 1 FROM verifica WHERE numero_reporte = p_reporte)
        OR EXISTS (SELECT 1 FROM cierra WHERE numero_reporte = p_reporte)
    ) THEN
        RAISE EXCEPTION 'RR-87: una preliminar no puede tener verificación ni cierre'
            USING ERRCODE = 'check_violation';
    END IF;
    IF v_incidencia.estado_operativo = 'descartada'
       AND NOT EXISTS (SELECT 1 FROM verifica WHERE numero_reporte = p_reporte) THEN
        RAISE EXCEPTION 'RR-88: una descartada requiere verificación'
            USING ERRCODE = 'check_violation';
    END IF;

    IF (v_incidencia.estado_operativo = 'resuelta') <> EXISTS (SELECT 1 FROM cierra WHERE numero_reporte = p_reporte) THEN
        RAISE EXCEPTION 'RR-89: una incidencia resuelta requiere cierre y viceversa' USING ERRCODE = 'check_violation';
    END IF;

    IF EXISTS (SELECT 1 FROM prorroga WHERE numero_reporte = p_reporte AND
        (nueva_fecha <= v_incidencia.fecha_estimada_resolucion OR v_incidencia.estado_operativo IN ('preliminar', 'descartada'))) THEN
        RAISE EXCEPTION 'RR-92: prórroga no válida' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-86 a RR-88: el origen se deriva de las relaciones de cuenta, no del cliente.
    SELECT id_cuenta INTO v_cuenta FROM genera WHERE numero_reporte=p_reporte;
    PERFORM 1 FROM cuenta_funcionario WHERE id_cuenta=v_cuenta;
    v_funcionario := FOUND;
    PERFORM 1 FROM cuenta_visitante WHERE id_cuenta=v_cuenta;
    v_visitante_guia := FOUND;
    IF NOT v_visitante_guia THEN
        PERFORM 1 FROM cuenta_guia WHERE id_cuenta=v_cuenta;
        v_visitante_guia := FOUND;
    END IF;
    PERFORM 1 FROM verifica WHERE numero_reporte=p_reporte;
    v_verificada := FOUND;
    IF NOT (v_funcionario OR v_visitante_guia) THEN
        RAISE EXCEPTION 'RR-86: la cuenta generadora debe ser de visitante, guía o funcionario' USING ERRCODE='check_violation';
    END IF;
    IF v_incidencia.estado_operativo='preliminar' AND NOT v_visitante_guia THEN
        RAISE EXCEPTION 'RR-87: una preliminar debe ser generada por visitante o guía' USING ERRCODE='check_violation';
    END IF;
    IF (v_visitante_guia AND v_incidencia.estado_operativo <> 'preliminar' AND NOT v_verificada)
        OR (v_funcionario AND v_verificada) THEN
        RAISE EXCEPTION 'RR-88: verificación incompatible con el actor generador' USING ERRCODE='check_violation';
    END IF;

    -- RR-90: el funcionario que cierra debe tener competencia sobre el objetivo.
    IF EXISTS (
        SELECT 1 FROM cierra ci
        WHERE ci.numero_reporte=p_reporte
          AND NOT EXISTS (
            SELECT 1 FROM pertenece_a pa JOIN competencia co USING (rif_institucional)
            WHERE pa.cedula_funcionario=ci.cedula_funcionario
              AND (EXISTS (SELECT 1 FROM afecta_hito ah WHERE ah.numero_reporte=p_reporte
                          AND (ah.nombre_estado,ah.nombre_municipio)=(co.nombre_estado,co.nombre_municipio))
                OR EXISTS (SELECT 1 FROM afecta_tramo at WHERE at.numero_reporte=p_reporte
                          AND (at.nombre_estado,at.nombre_municipio)=(co.nombre_estado,co.nombre_municipio)))
          )
    ) THEN
        RAISE EXCEPTION 'RR-90: el funcionario de cierre carece de competencia territorial' USING ERRCODE='check_violation';
    END IF;

END;
$$;

-- ------------------------------------------
-- Rutina: tf_incidencia_relaciones
-- ------------------------------------------------------------
/**
 * @brief Revalida las incidencias relacionadas con las versiones OLD y NEW.
 * @spec SDD-TP-02
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_incidencia. Distingue el evento
 * mediante TG_OP y las versiones OLD/NEW cuando están presentes.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_incidencia
 */
CREATE FUNCTION tf_incidencia_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_incidencia(OLD.numero_reporte);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_incidencia(NEW.numero_reporte);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_incidencia_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en incidencia.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_incidencia_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON incidencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_genera_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en genera.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_genera_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON genera
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_afecta_hito_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en afecta_hito.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_afecta_hito_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_afecta_tramo_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en afecta_tramo.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_afecta_tramo_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_tramo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_cierra_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en cierra.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_cierra_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON cierra
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_prorroga_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en prorroga.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_prorroga_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON prorroga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_verifica_incidencia
/**
 * @brief Ejecuta tf_incidencia_relaciones ante cambios en verifica.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_verifica_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON verifica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- RR-85: eliminar o cambiar una conexión puede quitar el único vecino de un
-- tramo afectado. Se comprueba el estado final, también durante las cascadas.
-- ------------------------------------------
-- Rutina: tf_conecta_verificar_incidencias
-- ------------------------------------------------------------
/**
 * @brief Aplica la comprobación de conecta verificar incidencias al evento de disparo.
 * @spec SDD-TP-02
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: tramo, afecta_tramo. Delega comprobaciones o cálculos en
 * fn_verificar_incidencia. Incluye procesamiento iterativo.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_incidencia
 *
 * @note Documentación previa conservada:
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION tf_conecta_verificar_incidencias() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
BEGIN
    -- El bloqueo común también protege contra incidencias todavía no visibles.
    PERFORM 1 FROM tramo t
    WHERE (t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo)
        IN ((OLD.estado_origen,OLD.municipio_origen,OLD.via_origen,OLD.tramo_origen),
            (OLD.estado_destino,OLD.municipio_destino,OLD.via_destino,OLD.tramo_destino))
    ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo
    FOR NO KEY UPDATE OF t;
    FOR v_reporte IN
        SELECT DISTINCT numero_reporte
        FROM afecta_tramo
        WHERE (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
              IN ((OLD.estado_origen, OLD.municipio_origen, OLD.via_origen, OLD.tramo_origen),
                  (OLD.estado_destino, OLD.municipio_destino, OLD.via_destino, OLD.tramo_destino))
        ORDER BY numero_reporte
    LOOP
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_conecta_incidencias
/**
 * @brief Ejecuta tf_conecta_verificar_incidencias ante cambios en conecta.
 * @spec SDD-TP-02
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_conecta_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_conecta_incidencias
    AFTER UPDATE OR DELETE ON conecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_conecta_verificar_incidencias();

-- RR-86 a RR-88: revalidar incidencias cuando cambia el tipo de la cuenta.
-- ------------------------------------------
-- Rutina: tf_actor_verificar_incidencias
-- ------------------------------------------------------------
/**
 * @brief Aplica la comprobación de actor verificar incidencias al evento de disparo.
 * @spec SDD-TP-02
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: genera. Delega comprobaciones o cálculos en
 * fn_verificar_incidencia. Distingue el evento mediante TG_OP y las versiones OLD/NEW cuando
 * están presentes. Incluye procesamiento iterativo.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_incidencia
 *
 * @note Documentación previa conservada:
 * rr RR-90, RR-91
 * transaction Participa en la transacción del invocador.
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION tf_actor_verificar_incidencias() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_anterior INTEGER;
    v_actual INTEGER;
    v_reporte INTEGER;
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN v_anterior:=OLD.id_cuenta; END IF;
    IF TG_OP IN ('INSERT','UPDATE') THEN v_actual:=NEW.id_cuenta; END IF;
    FOR v_reporte IN SELECT numero_reporte FROM genera
        WHERE id_cuenta IN (v_anterior,v_actual) ORDER BY numero_reporte
    LOOP
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END $$;

-- ------------------------------------------
-- Trigger: tg_cuenta_visitante_incidencias
/**
 * @brief Ejecuta tf_actor_verificar_incidencias ante cambios en cuenta_visitante.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_actor_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- ------------------------------------------
-- Trigger: tg_cuenta_guia_incidencias
/**
 * @brief Ejecuta tf_actor_verificar_incidencias ante cambios en cuenta_guia.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_actor_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- ------------------------------------------
-- Trigger: tg_cuenta_funcionario_incidencias
/**
 * @brief Ejecuta tf_actor_verificar_incidencias ante cambios en cuenta_funcionario.
 * @spec SDD-TP-02
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_actor_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- RR-90: revalidar cierres al cambiar la adscripción o competencia.
-- ------------------------------------------
-- Rutina: tf_competencia_verificar_cierres
/**
 * @brief Aplica la comprobación de competencia verificar cierres al evento de disparo.
 * @spec SDD-TP-02
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: cierra. Delega comprobaciones o cálculos en
 * fn_verificar_incidencia. Incluye procesamiento iterativo.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_incidencia
 */
CREATE FUNCTION tf_competencia_verificar_cierres() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
BEGIN
    FOR v_reporte IN SELECT numero_reporte FROM cierra ORDER BY numero_reporte LOOP
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END $$;

-- ------------------------------------------
-- Trigger: tg_pertenece_a_cierres
/**
 * @brief Ejecuta tf_competencia_verificar_cierres ante cambios en pertenece_a.
 * @spec SDD-TP-02
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_competencia_verificar_cierres
 */
CREATE CONSTRAINT TRIGGER tg_pertenece_a_cierres
    AFTER UPDATE OR DELETE ON pertenece_a
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_competencia_verificar_cierres();
-- ------------------------------------------
-- Trigger: tg_competencia_cierres
/**
 * @brief Ejecuta tf_competencia_verificar_cierres ante cambios en competencia.
 * @spec SDD-TP-02
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_competencia_verificar_cierres
 */
CREATE CONSTRAINT TRIGGER tg_competencia_cierres
    AFTER UPDATE OR DELETE ON competencia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_competencia_verificar_cierres();

-- RR-91: fecha explícita para pruebas deterministas. Solo cambia activa/vencida.
-- La fecha límite es inclusiva. Se bloquea el reporte antes de leer prórrogas.
-- ------------------------------------------
-- Rutina: fn_actualizar_vencimientos
/**
 * @brief Actualizar vencimientos.
 * @spec SDD-TP-02
 * @restriction RR-91
 * @param p_fecha Fecha u hora de la operación (DATE).
 * @return INTEGER. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: incidencia, prorroga. Escrituras declaradas: UPDATE
 * incidencia. Incluye procesamiento iterativo.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @exception null_value_not_allowed RR-91: fecha de evaluación obligatoria.
 */
CREATE FUNCTION fn_actualizar_vencimientos(p_fecha DATE) RETURNS INTEGER
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
    v_estado VARCHAR(30);
    v_limite DATE;
    v_nuevo VARCHAR(30);
    v_cambios INTEGER:=0;
BEGIN
    IF p_fecha IS NULL THEN
        RAISE EXCEPTION 'RR-91: fecha de evaluación obligatoria' USING ERRCODE='null_value_not_allowed';
    END IF;
    FOR v_reporte IN SELECT numero_reporte FROM incidencia
        WHERE estado_operativo IN ('activa','vencida') ORDER BY numero_reporte
    LOOP
        SELECT estado_operativo,fecha_estimada_resolucion INTO v_estado,v_limite
        FROM incidencia WHERE numero_reporte=v_reporte FOR NO KEY UPDATE;
        IF NOT FOUND OR v_estado NOT IN ('activa','vencida') THEN CONTINUE; END IF;
        SELECT greatest(v_limite,max(nueva_fecha)) INTO v_limite
        FROM prorroga WHERE numero_reporte=v_reporte;
        v_nuevo:=CASE WHEN v_limite>=p_fecha THEN 'activa' ELSE 'vencida' END;
        IF v_estado<>v_nuevo THEN
            UPDATE incidencia SET estado_operativo=v_nuevo WHERE numero_reporte=v_reporte;
            v_cambios:=v_cambios+1;
        END IF;
    END LOOP;
    RETURN v_cambios;
END $$;

-- Punto de entrada del job. La fecha es la de Venezuela, no la zona del servidor.
-- ------------------------------------------
-- Rutina: fn_sincronizar_incidencias
/**
 * @brief Sincroniza los estados de incidencias sujetos a vencimiento.
 * @spec SDD-TP-02
 * @return INTEGER. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Delega comprobaciones o cálculos en fn_actualizar_vencimientos.
 * @see fn_actualizar_vencimientos
 */
CREATE FUNCTION fn_sincronizar_incidencias() RETURNS INTEGER
LANGUAGE sql SET search_path = rutasvzla, pg_temp AS $$
    SELECT fn_actualizar_vencimientos((statement_timestamp() AT TIME ZONE 'America/Caracas')::date);
$$;

-- ==========================================
-- HU-19/20/36/37: operaciones de incidencias.
-- ==========================================
-- RR-91: consultar el estado vigente aun entre ejecuciones del job.
-- ------------------------------------------------------------
/**
 * @brief Determina el estado efectivo de la incidencia según sus plazos.
 * @spec SDD-TP-02
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_limite limite (DATE).
 * @return VARCHAR. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: prorroga.
 *
 * @note Documentación previa conservada:
 * brief Calcula el estado efectivo a partir de la fecha estimada y las prórrogas.
 * param[in] p_reporte Número identificador de la incidencia.
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_limite Valor de limite utilizado en la operación.
 * return Resultado de tipo VARCHAR.
 */
CREATE FUNCTION fn_estado_incidencia_vigente(p_reporte INTEGER,p_estado VARCHAR,p_limite DATE) RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_prorroga DATE;
BEGIN
    IF p_estado NOT IN ('activa','vencida') THEN
        RETURN p_estado;
    END IF;
    -- La última prórroga, si tiene, extiende la fecha estimada.
    SELECT max(nueva_fecha) INTO v_prorroga FROM prorroga WHERE numero_reporte=p_reporte;
    IF greatest(p_limite,v_prorroga) >= (statement_timestamp() AT TIME ZONE 'America/Caracas')::date THEN
        RETURN 'activa';
    END IF;
    RETURN 'vencida';
END;
$$;

-- Territorio afectado sin duplicados: puede tener un hito o varios tramos.
-- ------------------------------------------------------------
/**
 * @brief Obtiene los municipios de los elementos afectados por la incidencia.
 * @spec SDD-TP-02
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @return TABLE(nombre_estado VARCHAR,nombre_municipio VARCHAR). Resultado según los
 * parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: afecta_hito, afecta_tramo.
 *
 * @note Documentación previa conservada:
 * param[in] p_reporte Número identificador de la incidencia.
 * return Resultado de tipo TABLE(nombre_estado VARCHAR,nombre_municipio VARCHAR).
 */
CREATE FUNCTION fn_territorio_incidencia(p_reporte INTEGER)
RETURNS TABLE(nombre_estado VARCHAR,nombre_municipio VARCHAR)
LANGUAGE sql STABLE SET search_path = rutasvzla, pg_temp AS $$
    SELECT h.nombre_estado,h.nombre_municipio FROM afecta_hito h WHERE h.numero_reporte=p_reporte
    UNION
    SELECT t.nombre_estado,t.nombre_municipio FROM afecta_tramo t WHERE t.numero_reporte=p_reporte;
$$;

-- Competencia para verificar/prorrogar/cerrar. RR-90 exige al menos un
-- municipio afectado; se aplica provisionalmente el mismo alcance a HU-20/36.
-- Se bloquean las filas que acreditan competencia durante las escrituras.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la competencia territorial del funcionario para la incidencia.
 * @spec SDD-TP-02
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @return VARCHAR. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: pertenece_a, competencia, fn_territorio_incidencia. Delega
 * comprobaciones o cálculos en fn_funcionario_actual, fn_territorio_incidencia.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Comprueba identidad mediante fn_funcionario_actual.
 * @exception insufficient_privilege Funcionario sin competencia territorial.
 * @see fn_funcionario_actual
 * @see fn_territorio_incidencia
 *
 * @note Documentación previa conservada:
 * brief Resuelve la identidad del funcionario y verifica su competencia.
 * param[in] p_reporte Número identificador de la incidencia.
 * return Resultado de tipo VARCHAR.
 * throws 42501: autorización insuficiente.
 * security Comprueba identidad o autorización mediante fn_funcionario_actual.
 */
CREATE FUNCTION fn_funcionario_competente(p_reporte INTEGER) RETURNS VARCHAR
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_funcionario VARCHAR := fn_funcionario_actual();
BEGIN
    PERFORM 1 FROM pertenece_a pa JOIN competencia co USING(rif_institucional)
        JOIN fn_territorio_incidencia(p_reporte) t USING(nombre_estado,nombre_municipio)
    WHERE pa.cedula_funcionario=v_funcionario FOR SHARE OF pa,co;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Funcionario sin competencia territorial' USING ERRCODE='insufficient_privilege';
    END IF;
    RETURN v_funcionario;
END;
$$;

-- HU-19: el número lo asigna el gestor. La cuenta nunca es un parámetro.
-- El objetivo se transporta mediante un objeto hito o un array de tramos.
-- ------------------------------------------------------------
/**
 * @brief Registra el reporte y sus objetivos; deriva el estado inicial de la identidad del
 * actor.
 * @spec SDD-TP-02
 * @param p_deteccion deteccion (TIMESTAMP).
 * @param p_estimada estimada (DATE).
 * @param p_severidad severidad (VARCHAR).
 * @param p_narrativa narrativa (TEXT).
 * @param p_hito Nombre del hito patrimonial (JSONB).
 * @param p_tramos tramos (JSONB).
 * @param[out] p_reporte Número identificador del reporte (INTEGER).
 * @details Orígenes consultados: fn_guia_actual, jsonb_to_recordset. Escrituras declaradas:
 * INSERT INTO incidencia; INSERT INTO genera; INSERT INTO afecta_hito; INSERT INTO
 * afecta_tramo; UPDATE incidencia. Delega comprobaciones o cálculos en fn_cuenta_actual,
 * fn_visitante_actual, fn_guia_actual, fn_funcionario_actual, fn_verificar_incidencia,
 * fn_funcionario_competente, fn_estado_incidencia_vigente.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_cuenta_actual, fn_visitante_actual, fn_guia_actual,
 * fn_funcionario_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception insufficient_privilege Rol no autorizado.
 * @exception invalid_parameter_value Formato del objetivo inválido.
 * @see fn_cuenta_actual
 * @see fn_visitante_actual
 * @see fn_guia_actual
 * @see fn_funcionario_actual
 * @see fn_verificar_incidencia
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 *
 * @note Documentación previa conservada:
 * brief Registra el reporte y sus objetivos; deriva el estado inicial de la identidad del
 * actor.
 * param[in] p_deteccion Valor de deteccion utilizado en la operación.
 * param[in] p_estimada Valor de estimada utilizado en la operación.
 * param[in] p_severidad Valor de severidad utilizado en la operación.
 * param[in] p_narrativa Valor de narrativa utilizado en la operación.
 * param[in] p_hito Valor de hito utilizado en la operación.
 * param[in] p_tramos Tramos afectados por el reporte.
 * param[out] p_reporte Valor generado por el procedimiento.
 * throws 42501: autorización insuficiente.
 * throws 22023: parámetro no válido.
 * security Comprueba identidad o autorización mediante fn_cuenta_actual, fn_visitante_actual,
 * fn_guia_actual, fn_funcionario_actual, fn_funcionario_competente.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_reportar_incidencia(p_deteccion TIMESTAMP,p_estimada DATE,p_severidad VARCHAR,
    p_narrativa TEXT,p_hito JSONB,p_tramos JSONB,OUT p_reporte INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta INTEGER := fn_cuenta_actual();
    v_estado VARCHAR;
BEGIN
    CASE current_setting('role',true)
        WHEN 'rol_visitante' THEN PERFORM fn_visitante_actual(); v_estado:='preliminar';
        WHEN 'rol_guia' THEN PERFORM 1 FROM fn_guia_actual(); v_estado:='preliminar';
        WHEN 'rol_funcionario' THEN PERFORM fn_funcionario_actual(); v_estado:='activa';
        ELSE RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE='insufficient_privilege';
    END CASE;
    IF p_tramos IS NULL OR jsonb_typeof(p_tramos)<>'array'
       OR (p_hito IS NOT NULL AND jsonb_typeof(p_hito)<>'object') THEN
        RAISE EXCEPTION 'Formato del objetivo inválido' USING ERRCODE='invalid_parameter_value';
    END IF;
    -- Registrar datos o asociaciones en incidencia.
    INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
        VALUES(p_deteccion,p_severidad,p_narrativa,v_estado,p_estimada) RETURNING numero_reporte INTO p_reporte;
    -- Registrar datos o asociaciones en genera.
    INSERT INTO genera VALUES(p_reporte,v_cuenta);
    IF p_hito IS NOT NULL THEN
        -- Registrar datos o asociaciones en afecta_hito.
        INSERT INTO afecta_hito VALUES(p_reporte,p_hito->>'nombre_estado',p_hito->>'nombre_municipio',
            p_hito->>'nombre_parroquia',p_hito->>'nombre_hito');
    END IF;
    -- Registrar datos o asociaciones en afecta_tramo.
    INSERT INTO afecta_tramo
        SELECT p_reporte,t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo
        FROM jsonb_to_recordset(p_tramos) t(nombre_estado VARCHAR,nombre_municipio VARCHAR,nombre_via VARCHAR,numero_tramo INTEGER);
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_incidencia(p_reporte);
    IF v_estado='activa' THEN
        -- Comprobar la identidad o competencia del actor.
        PERFORM fn_funcionario_competente(p_reporte);
        -- Actualizar incidencia dentro de la transacción.
        UPDATE incidencia SET estado_operativo=fn_estado_incidencia_vigente(p_reporte,v_estado,p_estimada)
        WHERE numero_reporte=p_reporte;
    END IF;
END;
$$;

-- HU-20/36/37: listar solo incidencias de competencia institucional.
-- Se devuelve estado efectivo y se omite la identidad del generador.
-- ------------------------------------------------------------
/**
 * @brief Consultar incidencias.
 * @spec SDD-TP-02
 * @return SETOF incidencia. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: incidencia, pertenece_a, competencia,
 * fn_territorio_incidencia. Delega comprobaciones o cálculos en fn_funcionario_actual,
 * fn_estado_incidencia_vigente, fn_territorio_incidencia.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_funcionario_actual. Fija search_path a rutasvzla, pg_temp.
 * @note La fase 04 asigna rv_reader como propietario; las lecturas de competencia e
 * incidencia quedan sujetas a RLS.
 * @see fn_funcionario_actual
 * @see fn_estado_incidencia_vigente
 * @see fn_territorio_incidencia
 *
 * @note Documentación previa conservada:
 * return Resultado de tipo SETOF incidencia.
 * security Comprueba identidad o autorización mediante fn_funcionario_actual.
 */
CREATE FUNCTION fn_consultar_incidencias() RETURNS SETOF incidencia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_funcionario VARCHAR := fn_funcionario_actual();
BEGIN
    RETURN QUERY SELECT i.numero_reporte,i.fecha_hora_deteccion,i.nivel_severidad,i.narrativa_evento,
        fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)::varchar(30),
        i.fecha_estimada_resolucion,i.fecha_cierre
    FROM incidencia i
    WHERE EXISTS (SELECT 1 FROM pertenece_a pa JOIN competencia co USING(rif_institucional)
        JOIN fn_territorio_incidencia(i.numero_reporte) t USING(nombre_estado,nombre_municipio)
        WHERE pa.cedula_funcionario=v_funcionario)
    ORDER BY i.numero_reporte;
END;
$$;

-- HU-20: una preliminar solo puede verificarse una vez.
-- ------------------------------------------------------------
/**
 * @brief Confirma o descarta la incidencia preliminar.
 * @spec SDD-TP-02
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @param p_confirmar confirmar (BOOLEAN).
 * @param p_severidad severidad (VARCHAR).
 * @details Orígenes consultados: incidencia. Escrituras declaradas: INSERT INTO verifica;
 * UPDATE incidencia. Delega comprobaciones o cálculos en fn_funcionario_competente,
 * fn_estado_incidencia_vigente, fn_verificar_incidencia.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception no_data_found Incidencia inexistente.
 * @exception check_violation Solo se verifica una preliminar.
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 * @see fn_verificar_incidencia
 *
 * @note Documentación previa conservada:
 * brief Confirma o descarta la incidencia preliminar.
 * param[in] p_reporte Número identificador de la incidencia.
 * param[in] p_confirmar Valor de confirmar utilizado en la operación.
 * param[in] p_severidad Valor de severidad utilizado en la operación.
 * throws P0002: registro inexistente.
 * throws 23514: incumplimiento de regla de integridad.
 * security Comprueba identidad o autorización mediante fn_funcionario_competente.
 * transaction Participa en la transacción del invocador.
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_verificar_incidencia(p_reporte INTEGER,p_confirmar BOOLEAN,p_severidad VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_incidencia incidencia%ROWTYPE; v_funcionario VARCHAR;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte=p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Incidencia inexistente' USING ERRCODE='no_data_found'; END IF;
    v_funcionario:=fn_funcionario_competente(p_reporte);
    IF v_incidencia.estado_operativo<>'preliminar' OR p_confirmar IS NULL THEN
        RAISE EXCEPTION 'Solo se verifica una preliminar' USING ERRCODE='check_violation';
    END IF;
    -- Registrar datos o asociaciones en verifica.
    INSERT INTO verifica VALUES(p_reporte,v_funcionario);
    -- Actualizar incidencia dentro de la transacción.
    UPDATE incidencia SET nivel_severidad=CASE WHEN p_confirmar THEN coalesce(p_severidad,nivel_severidad) ELSE nivel_severidad END,
        estado_operativo=CASE WHEN p_confirmar THEN fn_estado_incidencia_vigente(p_reporte,'activa',fecha_estimada_resolucion) ELSE 'descartada' END
    WHERE numero_reporte=p_reporte;
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_incidencia(p_reporte);
END;
$$;

-- HU-36: fecha superior al mayor plazo vigente, con justificación.
-- ------------------------------------------------------------
/**
 * @brief Registra una prórroga posterior al plazo vigente.
 * @spec SDD-TP-02
 * @restriction RR-92
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @param p_fecha Fecha u hora de la operación (DATE).
 * @param p_justificacion justificacion (TEXT).
 * @details Orígenes consultados: incidencia, prorroga. Escrituras declaradas: INSERT INTO
 * prorroga; UPDATE incidencia. Delega comprobaciones o cálculos en fn_funcionario_competente,
 * fn_estado_incidencia_vigente, fn_verificar_incidencia.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception no_data_found Incidencia inexistente.
 * @exception check_violation RR-92: prórroga no válida.
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 * @see fn_verificar_incidencia
 *
 * @note Documentación previa conservada:
 * brief Registra una prórroga posterior al plazo vigente.
 * param[in] p_reporte Número identificador de la incidencia.
 * param[in] p_fecha Valor de fecha utilizado en la operación.
 * param[in] p_justificacion Justificación de la prórroga.
 * throws P0002: registro inexistente.
 * throws 23514: incumplimiento de regla de integridad.
 * rr RR-92
 * security Comprueba identidad o autorización mediante fn_funcionario_competente.
 * transaction Participa en la transacción del invocador.
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_prorrogar_incidencia(p_reporte INTEGER,p_fecha DATE,p_justificacion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_incidencia incidencia%ROWTYPE; v_limite DATE;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte=p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Incidencia inexistente' USING ERRCODE='no_data_found'; END IF;
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_funcionario_competente(p_reporte);
    SELECT greatest(v_incidencia.fecha_estimada_resolucion,max(nueva_fecha)) INTO v_limite FROM prorroga WHERE numero_reporte=p_reporte;
    IF v_incidencia.estado_operativo NOT IN ('activa','vencida') OR p_fecha IS NULL OR p_fecha<=v_limite
       OR p_justificacion IS NULL OR btrim(p_justificacion)='' THEN
        RAISE EXCEPTION 'RR-92: prórroga no válida' USING ERRCODE='check_violation';
    END IF;
    -- Registrar datos o asociaciones en prorroga.
    INSERT INTO prorroga VALUES(p_reporte,p_fecha,p_justificacion);
    -- Actualizar incidencia dentro de la transacción.
    UPDATE incidencia SET estado_operativo=fn_estado_incidencia_vigente(p_reporte,estado_operativo,fecha_estimada_resolucion)
    WHERE numero_reporte=p_reporte;
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_incidencia(p_reporte);
END;
$$;

-- HU-37: cerrar solo una activa efectiva, con fecha local del gestor.
-- ------------------------------------------------------------
/**
 * @brief Registra el cierre de una incidencia activa por un funcionario competente.
 * @spec SDD-TP-02
 * @param p_reporte Número identificador del reporte (INTEGER).
 * @details Orígenes consultados: incidencia. Escrituras declaradas: INSERT INTO cierra;
 * UPDATE incidencia. Delega comprobaciones o cálculos en fn_funcionario_competente,
 * fn_estado_incidencia_vigente, fn_verificar_incidencia.
 * @note Bloqueos explícitos de filas: FOR NO KEY UPDATE. Se mantienen según la transacción
 * del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @exception no_data_found Incidencia inexistente.
 * @exception check_violation Solo se cierra una incidencia activa.
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 * @see fn_verificar_incidencia
 *
 * @note Documentación previa conservada:
 * brief Registra el cierre de una incidencia activa por un funcionario competente.
 * param[in] p_reporte Número identificador de la incidencia.
 * throws P0002: registro inexistente.
 * throws 23514: incumplimiento de regla de integridad.
 * security Comprueba identidad o autorización mediante fn_funcionario_competente.
 * transaction Participa en la transacción del invocador.
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_cerrar_incidencia(p_reporte INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_incidencia incidencia%ROWTYPE; v_funcionario VARCHAR;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte=p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Incidencia inexistente' USING ERRCODE='no_data_found'; END IF;
    v_funcionario:=fn_funcionario_competente(p_reporte);
    IF fn_estado_incidencia_vigente(p_reporte,v_incidencia.estado_operativo,v_incidencia.fecha_estimada_resolucion)<>'activa' THEN
        RAISE EXCEPTION 'Solo se cierra una incidencia activa' USING ERRCODE='check_violation';
    END IF;
    -- Registrar al funcionario responsable del cierre.
    INSERT INTO cierra VALUES(p_reporte,v_funcionario);
    -- Actualizar incidencia dentro de la transacción.
    UPDATE incidencia SET estado_operativo='resuelta',fecha_cierre=(statement_timestamp() AT TIME ZONE 'America/Caracas')::date WHERE numero_reporte=p_reporte;
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_incidencia(p_reporte);
END;
$$;

-- ============================================================
-- V09 y V12: contratos de lectura para la presentación
-- ============================================================
/**
 * @brief Recupera claves públicas de hitos y tramos para reportar incidencias.
 * @spec SDD-TP-02
 * @return JSONB. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: fn_guia_actual, hito, tramo. Delega comprobaciones o
 * cálculos en fn_visitante_actual, fn_guia_actual, fn_funcionario_actual. Agrega registros en
 * JSONB.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual, fn_guia_actual, fn_funcionario_actual.
 * Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 Rol no autorizado.
 * @see fn_visitante_actual
 * @see fn_guia_actual
 * @see fn_funcionario_actual
 *
 * @note Documentación previa conservada:
 * brief Recupera claves públicas de hitos y tramos para reportar incidencias.
 * return JSONB de objetivos; no incluye cuentas, propiedad ni datos privados.
 * security Valida el actor generador; la competencia territorial se comprueba
 * nuevamente en la escritura, incluso cuando se seleccionan varios tramos.
 * hu HU-19
 */
CREATE FUNCTION fn_consultar_objetivos_incidencia() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_hitos JSONB;
    v_tramos JSONB;
BEGIN
    CASE current_setting('role',true)
        WHEN 'rol_visitante' THEN PERFORM fn_visitante_actual();
        WHEN 'rol_guia' THEN PERFORM 1 FROM fn_guia_actual();
        WHEN 'rol_funcionario' THEN PERFORM fn_funcionario_actual();
        ELSE RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE='42501';
    END CASE;
    SELECT coalesce(jsonb_agg(jsonb_build_object(
        'nombre_estado',h.nombre_estado,'nombre_municipio',h.nombre_municipio,
        'nombre_parroquia',h.nombre_parroquia,'nombre_hito',h.nombre_hito)
        ORDER BY h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito),'[]'::jsonb)
    INTO v_hitos FROM hito h;
    SELECT coalesce(jsonb_agg(jsonb_build_object(
        'nombre_estado',t.nombre_estado,'nombre_municipio',t.nombre_municipio,
        'nombre_via',t.nombre_via,'numero_tramo',t.numero_tramo)
        ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo),'[]'::jsonb)
    INTO v_tramos FROM tramo t;
    RETURN jsonb_build_object('hitos',v_hitos,'tramos',v_tramos);
END;
$$;

/**
 * @brief Recupera incidencias competentes con objetivo y plazo efectivo.
 * @spec SDD-TP-02
 * @return JSONB. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: fn_consultar_incidencias, prorroga, afecta_hito,
 * afecta_tramo. Delega comprobaciones o cálculos en fn_consultar_incidencias. Agrega
 * registros en JSONB. Incluye procesamiento iterativo.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @note La fase 04 asigna rv_reader como propietario; las lecturas de competencia e
 * incidencia quedan sujetas a RLS.
 * @see fn_consultar_incidencias
 *
 * @note Documentación previa conservada:
 * brief Recupera incidencias competentes con objetivo y plazo efectivo.
 * return JSONB de reportes autorizados, sin identidad del generador.
 * security Reutiliza fn_consultar_incidencias, que filtra por competencia.
 * hu HU-20, HU-36, HU-37
 * rr RR-90, RR-91, RR-92
 */
CREATE FUNCTION fn_detalle_incidencias_gestion() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_detalle JSONB := '[]'::jsonb;
    v_prorroga DATE;
    v_hito JSONB;
    v_tramos JSONB;
    i RECORD;
BEGIN
    -- Una incidencia a la vez (fn_consultar_incidencias ya filtra por competencia);
    -- cada dato con su SELECT … INTO, sin subconsultas en el SELECT. La función es de
    -- rv_reader y lee las tablas directamente, así que la política RLS sigue aplicando.
    FOR i IN SELECT * FROM fn_consultar_incidencias() c ORDER BY c.numero_reporte LOOP
        SELECT max(p.nueva_fecha) INTO v_prorroga FROM prorroga p WHERE p.numero_reporte=i.numero_reporte;
        SELECT to_jsonb(h)-'numero_reporte' INTO v_hito FROM afecta_hito h WHERE h.numero_reporte=i.numero_reporte;
        SELECT coalesce(jsonb_agg(to_jsonb(t)-'numero_reporte'
            ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo),'[]'::jsonb)
        INTO v_tramos FROM afecta_tramo t WHERE t.numero_reporte=i.numero_reporte;
        v_detalle := v_detalle || jsonb_build_array(to_jsonb(i) || jsonb_build_object(
            'fecha_limite',greatest(i.fecha_estimada_resolucion,v_prorroga),
            'hito',v_hito,
            'tramos',v_tramos));
    END LOOP;
    RETURN v_detalle;
END;
$$;
