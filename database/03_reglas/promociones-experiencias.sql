-- ============================================================
/**
 * @file database/03_reglas/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Reglas y operaciones de promociones experiencias.
 * @spec SDD-AC-04
 */
-- ============================================================

-- 03_reglas/promociones-experiencias.sql · Responsable: Valeria Loreto
-- Spec: specs/actors-commerce/promociones-experiencias/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Al confirmar, cada experiencia debe conservar sus vínculos obligatorios.
/**
 * @brief Comprueba las participaciones y destinos de una experiencia turística.
 * @spec SDD-AC-04
 * @restriction RR-69, RR-70, RR-71, RR-126, RR-125, RR-124
 * @param p_titulo titulo (varchar).
 * @param p_fecha Fecha u hora (date).
 * @return void. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: experiencia_turistica, promueve, dirige, transcurre,
 * ruta_fija, ruta_dinamica, incluye, conforma, incluye_comercio.
 * @note Bloqueos de filas: FOR NO KEY UPDATE, FOR SHARE. Se conservan según la transacción
 * del llamador.
 * @exception 23514 RR-69: falta el comercio promotor; RR-70: falta el guía; RR-71: falta la
 * ruta; RR-126: la ruta debe ser fija o dinámica pública; entre otras condiciones.
 */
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

/**
 * @brief Experiencia vinculos.
 * @spec SDD-AC-04
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_experiencia. Distingue eventos
 * mediante TG_OP y versiones OLD/NEW.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_verificar_experiencia
 */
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

/**
 * @brief Ejecuta tf_experiencia_vinculos ante cambios en experiencia_turistica.
 * @spec SDD-AC-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencia_vinculos
 */
CREATE CONSTRAINT TRIGGER tg_experiencia_turistica_vinculos
AFTER INSERT OR UPDATE OR DELETE ON experiencia_turistica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

/**
 * @brief Ejecuta tf_experiencia_vinculos ante cambios en promueve.
 * @spec SDD-AC-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencia_vinculos
 */
CREATE CONSTRAINT TRIGGER tg_promueve_vinculos
AFTER INSERT OR UPDATE OR DELETE ON promueve
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

/**
 * @brief Ejecuta tf_experiencia_vinculos ante cambios en dirige.
 * @spec SDD-AC-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencia_vinculos
 */
CREATE CONSTRAINT TRIGGER tg_dirige_vinculos
AFTER INSERT OR UPDATE OR DELETE ON dirige
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

/**
 * @brief Ejecuta tf_experiencia_vinculos ante cambios en transcurre.
 * @spec SDD-AC-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencia_vinculos
 */
CREATE CONSTRAINT TRIGGER tg_transcurre_vinculos
AFTER INSERT OR UPDATE OR DELETE ON transcurre
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

/**
 * @brief Ejecuta tf_experiencia_vinculos ante cambios en incluye.
 * @spec SDD-AC-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencia_vinculos
 */
CREATE CONSTRAINT TRIGGER tg_incluye_vinculos
AFTER INSERT OR UPDATE OR DELETE ON incluye
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

/**
 * @brief Ejecuta tf_experiencia_vinculos ante cambios en incluye_comercio.
 * @spec SDD-AC-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencia_vinculos
 */
CREATE CONSTRAINT TRIGGER tg_incluye_comercio_vinculos
AFTER INSERT OR UPDATE OR DELETE ON incluye_comercio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- RR-125/126 también deben cumplirse si se modifica la ruta después de publicar.
/**
 * @brief Experiencias de ruta.
 * @spec SDD-AC-04
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: transcurre. Delega comprobaciones o cálculos en
 * fn_verificar_experiencia.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_verificar_experiencia
 */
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

/**
 * @brief Ejecuta tf_experiencias_de_ruta ante cambios en conforma.
 * @spec SDD-AC-04
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencias_de_ruta
 */
CREATE CONSTRAINT TRIGGER tg_conforma_experiencias
AFTER UPDATE OR DELETE ON conforma
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

/**
 * @brief Ejecuta tf_experiencias_de_ruta ante cambios en ruta_dinamica.
 * @spec SDD-AC-04
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencias_de_ruta
 */
CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_experiencias
AFTER UPDATE OR DELETE ON ruta_dinamica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

/**
 * @brief Ejecuta tf_experiencias_de_ruta ante cambios en ruta_fija.
 * @spec SDD-AC-04
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_experiencias_de_ruta
 */
