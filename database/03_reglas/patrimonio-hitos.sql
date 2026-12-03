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
    SELECT EXISTS (SELECT 1 FROM abre
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito)
        INTO v_tiene_horario;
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
CREATE FUNCTION tf_hito_verificar_relaciones() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        PERFORM fn_verificar_hito(OLD.nombre_estado, OLD.nombre_municipio,
                                  OLD.nombre_parroquia, OLD.nombre_hito);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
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
