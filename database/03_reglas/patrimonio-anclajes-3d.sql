-- ============================================================
/**
 * @file database/03_reglas/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de patrimonio anclajes 3d.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 * @spec SDD-TP-04
 */
-- ============================================================

-- ==========================================
-- 03_reglas/patrimonio-anclajes-3d.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/patrimonio-anclajes-3d/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-15: cada punto proyecta exactamente un recurso (PK de PROYECTA + existencia).
-- ------------------------------------------
-- Rutina: fn_verificar_punto
-- ------------------------------------------------------------
/**
 * @brief Comprueba la asociación del punto con un recurso tridimensional.
 * @spec SDD-TP-04
 * @restriction RR-15
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_parroquia nombre parroquia (VARCHAR).
 * @param p_nombre_hito nombre hito (VARCHAR).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_altitud_respecto_suelo altitud respecto suelo (NUMERIC).
 * @return void. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: punto_geoespacial, proyecta.
 * @note Bloqueos de filas: FOR NO KEY UPDATE. Se conservan según la transacción del llamador.
 * @exception check_violation RR-15: el punto debe proyectar un recurso.
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_parroquia Valor de nombre parroquia utilizado en la operación.
 * param[in] p_nombre_hito Valor de nombre hito utilizado en la operación.
 * param[in] p_latitud Valor de latitud utilizado en la operación.
 * param[in] p_longitud Valor de longitud utilizado en la operación.
 * param[in] p_altitud_respecto_suelo Valor de altitud respecto suelo utilizado en la
 * operación.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de regla de integridad.
 * rr RR-15
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE FUNCTION fn_verificar_punto(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud_respecto_suelo NUMERIC)
RETURNS void LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM punto_geoespacial WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia AND nombre_hito = p_nombre_hito AND latitud = p_latitud AND longitud = p_longitud AND altitud_respecto_suelo = p_altitud_respecto_suelo FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    IF NOT EXISTS (SELECT 1 FROM proyecta WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia AND nombre_hito = p_nombre_hito AND latitud = p_latitud AND longitud = p_longitud AND altitud_respecto_suelo = p_altitud_respecto_suelo) THEN
        RAISE EXCEPTION 'RR-15: el punto debe proyectar un recurso' USING ERRCODE = 'check_violation';
    END IF;

END;
$$;

-- ------------------------------------------
-- Rutina: tf_punto_relaciones
-- ------------------------------------------------------------
/**
 * @brief Punto relaciones.
 * @spec SDD-TP-04
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_punto. Distingue eventos mediante
 * TG_OP y versiones OLD/NEW.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_verificar_punto
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 */
CREATE FUNCTION tf_punto_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_punto(OLD.nombre_estado, OLD.nombre_municipio, OLD.nombre_parroquia, OLD.nombre_hito, OLD.latitud, OLD.longitud, OLD.altitud_respecto_suelo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Comprobar la integridad del resultado.
        PERFORM fn_verificar_punto(NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito, NEW.latitud, NEW.longitud, NEW.altitud_respecto_suelo);
    END IF;
    RETURN NULL;
END;
$$;

-- ------------------------------------------
-- Trigger: tg_punto_geoespacial_punto
/**
 * @brief Ejecuta tf_punto_relaciones ante cambios en punto_geoespacial.
 * @spec SDD-TP-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_punto_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_punto_geoespacial_punto
    AFTER INSERT OR UPDATE OR DELETE ON punto_geoespacial
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_punto_relaciones();

-- ------------------------------------------
-- Trigger: tg_proyecta_punto
/**
 * @brief Ejecuta tf_punto_relaciones ante cambios en proyecta.
 * @spec SDD-TP-04
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_punto_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_proyecta_punto
    AFTER INSERT OR UPDATE OR DELETE ON proyecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_punto_relaciones();

-- ==========================================
-- HU-13/14: anclajes y recursos 3D administrativos
-- ==========================================
-- El identificador del recurso se recibe explícitamente según HU-14;
-- las FK preservan el uso de recursos compartidos y propagan su cambio.
-- ------------------------------------------------------------
/**
 * @brief Registrar recurso 3d.
 * @spec SDD-TP-04
 * @param p_id Identificador de la entidad (INTEGER).
 * @param p_formato formato (VARCHAR).
 * @param p_version version (VARCHAR).
 * @param p_tamano tamano (NUMERIC).
 * @param p_ruta Nombre de la ruta (TEXT).
 * @param p_descripcion Descripción de la entidad (TEXT).
 * @details Escrituras declaradas: INSERT INTO recurso_3d. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * param[in] p_formato Valor de formato utilizado en la operación.
 * param[in] p_version Valor de version utilizado en la operación.
 * param[in] p_tamano Valor de tamano utilizado en la operación.
 * param[in] p_ruta Valor de ruta utilizado en la operación.
 * param[in] p_descripcion Valor de descripcion utilizado en la operación.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_recurso_3d(p_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Registrar datos o asociaciones en recurso_3d.
    INSERT INTO recurso_3d VALUES (p_id,p_formato,p_version,p_tamano,p_ruta,p_descripcion);
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Consultar recursos 3d.
 * @spec SDD-TP-04
 * @return SETOF recurso_3d. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: recurso_3d. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * return Resultado de tipo SETOF recurso_3d.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_recursos_3d() RETURNS SETOF recurso_3d
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT r.* FROM recurso_3d r ORDER BY r.id_recurso;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Consultar usos recurso 3d.
 * @spec SDD-TP-04
 * @param p_id Identificador de la entidad (INTEGER).
 * @return JSONB. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: proyecta. Delega comprobaciones o cálculos en
 * fn_administrador_actual. Agrega registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * return Resultado de tipo JSONB.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_usos_recurso_3d(p_id INTEGER) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_usos JSONB;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    SELECT coalesce(jsonb_agg(to_jsonb(p) ORDER BY p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
    INTO v_usos
    FROM proyecta p WHERE p.id_recurso=p_id;
    RETURN v_usos;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Modificar recurso 3d.
 * @spec SDD-TP-04
 * @param p_id Identificador de la entidad (INTEGER).
 * @param p_nuevo_id nuevo id (INTEGER).
 * @param p_formato formato (VARCHAR).
 * @param p_version version (VARCHAR).
 * @param p_tamano tamano (NUMERIC).
 * @param p_ruta Nombre de la ruta (TEXT).
 * @param p_descripcion Descripción de la entidad (TEXT).
 * @details Escrituras declaradas: UPDATE recurso_3d. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Recurso inexistente.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * param[in] p_nuevo_id Valor de nuevo id utilizado en la operación.
 * param[in] p_formato Valor de formato utilizado en la operación.
 * param[in] p_version Valor de version utilizado en la operación.
 * param[in] p_tamano Valor de tamano utilizado en la operación.
 * param[in] p_ruta Valor de ruta utilizado en la operación.
 * param[in] p_descripcion Valor de descripcion utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_recurso_3d(p_id INTEGER,p_nuevo_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Actualizar recurso_3d dentro de la transacción.
    UPDATE recurso_3d SET id_recurso=p_nuevo_id,formato=p_formato,version=p_version,tamano_mb=p_tamano,
        ruta_almacenamiento=p_ruta,descripcion=p_descripcion WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- ------------------------------------------------------------
/**
 * @brief Eliminar recurso 3d.
 * @spec SDD-TP-04
 * @param p_id Identificador de la entidad (INTEGER).
 * @details Orígenes consultados: recurso_3d. Escrituras declaradas: DELETE FROM recurso_3d.
 * Delega comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Recurso inexistente.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_id Valor de id utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_eliminar_recurso_3d(p_id INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de recurso_3d las asociaciones o registros indicados.
    DELETE FROM recurso_3d WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- ------------------------------------------
-- Auxiliar: asociar el recurso y enlaces al punto ya insertado.
-- Altitud relativa al suelo se conserva independiente de la elevación.
-- ------------------------------------------------------------
/**
 * @brief Asocia el recurso y los hipervínculos al punto geoespacial.
 * @spec SDD-TP-04
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_parroquia Nombre de la parroquia (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_altitud altitud (NUMERIC).
 * @param p_recurso recurso (INTEGER).
 * @param p_enlaces enlaces (TEXT[]).
 * @return VOID. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: punto_hipervinculo, unnest. Escrituras declaradas: INSERT
 * INTO proyecta; DELETE FROM punto_hipervinculo; INSERT INTO punto_hipervinculo. Delega
 * comprobaciones o cálculos en fn_verificar_punto.
 * @see fn_verificar_punto
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * param[in] p_hito Valor de hito utilizado en la operación.
 * param[in] p_latitud Valor de latitud utilizado en la operación.
 * param[in] p_longitud Valor de longitud utilizado en la operación.
 * param[in] p_altitud Valor de altitud utilizado en la operación.
 * param[in] p_recurso Valor de recurso utilizado en la operación.
 * param[in] p_enlaces Hipervínculos del anclaje.
 * return Sin valor de retorno.
 * transaction Participa en la transacción del invocador.
 */
CREATE FUNCTION fn_asociar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC, p_recurso INTEGER,p_enlaces TEXT[]) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Registrar datos o asociaciones en proyecta.
    INSERT INTO proyecta VALUES (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud,p_recurso)
        ON CONFLICT (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) DO UPDATE SET id_recurso=EXCLUDED.id_recurso;
    -- Retirar de punto_hipervinculo las asociaciones o registros indicados.
    DELETE FROM punto_hipervinculo WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    -- Registrar datos o asociaciones en punto_hipervinculo.
    INSERT INTO punto_hipervinculo
        SELECT p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud, e FROM unnest(p_enlaces) AS enlaces(e);
    -- Comprobar la integridad del resultado.
    PERFORM fn_verificar_punto(p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- HU-13.1: los parámetros se reciben como objeto con nombres del modelo.
-- ------------------------------------------------------------
/**
 * @brief Registrar anclaje.
 * @spec SDD-TP-04
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_parroquia Nombre de la parroquia (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_parametros parametros (JSONB).
 * @param p_recurso recurso (INTEGER).
 * @param p_enlaces enlaces (TEXT[]).
 * @details Escrituras declaradas: INSERT INTO punto_geoespacial. Delega comprobaciones o
 * cálculos en fn_administrador_actual, fn_asociar_anclaje.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 * @see fn_asociar_anclaje
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * param[in] p_hito Valor de hito utilizado en la operación.
 * param[in] p_parametros Parámetros del punto geoespacial.
 * param[in] p_recurso Valor de recurso utilizado en la operación.
 * param[in] p_enlaces Hipervínculos del anclaje.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    -- Registrar datos o asociaciones en punto_geoespacial.
    INSERT INTO punto_geoespacial VALUES (p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,
        v_punto.azimut,v_punto.inclinacion,v_punto.rotacion,v_punto.radio_activacion,v_punto.escala_visualizacion);
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

-- HU-13.2: parámetros, recurso e hipervínculos.
-- ------------------------------------------------------------
-- Los hipervínculos de cada punto geoespacial, para unirlos con LEFT JOIN en vez de una
-- subconsulta en el SELECT. Sin GRANT: solo la leen las funciones SECURITY DEFINER.
/**
 * @brief Expone la relación auxiliar de punto hipervinculos.
 * @spec SDD-TP-04
 * @details Vista convencional. Orígenes expresos: punto_hipervinculo. Agrupa filas por clave.
 * Construye agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_punto_hipervinculos AS
SELECT h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.latitud, h.longitud,
       h.altitud_respecto_suelo, jsonb_agg(h.hipervinculo ORDER BY h.hipervinculo) AS hipervinculos
FROM punto_hipervinculo h
GROUP BY h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.latitud, h.longitud,
         h.altitud_respecto_suelo;

-- ------------------------------------------------------------
/**
 * @brief Consultar anclajes.
 * @spec SDD-TP-04
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_parroquia Nombre de la parroquia (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @return JSONB. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: punto_geoespacial, proyecta, recurso_3d,
 * v_punto_hipervinculos. Delega comprobaciones o cálculos en fn_administrador_actual. Agrega
 * registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * param[in] p_hito Valor de hito utilizado en la operación.
 * return Resultado de tipo JSONB.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_anclajes(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_anclajes JSONB;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    SELECT coalesce(jsonb_agg(to_jsonb(p) || jsonb_build_object('id_recurso',r.id_recurso,'recurso',to_jsonb(r),
        'hipervinculos',coalesce(hv.hipervinculos,'[]'::jsonb))
        ORDER BY p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
    INTO v_anclajes
    FROM punto_geoespacial p JOIN proyecta a USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    JOIN recurso_3d r USING (id_recurso)
    LEFT JOIN v_punto_hipervinculos hv
           ON (hv.nombre_estado,hv.nombre_municipio,hv.nombre_parroquia,hv.nombre_hito,hv.latitud,hv.longitud,hv.altitud_respecto_suelo)
            = (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)
    WHERE (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    RETURN v_anclajes;
END;
$$;

-- HU-13.3: cambio de clave natural y parámetros, sin cambiar el hito.
-- ------------------------------------------------------------
/**
 * @brief Modificar anclaje.
 * @spec SDD-TP-04
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_parroquia Nombre de la parroquia (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_altitud altitud (NUMERIC).
 * @param p_parametros parametros (JSONB).
 * @param p_recurso recurso (INTEGER).
 * @param p_enlaces enlaces (TEXT[]).
 * @details Escrituras declaradas: UPDATE punto_geoespacial. Delega comprobaciones o cálculos
 * en fn_administrador_actual, fn_asociar_anclaje.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Anclaje inexistente.
 * @see fn_administrador_actual
 * @see fn_asociar_anclaje
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * param[in] p_hito Valor de hito utilizado en la operación.
 * param[in] p_latitud Valor de latitud utilizado en la operación.
 * param[in] p_longitud Valor de longitud utilizado en la operación.
 * param[in] p_altitud Valor de altitud utilizado en la operación.
 * param[in] p_parametros Parámetros del punto geoespacial.
 * param[in] p_recurso Valor de recurso utilizado en la operación.
 * param[in] p_enlaces Hipervínculos del anclaje.
 * throws P0002: registro inexistente.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_modificar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    -- Actualizar punto_geoespacial dentro de la transacción.
    UPDATE punto_geoespacial SET latitud=v_punto.latitud,longitud=v_punto.longitud,
        altitud_respecto_suelo=v_punto.altitud_respecto_suelo,azimut=v_punto.azimut,inclinacion=v_punto.inclinacion,
        rotacion=v_punto.rotacion,radio_activacion=v_punto.radio_activacion,escala_visualizacion=v_punto.escala_visualizacion
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

-- HU-13.4: eliminar vínculo PROYECTA y punto. Los hipervínculos se
-- eliminan en cascada y el recurso conserva su existencia independiente.
-- ------------------------------------------------------------
/**
 * @brief Elimina el punto y sus asociaciones, conservando el recurso reutilizable.
 * @spec SDD-TP-04
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_parroquia Nombre de la parroquia (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_altitud altitud (NUMERIC).
 * @details Orígenes consultados: punto_geoespacial, proyecta. Escrituras declaradas: DELETE
 * FROM proyecta; DELETE FROM punto_geoespacial. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @note Bloqueos de filas: FOR UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Anclaje inexistente.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Valor de estado utilizado en la operación.
 * param[in] p_municipio Valor de municipio utilizado en la operación.
 * param[in] p_parroquia Valor de parroquia utilizado en la operación.
 * param[in] p_hito Valor de hito utilizado en la operación.
 * param[in] p_latitud Valor de latitud utilizado en la operación.
 * param[in] p_longitud Valor de longitud utilizado en la operación.
 * param[in] p_altitud Valor de altitud utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Comprueba identidad o autorización mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 * note Bloquea las filas seleccionadas antes de modificar datos.
 */
CREATE PROCEDURE sp_eliminar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprobar la identidad o competencia del actor.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    -- Retirar de proyecta las asociaciones o registros indicados.
    DELETE FROM proyecta WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    -- Retirar de punto_geoespacial las asociaciones o registros indicados.
    DELETE FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- ============================================================
-- HU-02: recursos 3D cercanos
-- ============================================================

/**
 * @brief Calcula la distancia horizontal entre dos coordenadas geográficas.
 * @spec SDD-TP-04
 * @param p_latitud_origen latitud origen (NUMERIC).
 * @param p_longitud_origen longitud origen (NUMERIC).
 * @param p_latitud_destino latitud destino (NUMERIC).
 * @param p_longitud_destino longitud destino (NUMERIC).
 * @return DOUBLE PRECISION. Resultado según los parámetros de la rutina.
 *
 * @note Documentación previa conservada:
 * param[in] p_latitud_origen Latitud del visitante en grados.
 * param[in] p_longitud_origen Longitud del visitante en grados.
 * param[in] p_latitud_destino Latitud del anclaje en grados.
 * param[in] p_longitud_destino Longitud del anclaje en grados.
 * return Distancia en metros, utilizando un radio terrestre medio de 6371000 m.
 * pre Coordenadas geográficas válidas y finitas.
 * note Haversine; el acotamiento evita errores numéricos en puntos antipodales.
 * hu HU-02
 */
CREATE FUNCTION fn_distancia_horizontal_m(
    p_latitud_origen NUMERIC, p_longitud_origen NUMERIC,
    p_latitud_destino NUMERIC, p_longitud_destino NUMERIC
) RETURNS DOUBLE PRECISION
LANGUAGE plpgsql IMMUTABLE STRICT SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_latitud_origen DOUBLE PRECISION := radians(p_latitud_origen::double precision);
    v_latitud_destino DOUBLE PRECISION := radians(p_latitud_destino::double precision);
    v_delta_latitud DOUBLE PRECISION := v_latitud_destino - v_latitud_origen;
    v_delta_longitud DOUBLE PRECISION := radians((p_longitud_destino - p_longitud_origen)::double precision);
    v_haversine DOUBLE PRECISION;
BEGIN
    -- Calcular la separación angular sobre una esfera.
    v_haversine := power(sin(v_delta_latitud / 2), 2)
        + cos(v_latitud_origen) * cos(v_latitud_destino) * power(sin(v_delta_longitud / 2), 2);

    -- Convertir a metros sin perder estabilidad por redondeo.
    RETURN 2 * 6371000 * asin(sqrt(greatest(0::double precision, least(1::double precision, v_haversine))));
END;
$$;

/**
 * @brief Consulta recursos tridimensionales próximos a una posición.
 * @spec SDD-TP-04
 * @param p_latitud Latitud geográfica (NUMERIC).
 * @param p_longitud Longitud geográfica (NUMERIC).
 * @param p_elevacion elevacion (NUMERIC).
 * @return JSONB. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: punto_geoespacial, proyecta, recurso_3d,
 * v_punto_hipervinculos. Delega comprobaciones o cálculos en fn_visitante_actual,
 * fn_distancia_horizontal_m. Agrega registros en JSONB.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 22023 Posición de origen inválida.
 * @see fn_visitante_actual
 * @see fn_distancia_horizontal_m
 *
 * @note Documentación previa conservada:
 * param[in] p_latitud Latitud de origen en grados.
 * param[in] p_longitud Longitud de origen en grados.
 * param[in] p_elevacion Elevación absoluta del origen, en metros.
 * return Colección JSONB ordenada por distancia, con punto, recurso y enlaces.
 * throws 22023 si la posición es nula, no finita o fuera de rango.
 * throws 42501 si la cuenta no corresponde a un visitante.
 * security Solo rol_visitante; fn_visitante_actual valida identidad real.
 * note Referencia vertical pendiente: no se resta elevación absoluta de altitud
 * relativa al suelo. El radio se interpreta provisionalmente en el plano horizontal.
 * hu HU-02
 * rr RR-3, RR-15, RR-78, RR-80, RR-81
 */
CREATE FUNCTION fn_recursos_3d_cercanos(
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cercanos JSONB;
BEGIN
    -- Verificar la identidad transaccional antes de consultar el catálogo.
    PERFORM fn_visitante_actual();

    -- Validar las coordenadas; NUMERIC admite NaN e infinitos.
    IF p_latitud IS NULL OR p_longitud IS NULL OR p_elevacion IS NULL
        OR p_latitud NOT BETWEEN -90 AND 90
        OR p_longitud NOT BETWEEN -180 AND 180
        OR p_elevacion::text IN ('NaN','Infinity','-Infinity') THEN
        RAISE EXCEPTION 'Posición de origen inválida' USING ERRCODE = '22023';
    END IF;

    -- Calcular la distancia al punto, no a la ubicación del hito.
    -- Evaluar cada radio individual antes de reunir sus recursos e hipervínculos.
    SELECT coalesce(jsonb_agg(
        to_jsonb(p) || jsonb_build_object(
            'distancia_m', fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud),
            'recurso', to_jsonb(r),
            'hipervinculos', coalesce(hv.hipervinculos,'[]'::jsonb)
        ) ORDER BY fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud),
            p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,
            p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo
    ),'[]'::jsonb)
    INTO v_cercanos
    FROM punto_geoespacial p
    JOIN proyecta a USING (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,
        latitud,longitud,altitud_respecto_suelo)
    JOIN recurso_3d r USING (id_recurso)
    LEFT JOIN v_punto_hipervinculos hv
           ON (hv.nombre_estado,hv.nombre_municipio,hv.nombre_parroquia,hv.nombre_hito,hv.latitud,hv.longitud,hv.altitud_respecto_suelo)
            = (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)
    WHERE fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud) <= p.radio_activacion::double precision;
    RETURN v_cercanos;
END;
$$;