CREATE CONSTRAINT TRIGGER tg_ruta_fija_experiencias
AFTER UPDATE OR DELETE ON ruta_fija
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

-- HU-32. Mostrar únicamente las promociones de la ruta elegida; ambos extremos son inclusivos.
-- RR-126. Son candidatas las rutas fijas y las dinámicas públicas, incluso si
-- todavía no tienen experiencias o si todas quedaron fuera de vigencia.
/**
 * @brief Rutas para promociones.
 * @spec SDD-AC-04
 * @return TABLE (nombre_estado varchar, nombre_municipio varchar, nombre_ruta varchar).
 * Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: ruta_fija, ruta_dinamica. Delega comprobaciones o cálculos
 * en fn_visitante_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_rutas_para_promociones()
RETURNS TABLE (nombre_estado varchar, nombre_municipio varchar, nombre_ruta varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY
        SELECT f.nombre_estado, f.nombre_municipio, f.nombre_ruta FROM ruta_fija f
        UNION ALL
        SELECT d.nombre_estado, d.nombre_municipio, d.nombre_ruta FROM ruta_dinamica d
        WHERE d.visibilidad='pública';
END;
$$;

/**
 * @brief Experiencias vigentes.
 * @spec SDD-AC-04
 * @param p_estado Nombre del estado (varchar).
 * @param p_municipio Nombre del municipio (varchar).
 * @param p_ruta Nombre de la ruta (varchar).
 * @return TABLE (titulo varchar, fecha_activacion date, descripcion text, precio_total
 * numeric, porcentaje_descuento numeric, cupo_maximo integer, codigo_promocional varchar).
 * Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: transcurre, experiencia_turistica. Delega comprobaciones o
 * cálculos en fn_visitante_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_experiencias_vigentes(p_estado varchar, p_municipio varchar, p_ruta varchar)
RETURNS TABLE (titulo varchar, fecha_activacion date, descripcion text, precio_total numeric,
               porcentaje_descuento numeric, cupo_maximo integer, codigo_promocional varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY
        SELECT e.titulo, e.fecha_activacion, e.descripcion, e.precio_total,
               e.porcentaje_descuento, e.cupo_maximo, e.codigo_promocional
        FROM transcurre AS t JOIN experiencia_turistica AS e USING (titulo,fecha_activacion)
        WHERE (t.nombre_estado,t.nombre_municipio,t.nombre_ruta)=(p_estado,p_municipio,p_ruta)
          AND (CURRENT_TIMESTAMP AT TIME ZONE 'America/Caracas')::date BETWEEN e.fecha_activacion AND e.fecha_vencimiento
        ORDER BY e.titulo, e.fecha_activacion;
END;
$$;

-- HU-18: la cuenta de la transacción identifica al promotor o al guía.
/**
 * @brief Actor experiencias.
 * @spec SDD-AC-04
 * @param[out] rif RIF de la entidad (varchar).
 * @param[out] rtn Registro turístico nacional (varchar).
 * @param[out] licencia Código de licencia (varchar).
 * @return record. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: fn_guia_actual. Delega comprobaciones o cálculos en
 * fn_comercio_actual, fn_guia_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_comercio_actual, fn_guia_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 Se requiere un comercio o un guía.
 * @see fn_comercio_actual
 * @see fn_guia_actual
 */
CREATE FUNCTION fn_actor_experiencias(OUT rif varchar, OUT rtn varchar, OUT licencia varchar)
RETURNS record LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    CASE current_setting('role')
        WHEN 'rol_comercio' THEN rif := fn_comercio_actual();
        WHEN 'rol_guia' THEN SELECT g.rtn, g.codigo_licencia INTO STRICT rtn, licencia FROM fn_guia_actual() g;
        ELSE RAISE EXCEPTION 'Se requiere un comercio o un guía' USING ERRCODE='42501';
    END CASE;
END;
$$;

