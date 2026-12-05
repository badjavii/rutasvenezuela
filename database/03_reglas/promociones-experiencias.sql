-- ============================================================
/**
 * @file database/03_reglas/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Reglas y operaciones de promociones experiencias.
 * @note Plantilla pendiente; no acredita implementación.
 */
-- ============================================================

-- 03_reglas/promociones-experiencias.sql · Responsable: Valeria Loreto
-- Spec: specs/actors-commerce/promociones-experiencias/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Al confirmar, cada experiencia debe conservar sus vínculos obligatorios.
CREATE FUNCTION fn_verificar_experiencia(p_titulo varchar, p_fecha date) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    ruta transcurre%ROWTYPE;
    hito_incluido incluye%ROWTYPE;
BEGIN
    PERFORM FROM experiencia_turistica WHERE titulo=p_titulo AND fecha_activacion=p_fecha FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- RR-69, RR-70 y RR-71
    IF NOT EXISTS (SELECT FROM promueve WHERE titulo=p_titulo AND fecha_activacion=p_fecha) THEN
        RAISE EXCEPTION 'RR-69: falta el comercio promotor' USING ERRCODE='23514';
    END IF;
    IF NOT EXISTS (SELECT FROM dirige WHERE titulo=p_titulo AND fecha_activacion=p_fecha) THEN
        RAISE EXCEPTION 'RR-70: falta el guía' USING ERRCODE='23514';
    END IF;
    SELECT * INTO ruta FROM transcurre WHERE titulo=p_titulo AND fecha_activacion=p_fecha;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'RR-71: falta la ruta' USING ERRCODE='23514';
    END IF;

    -- RR-126. Mantener bloqueada la fila que acredita el tipo o visibilidad de la ruta.
    PERFORM FROM ruta_fija WHERE (nombre_estado,nombre_municipio,nombre_ruta) =
        (ruta.nombre_estado,ruta.nombre_municipio,ruta.nombre_ruta) FOR SHARE;
    IF NOT FOUND THEN
        PERFORM FROM ruta_dinamica WHERE (nombre_estado,nombre_municipio,nombre_ruta) =
            (ruta.nombre_estado,ruta.nombre_municipio,ruta.nombre_ruta) AND visibilidad='pública' FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'RR-126: la ruta debe ser fija o dinámica pública' USING ERRCODE='23514';
        END IF;
    END IF;

    -- RR-125. Proteger también la pertenencia de cada hito a esa ruta.
    FOR hito_incluido IN SELECT * FROM incluye WHERE titulo=p_titulo AND fecha_activacion=p_fecha LOOP
        PERFORM FROM conforma WHERE (estado_ruta,municipio_ruta,nombre_ruta) =
            (ruta.nombre_estado,ruta.nombre_municipio,ruta.nombre_ruta)
            AND (estado_hito,municipio_hito,parroquia_hito,nombre_hito) =
            (hito_incluido.nombre_estado,hito_incluido.nombre_municipio,
             hito_incluido.nombre_parroquia,hito_incluido.nombre_hito) FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'RR-125: el hito debe pertenecer a la ruta' USING ERRCODE='23514';
        END IF;
    END LOOP;
    -- FOUND indica si el bucle anterior encontró algún hito.
    IF NOT FOUND AND NOT EXISTS (SELECT FROM incluye_comercio WHERE titulo=p_titulo AND fecha_activacion=p_fecha) THEN
        RAISE EXCEPTION 'RR-124: falta un hito o un comercio incluido' USING ERRCODE='23514';
    END IF;
END;
$$;

CREATE FUNCTION tf_experiencia_vinculos() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM fn_verificar_experiencia(OLD.titulo, OLD.fecha_activacion);
    END IF;
    IF TG_OP='INSERT' OR (TG_OP='UPDATE' AND (OLD.titulo,OLD.fecha_activacion)
        IS DISTINCT FROM (NEW.titulo,NEW.fecha_activacion)) THEN
        PERFORM fn_verificar_experiencia(NEW.titulo, NEW.fecha_activacion);
    END IF;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_experiencia_turistica_vinculos
AFTER INSERT OR UPDATE OR DELETE ON experiencia_turistica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

CREATE CONSTRAINT TRIGGER tg_promueve_vinculos
AFTER INSERT OR UPDATE OR DELETE ON promueve
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

CREATE CONSTRAINT TRIGGER tg_dirige_vinculos
AFTER INSERT OR UPDATE OR DELETE ON dirige
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

CREATE CONSTRAINT TRIGGER tg_transcurre_vinculos
AFTER INSERT OR UPDATE OR DELETE ON transcurre
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

CREATE CONSTRAINT TRIGGER tg_incluye_vinculos
AFTER INSERT OR UPDATE OR DELETE ON incluye
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

CREATE CONSTRAINT TRIGGER tg_incluye_comercio_vinculos
AFTER INSERT OR UPDATE OR DELETE ON incluye_comercio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- RR-125/126 también deben cumplirse si se modifica la ruta después de publicar.
CREATE FUNCTION tf_experiencias_de_ruta() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    estado varchar;
    municipio varchar;
    experiencia record;
BEGIN
    IF TG_TABLE_NAME='conforma' THEN
        estado := OLD.estado_ruta;
        municipio := OLD.municipio_ruta;
    ELSE
        estado := OLD.nombre_estado;
        municipio := OLD.nombre_municipio;
    END IF;
    FOR experiencia IN SELECT titulo,fecha_activacion FROM transcurre
        WHERE (nombre_estado,nombre_municipio,nombre_ruta)=(estado,municipio,OLD.nombre_ruta)
        ORDER BY titulo,fecha_activacion LOOP
        PERFORM fn_verificar_experiencia(experiencia.titulo,experiencia.fecha_activacion);
    END LOOP;
    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER tg_conforma_experiencias
AFTER UPDATE OR DELETE ON conforma
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_experiencias
AFTER UPDATE OR DELETE ON ruta_dinamica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

CREATE CONSTRAINT TRIGGER tg_ruta_fija_experiencias
AFTER UPDATE OR DELETE ON ruta_fija
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();
