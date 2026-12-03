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
    SELECT EXISTS (SELECT 1 FROM afecta_hito WHERE numero_reporte = p_reporte) INTO v_hito;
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
    SELECT EXISTS (SELECT 1 FROM cuenta_funcionario WHERE id_cuenta=v_cuenta),
           EXISTS (SELECT 1 FROM cuenta_visitante WHERE id_cuenta=v_cuenta)
           OR EXISTS (SELECT 1 FROM cuenta_guia WHERE id_cuenta=v_cuenta),
           EXISTS (SELECT 1 FROM verifica WHERE numero_reporte=p_reporte)
        INTO v_funcionario,v_visitante_guia,v_verificada;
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
CREATE FUNCTION tf_incidencia_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM fn_verificar_incidencia(OLD.numero_reporte);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        PERFORM fn_verificar_incidencia(NEW.numero_reporte);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_incidencia_incidencia
CREATE CONSTRAINT TRIGGER tg_incidencia_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON incidencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_genera_incidencia
CREATE CONSTRAINT TRIGGER tg_genera_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON genera
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_afecta_hito_incidencia
CREATE CONSTRAINT TRIGGER tg_afecta_hito_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_afecta_tramo_incidencia
CREATE CONSTRAINT TRIGGER tg_afecta_tramo_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_tramo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_cierra_incidencia
CREATE CONSTRAINT TRIGGER tg_cierra_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON cierra
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_prorroga_incidencia
CREATE CONSTRAINT TRIGGER tg_prorroga_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON prorroga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- ------------------------------------------
-- Trigger: tg_verifica_incidencia
CREATE CONSTRAINT TRIGGER tg_verifica_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON verifica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- RR-85: eliminar o cambiar una conexión puede quitar el único vecino de un
-- tramo afectado. Se comprueba el estado final, también durante las cascadas.
-- ------------------------------------------
-- Rutina: tf_conecta_verificar_incidencias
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
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_conecta_incidencias
CREATE CONSTRAINT TRIGGER tg_conecta_incidencias
    AFTER UPDATE OR DELETE ON conecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_conecta_verificar_incidencias();

-- RR-86 a RR-88: revalidar incidencias cuando cambia el tipo de la cuenta.
-- ------------------------------------------
-- Rutina: tf_actor_verificar_incidencias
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
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- ------------------------------------------
-- Trigger: tg_cuenta_guia_incidencias
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- ------------------------------------------
-- Trigger: tg_cuenta_funcionario_incidencias
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- RR-90: revalidar cierres al cambiar la adscripción o competencia.
-- ------------------------------------------
-- Rutina: tf_competencia_verificar_cierres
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
CREATE CONSTRAINT TRIGGER tg_pertenece_a_cierres
    AFTER UPDATE OR DELETE ON pertenece_a
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_competencia_verificar_cierres();
-- ------------------------------------------
-- Trigger: tg_competencia_cierres
CREATE CONSTRAINT TRIGGER tg_competencia_cierres
    AFTER UPDATE OR DELETE ON competencia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_competencia_verificar_cierres();

-- RR-91: fecha explícita para pruebas deterministas. Solo cambia activa/vencida.
-- La fecha límite es inclusiva. Se bloquea el reporte antes de leer prórrogas.
-- ------------------------------------------
-- Rutina: fn_actualizar_vencimientos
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
CREATE FUNCTION fn_sincronizar_incidencias() RETURNS INTEGER
LANGUAGE sql SET search_path = rutasvzla, pg_temp AS $$
    SELECT fn_actualizar_vencimientos((statement_timestamp() AT TIME ZONE 'America/Caracas')::date);
$$;
