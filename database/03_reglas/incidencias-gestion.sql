-- 03_reglas/incidencias-gestion.sql · Responsable: Javier Otero
-- Spec: specs/territory-heritage/incidencias-gestion/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-18, RR-84, RR-85, RR-87/88 (estado y verificación), RR-89 y RR-92.
-- La pertenencia de las cuentas a los tipos de actor y la competencia institucional
-- se comprueban al integrar las tablas de identidad. RR-85 también se verifica al
-- modificar CONECTA.
CREATE FUNCTION fn_verificar_incidencia(p_reporte INTEGER) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_incidencia incidencia%ROWTYPE;
    v_hito BOOLEAN;
    v_tramos INTEGER;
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

END;
$$;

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

CREATE CONSTRAINT TRIGGER tg_incidencia_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON incidencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

CREATE CONSTRAINT TRIGGER tg_genera_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON genera
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

CREATE CONSTRAINT TRIGGER tg_afecta_hito_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

CREATE CONSTRAINT TRIGGER tg_afecta_tramo_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_tramo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

CREATE CONSTRAINT TRIGGER tg_cierra_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON cierra
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

CREATE CONSTRAINT TRIGGER tg_prorroga_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON prorroga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

CREATE CONSTRAINT TRIGGER tg_verifica_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON verifica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- RR-85: eliminar o cambiar una conexión puede quitar el único vecino de un
-- tramo afectado. Se comprueba el estado final, también durante las cascadas.
CREATE FUNCTION tf_conecta_verificar_incidencias() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
BEGIN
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

CREATE CONSTRAINT TRIGGER tg_conecta_incidencias
    AFTER UPDATE OR DELETE ON conecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_conecta_verificar_incidencias();