-- Vistas de apoyo de V11, en vez de subconsultas en el SELECT y en el FROM. Sin GRANT:
-- solo las leen las funciones SECURITY DEFINER.
-- Las rutas que admiten experiencias: las fijas y las dinámicas públicas.
/**
 * @brief Expone la relación auxiliar de ruta para experiencia.
 * @spec SDD-AC-04
 * @details Vista convencional. Orígenes expresos: ruta_fija, ruta_dinamica.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_ruta_para_experiencia AS
SELECT nombre_estado,nombre_municipio,nombre_ruta FROM ruta_fija
UNION ALL
SELECT nombre_estado,nombre_municipio,nombre_ruta FROM ruta_dinamica WHERE visibilidad='pública';

-- Los hitos de cada ruta en orden de visita.
/**
 * @brief Expone la relación auxiliar de ruta paradas experiencia.
 * @spec SDD-AC-04
 * @details Vista convencional. Orígenes expresos: conforma. Agrupa filas por clave. Construye
 * agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_ruta_paradas_experiencia AS
SELECT c.estado_ruta,c.municipio_ruta,c.nombre_ruta,
    jsonb_agg(jsonb_build_array(c.estado_hito,c.municipio_hito,c.parroquia_hito,c.nombre_hito) ORDER BY c.orden) AS stops
FROM conforma c
GROUP BY c.estado_ruta,c.municipio_ruta,c.nombre_ruta;

-- Los hitos y los comercios incluidos en cada experiencia.
/**
 * @brief Expone la relación auxiliar de experiencia paradas.
 * @spec SDD-AC-04
 * @details Vista convencional. Orígenes expresos: incluye. Agrupa filas por clave. Construye
 * agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_experiencia_paradas AS
SELECT i.titulo,i.fecha_activacion,
    jsonb_agg(jsonb_build_array(i.nombre_estado,i.nombre_municipio,i.nombre_parroquia,i.nombre_hito)
        ORDER BY i.nombre_estado,i.nombre_municipio,i.nombre_parroquia,i.nombre_hito) AS stops
FROM incluye i
GROUP BY i.titulo,i.fecha_activacion;

/**
 * @brief Expone la relación auxiliar de experiencia servicios.
 * @spec SDD-AC-04
 * @details Vista convencional. Orígenes expresos: incluye_comercio, comercio. Agrupa filas
 * por clave. Construye agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_experiencia_servicios AS
SELECT i.titulo,i.fecha_activacion,jsonb_agg(s.razon_social ORDER BY s.razon_social) AS services
FROM incluye_comercio i JOIN comercio s USING(rif_juridico)
GROUP BY i.titulo,i.fecha_activacion;

/**
 * @brief Opciones experiencia.
 * @spec SDD-AC-04
 * @return jsonb. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: fn_actor_experiencias, comercio, guia,
 * v_ruta_para_experiencia, v_ruta_paradas_experiencia. Delega comprobaciones o cálculos en
 * fn_actor_experiencias. Agrega registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_actor_experiencias
 */
CREATE FUNCTION fn_opciones_experiencia() RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    actor record;
    comercios jsonb;
    guias jsonb;
    rutas jsonb;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    SELECT COALESCE(jsonb_agg(jsonb_build_object('id',rif_juridico,'name',razon_social) ORDER BY razon_social),'[]'::jsonb)
    INTO comercios FROM comercio;
    SELECT COALESCE(jsonb_agg(jsonb_build_array(rtn,codigo_licencia) ORDER BY rtn,codigo_licencia),'[]'::jsonb)
    INTO guias FROM guia;
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'key',jsonb_build_array(r.nombre_estado,r.nombre_municipio,r.nombre_ruta),
        'stops',COALESCE(p.stops,'[]'::jsonb))
        ORDER BY r.nombre_estado,r.nombre_municipio,r.nombre_ruta),'[]'::jsonb)
    INTO rutas
    FROM v_ruta_para_experiencia r
    LEFT JOIN v_ruta_paradas_experiencia p
        ON (p.estado_ruta,p.municipio_ruta,p.nombre_ruta)=(r.nombre_estado,r.nombre_municipio,r.nombre_ruta);
    RETURN jsonb_build_object(
        'ownMerchant',actor.rif,
        'ownGuide',CASE WHEN actor.rtn IS NOT NULL THEN jsonb_build_array(actor.rtn,actor.licencia) END,
        'merchants',comercios,
        'guides',guias,
        'routes',rutas);
END;
$$;

/**
 * @brief Mis experiencias.
 * @spec SDD-AC-04
 * @return SETOF jsonb. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: fn_actor_experiencias, experiencia_turistica, promueve,
 * comercio, dirige, transcurre, v_experiencia_paradas, v_experiencia_servicios. Delega
 * comprobaciones o cálculos en fn_actor_experiencias.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_actor_experiencias
 */
CREATE FUNCTION fn_mis_experiencias() RETURNS SETOF jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    RETURN QUERY SELECT to_jsonb(e) || jsonb_build_object(
        'merchant',c.razon_social,'guide',jsonb_build_array(d.rtn,d.codigo_licencia),
        'route',jsonb_build_array(t.nombre_estado,t.nombre_municipio,t.nombre_ruta),
        'stops',COALESCE(x.stops,'[]'::jsonb),
        'services',COALESCE(sv.services,'[]'::jsonb))
        FROM experiencia_turistica e JOIN promueve p USING(titulo,fecha_activacion)
        JOIN comercio c USING(rif_juridico) JOIN dirige d USING(titulo,fecha_activacion)
        JOIN transcurre t USING(titulo,fecha_activacion)
        LEFT JOIN v_experiencia_paradas x ON (x.titulo,x.fecha_activacion)=(e.titulo,e.fecha_activacion)
        LEFT JOIN v_experiencia_servicios sv ON (sv.titulo,sv.fecha_activacion)=(e.titulo,e.fecha_activacion)
        WHERE p.rif_juridico=actor.rif OR (d.rtn,d.codigo_licencia)=(actor.rtn,actor.licencia)
        ORDER BY e.fecha_activacion DESC,e.titulo;
END;
$$;

/**
 * @brief Registrar experiencia.
 * @spec SDD-AC-04
 * @param p_titulo titulo (varchar).
 * @param p_inicio inicio (date).
 * @param p_fin fin (date).
 * @param p_descripcion Descripción de la entidad (text).
 * @param p_precio precio (numeric).
 * @param p_cupo cupo (integer).
 * @param p_descuento descuento (numeric).
 * @param p_codigo Código identificador (varchar).
 * @param p_promotor promotor (varchar).
 * @param p_guia guia (jsonb).
 * @param p_ruta Nombre de la ruta (jsonb).
 * @param p_hitos hitos (jsonb).
 * @param p_servicios servicios (jsonb).
 * @details Orígenes consultados: fn_actor_experiencias, actor.rif, jsonb_build_array,
 * jsonb_array_elements, jsonb_array_elements_text. Escrituras declaradas: INSERT INTO
 * experiencia_turistica; INSERT INTO promueve; INSERT INTO dirige; INSERT INTO transcurre;
 * INSERT INTO incluye; INSERT INTO incluye_comercio. Delega comprobaciones o cálculos en
 * fn_actor_experiencias.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 Solo puedes registrar tus propias experiencias.
 * @see fn_actor_experiencias
 */
CREATE PROCEDURE sp_registrar_experiencia(
    p_titulo varchar, p_inicio date, p_fin date, p_descripcion text, p_precio numeric,
    p_cupo integer, p_descuento numeric, p_codigo varchar, p_promotor varchar,
    p_guia jsonb, p_ruta jsonb, p_hitos jsonb, p_servicios jsonb
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    IF (actor.rif IS NOT NULL AND p_promotor IS DISTINCT FROM actor.rif)
       OR (actor.rtn IS NOT NULL AND p_guia IS DISTINCT FROM jsonb_build_array(actor.rtn,actor.licencia)) THEN
        RAISE EXCEPTION 'Solo puedes registrar tus propias experiencias' USING ERRCODE='42501';
    END IF;
    INSERT INTO experiencia_turistica VALUES
        (p_titulo,p_inicio,p_descripcion,p_precio,p_cupo,p_descuento,p_fin,p_codigo);
    INSERT INTO promueve VALUES (p_titulo,p_inicio,p_promotor);
    INSERT INTO dirige VALUES (p_titulo,p_inicio,p_guia->>0,p_guia->>1);
    INSERT INTO transcurre VALUES (p_titulo,p_inicio,p_ruta->>0,p_ruta->>1,p_ruta->>2);
    INSERT INTO incluye SELECT p_titulo,p_inicio,h->>0,h->>1,h->>2,h->>3 FROM jsonb_array_elements(p_hitos) h;
    INSERT INTO incluye_comercio SELECT p_titulo,p_inicio,rif FROM jsonb_array_elements_text(p_servicios) rif;
END;
$$;

-- HU-18.3/4. Verificar y bloquear la experiencia y los vínculos de autoría.
/**
 * @brief Bloquear experiencia propia.
 * @spec SDD-AC-04
 * @param p_titulo titulo (varchar).
 * @param p_inicio inicio (date).
 * @return void. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: fn_actor_experiencias, experiencia_turistica, promueve,
 * dirige. Delega comprobaciones o cálculos en fn_actor_experiencias.
 * @note Bloqueos de filas: FOR UPDATE, FOR SHARE. Se conservan según la transacción del
 * llamador.
 * @exception 42501 La experiencia ya no está disponible para esta cuenta.
 * @see fn_actor_experiencias
 */
CREATE FUNCTION fn_bloquear_experiencia_propia(p_titulo varchar, p_inicio date) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    PERFORM 1 FROM experiencia_turistica e
        JOIN promueve p USING (titulo,fecha_activacion)
        JOIN dirige d USING (titulo,fecha_activacion)
        WHERE (e.titulo,e.fecha_activacion)=(p_titulo,p_inicio)
          AND (p.rif_juridico=actor.rif OR (d.rtn,d.codigo_licencia)=(actor.rtn,actor.licencia))
        FOR UPDATE OF e FOR SHARE OF p,d;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La experiencia ya no está disponible para esta cuenta' USING ERRCODE='42501';
    END IF;
END;
$$;

/**
 * @brief Modificar experiencia.
 * @spec SDD-AC-04
 * @restriction RR-134
 * @param p_original original (varchar).
 * @param p_fecha_original fecha original (date).
 * @param p_titulo titulo (varchar).
 * @param p_inicio inicio (date).
 * @param p_fin fin (date).
 * @param p_descripcion Descripción de la entidad (text).
 * @param p_precio precio (numeric).
 * @param p_cupo cupo (integer).
 * @param p_descuento descuento (numeric).
 * @param p_codigo Código identificador (varchar).
 * @details Orígenes consultados: ampara, credencial_digital. Escrituras declaradas: UPDATE
 * experiencia_turistica. Delega comprobaciones o cálculos en fn_bloquear_experiencia_propia.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception 23514 Las nuevas fechas o el cupo excluyen una credencial existente.
 * @see fn_bloquear_experiencia_propia
 */
CREATE PROCEDURE sp_modificar_experiencia(
    p_original varchar, p_fecha_original date, p_titulo varchar, p_inicio date, p_fin date,
    p_descripcion text, p_precio numeric, p_cupo integer, p_descuento numeric, p_codigo varchar
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_bloquear_experiencia_propia(p_original,p_fecha_original);
    -- RR-134. La fecha y el cupo por grupo deben servir para cada reserva existente.
    IF EXISTS (SELECT FROM ampara a JOIN credencial_digital c USING (codigo_credencial)
               WHERE (a.titulo,a.fecha_activacion)=(p_original,p_fecha_original)
                 AND (c.cantidad_beneficiarios > p_cupo OR c.fecha_hora_programada::date NOT BETWEEN p_inicio AND p_fin)) THEN
        RAISE EXCEPTION 'Las nuevas fechas o el cupo excluyen una credencial existente'
            USING ERRCODE='23514', CONSTRAINT='ck_ampara_vigencia_cupo';
    END IF;
    UPDATE experiencia_turistica SET titulo=p_titulo, fecha_activacion=p_inicio, fecha_vencimiento=p_fin,
        descripcion=p_descripcion, precio_total=p_precio, cupo_maximo=p_cupo,
        porcentaje_descuento=p_descuento, codigo_promocional=p_codigo
        WHERE (titulo,fecha_activacion)=(p_original,p_fecha_original);
END;
$$;

/**
 * @brief Eliminar experiencia.
 * @spec SDD-AC-04
 * @param p_titulo titulo (varchar).
 * @param p_inicio inicio (date).
 * @details Orígenes consultados: experiencia_turistica. Escrituras declaradas: DELETE FROM
 * experiencia_turistica. Delega comprobaciones o cálculos en fn_bloquear_experiencia_propia.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_bloquear_experiencia_propia
 */
CREATE PROCEDURE sp_eliminar_experiencia(p_titulo varchar, p_inicio date)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_bloquear_experiencia_propia(p_titulo,p_inicio);
    DELETE FROM experiencia_turistica WHERE (titulo,fecha_activacion)=(p_titulo,p_inicio);
END;
$$;
