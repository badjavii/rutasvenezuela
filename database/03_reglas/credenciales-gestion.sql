-- ============================================================
/**
 * @file database/03_reglas/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Reglas y operaciones de credenciales gestion.
 * @spec SDD-AC-03
 * @note Las firmas y el SQL de esta fase conservan su implementación original.
 */
-- ============================================================

-- 03_reglas/credenciales-gestion.sql · Responsable: Valeria Loreto
-- Spec: specs/actors-commerce/credenciales-gestion/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-72, RR-73 y RR-128: comprobar la credencial completa al confirmar la transacción.
-- RR-129/130: el validador es guía o comercio y respeta la reserva de servicio.
/**
 * @brief Comprueba la adquisición, destino exclusivo y cuenta validadora de una credencial.
 * @spec SDD-AC-03
 * @param p_codigo Código identificador del objeto (varchar).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: credencial_digital, reserva_comercio, reserva_hito, valida,
 * adquiere, cuenta_guia, cuenta_comercio.
 * @note Bloqueos explícitos de filas: FOR UPDATE, FOR SHARE. Se mantienen según la
 * transacción del llamador.
 * @exception 23514 La credencial requiere visitante, validador y un único destino; El
 * validador no corresponde a la reserva.
 */
CREATE FUNCTION fn_verificar_vinculos_credencial(p_codigo varchar) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    comercio_reservado varchar;
    cuenta_validadora integer;
    tiene_hito boolean;
BEGIN
    PERFORM 1 FROM credencial_digital WHERE codigo_credencial=p_codigo FOR UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    SELECT rif_juridico INTO comercio_reservado FROM reserva_comercio WHERE codigo_credencial=p_codigo;
    PERFORM 1 FROM reserva_hito WHERE codigo_credencial=p_codigo;
    tiene_hito := FOUND;
    SELECT id_cuenta INTO cuenta_validadora FROM valida WHERE codigo_credencial=p_codigo;
    IF cuenta_validadora IS NULL OR NOT EXISTS (SELECT FROM adquiere WHERE codigo_credencial=p_codigo)
        OR tiene_hito = (comercio_reservado IS NOT NULL) THEN
        RAISE EXCEPTION 'La credencial requiere visitante, validador y un único destino' USING ERRCODE='23514';
    END IF;
    PERFORM 1 FROM cuenta_guia WHERE id_cuenta=cuenta_validadora FOR SHARE;
    IF NOT FOUND THEN
        PERFORM 1 FROM cuenta_comercio WHERE id_cuenta=cuenta_validadora
            AND (comercio_reservado IS NULL OR rif_juridico=comercio_reservado) FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'El validador no corresponde a la reserva' USING ERRCODE='23514', CONSTRAINT='ck_credencial_validador';
        END IF;
    END IF;
END;
$$;

/**
 * @brief Aplica la comprobación de vinculos credencial al evento de disparo.
 * @spec SDD-AC-03
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_vinculos_credencial. Distingue el
 * evento mediante TG_OP y las versiones OLD/NEW cuando están presentes.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_vinculos_credencial
 */
CREATE FUNCTION tf_vinculos_credencial() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP='DELETE' THEN
        PERFORM fn_verificar_vinculos_credencial(OLD.codigo_credencial);
    ELSE
        PERFORM fn_verificar_vinculos_credencial(NEW.codigo_credencial);
        IF TG_OP='UPDATE' AND OLD.codigo_credencial<>NEW.codigo_credencial THEN
            PERFORM fn_verificar_vinculos_credencial(OLD.codigo_credencial);
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Instala los constraint triggers del conjunto de relaciones indicado en el bloque.
 * @spec SDD-AC-03
 * @details Genera las sentencias mediante format y EXECUTE, preservando las tablas
 * y los eventos definidos en el cuerpo del bloque.
 */
DO $$
DECLARE tabla text;
BEGIN
    FOREACH tabla IN ARRAY ARRAY['credencial_digital','adquiere','valida','reserva_hito','reserva_comercio'] LOOP
        EXECUTE format('CREATE CONSTRAINT TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON %I
            DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_vinculos_credencial()',
            'tg_' || tabla || '_vinculos_credencial',tabla);
    END LOOP;
END;
$$;

-- Las claves de destino tienen un componente para comercios o cuatro para hitos.
-- Vistas de apoyo (UNION ALL de comercios e hitos, y de guías y comercios), en vez de
-- una subconsulta en el FROM. Sin GRANT: solo las lee la función SECURITY DEFINER.
/**
 * @brief Expone la relación auxiliar de destino credencial.
 * @spec SDD-AC-03
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * comercio, hito.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_destino_credencial AS
SELECT jsonb_build_array(rif_juridico) AS key, razon_social || ' · ' || rif_juridico AS label FROM comercio
UNION ALL
SELECT jsonb_build_array(nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito),
    concat_ws(' · ',nombre_hito,nombre_parroquia,nombre_municipio,nombre_estado) FROM hito;

/**
 * @brief Expone la relación auxiliar de validador credencial.
 * @spec SDD-AC-03
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * cuenta_guia, cuenta_comercio, comercio.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_validador_credencial AS
SELECT id_cuenta AS id, 'Guía · ' || rtn || ' · ' || codigo_licencia AS label, NULL::varchar AS rif FROM cuenta_guia
UNION ALL
SELECT id_cuenta, 'Comercio · ' || razon_social || ' · ' || rif_juridico, rif_juridico
FROM cuenta_comercio JOIN comercio USING (rif_juridico);

/**
 * @brief Opciones credencial.
 * @spec SDD-AC-03
 * @return jsonb. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: v_destino_credencial, v_validador_credencial,
 * experiencia_turistica. Delega comprobaciones o cálculos en fn_visitante_actual. Agrega
 * registros en JSONB.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_opciones_credencial() RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    destinos jsonb;
    validadores jsonb;
    promociones jsonb;
BEGIN
    PERFORM fn_visitante_actual();
    SELECT COALESCE(jsonb_agg(to_jsonb(d) ORDER BY d.label,d.key),'[]'::jsonb) INTO destinos
    FROM v_destino_credencial d;
    SELECT COALESCE(jsonb_agg(to_jsonb(v) ORDER BY v.label,v.id),'[]'::jsonb) INTO validadores
    FROM v_validador_credencial v;
    SELECT COALESCE(jsonb_agg(jsonb_build_array(titulo,fecha_activacion) ORDER BY titulo,fecha_activacion),'[]'::jsonb)
    INTO promociones
    FROM experiencia_turistica WHERE fecha_vencimiento >= (CURRENT_TIMESTAMP AT TIME ZONE 'America/Caracas')::date;
    RETURN jsonb_build_object('destinations',destinos,'validators',validadores,'promotions',promociones);
END;
$$;

-- RR-131/132: evaluar el instante de Venezuela y el horario local del destino.
/**
 * @brief Horario credencial.
 * @spec SDD-AC-03
 * @param p_destino Destino de la reserva (jsonb).
 * @param p_fecha Fecha u hora de la operación (timestamp).
 * @return boolean. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: p_fecha, comercio, disponible, hito, abre.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 */
CREATE FUNCTION fn_horario_credencial(p_destino jsonb, p_fecha timestamp) RETURNS boolean
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    dia text := (ARRAY['lunes','martes','miércoles','jueves','viernes','sábado','domingo'])[extract(isodow FROM p_fecha)::integer];
    hora time := p_fecha::time;
    libre boolean;
BEGIN
    IF jsonb_array_length(p_destino)=1 THEN
        -- Coordina la reserva con los cambios de horario o RIF del comercio.
        PERFORM 1 FROM comercio WHERE rif_juridico=p_destino->>0 FOR SHARE;
        PERFORM 1 FROM disponible WHERE rif_juridico=p_destino->>0 AND dia_semana=dia
            AND hora >= hora_apertura AND hora < hora_cierre FOR SHARE;
        RETURN FOUND;
    END IF;
    SELECT libre_acceso INTO libre FROM hito WHERE
        (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)=(p_destino->>0,p_destino->>1,p_destino->>2,p_destino->>3) FOR SHARE;
    IF libre THEN RETURN true; END IF;
    PERFORM 1 FROM abre WHERE (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)=
        (p_destino->>0,p_destino->>1,p_destino->>2,p_destino->>3) AND dia_semana=dia
        AND hora >= hora_apertura AND hora < hora_cierre FOR SHARE;
    RETURN FOUND;
END;
$$;

/**
 * @brief Registra una credencial con sus vínculos de adquisición, destino y validación.
 * @spec SDD-AC-03
 * @restriction RR-133
 * @param p_fecha Fecha u hora de la operación (timestamp).
 * @param p_monto Monto abonado (numeric).
 * @param p_grupo Cantidad de beneficiarios (integer).
 * @param p_destino Destino de la reserva (jsonb).
 * @param p_validador validador (integer).
 * @param p_experiencia experiencia (jsonb).
 * @param[out] codigo Código identificador del objeto (varchar).
 * @details Orígenes consultados: experiencia_turistica, incluye_comercio, incluye. Escrituras
 * declaradas: INSERT INTO credencial_digital; INSERT INTO adquiere; INSERT INTO
 * reserva_comercio; INSERT INTO reserva_hito; INSERT INTO valida; INSERT INTO ampara. Delega
 * comprobaciones o cálculos en fn_visitante_actual, fn_horario_credencial.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 23514 La visita debe programarse en el futuro; Elige una hora en punto; Destino
 * u horario no disponible; La promoción no cubre esa fecha o ese cupo; entre otras
 * condiciones.
 * @see fn_visitante_actual
 * @see fn_horario_credencial
 */
CREATE PROCEDURE sp_adquirir_credencial(p_fecha timestamp, p_monto numeric, p_grupo integer,
    p_destino jsonb, p_validador integer, p_experiencia jsonb, OUT codigo varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    visitante_actual varchar := fn_visitante_actual();
    experiencia experiencia_turistica%ROWTYPE;
BEGIN
    IF p_fecha IS NULL OR NOT isfinite(p_fecha) OR p_fecha <= (clock_timestamp() AT TIME ZONE 'America/Caracas') THEN
        RAISE EXCEPTION 'La visita debe programarse en el futuro' USING ERRCODE='23514', CONSTRAINT='ck_credencial_fecha';
    END IF;
    IF p_fecha <> date_trunc('hour',p_fecha) THEN
        RAISE EXCEPTION 'Elige una hora en punto' USING ERRCODE='23514', CONSTRAINT='ck_credencial_hora_entera';
    END IF;
    IF p_destino IS NULL OR jsonb_typeof(p_destino)<>'array' OR jsonb_array_length(p_destino) NOT IN (1,4)
        OR NOT fn_horario_credencial(p_destino,p_fecha) THEN
        RAISE EXCEPTION 'Destino u horario no disponible' USING ERRCODE='23514', CONSTRAINT='ck_credencial_horario';
    END IF;
    -- RR-133/134. El bloqueo serializa la adquisición con la edición o retirada de la promoción.
    IF p_experiencia IS NOT NULL THEN
        SELECT * INTO experiencia FROM experiencia_turistica WHERE
            (titulo,fecha_activacion)=(p_experiencia->>0,(p_experiencia->>1)::date) FOR SHARE;
        IF NOT FOUND OR p_fecha::date NOT BETWEEN experiencia.fecha_activacion AND experiencia.fecha_vencimiento
            OR p_grupo > experiencia.cupo_maximo THEN
            RAISE EXCEPTION 'La promoción no cubre esa fecha o ese cupo' USING ERRCODE='23514', CONSTRAINT='ck_credencial_promocion';
        END IF;
        IF jsonb_array_length(p_destino)=1 THEN
            PERFORM 1 FROM incluye_comercio WHERE titulo=experiencia.titulo AND fecha_activacion=experiencia.fecha_activacion
                AND rif_juridico=p_destino->>0 FOR SHARE;
        ELSE
            PERFORM 1 FROM incluye WHERE titulo=experiencia.titulo AND fecha_activacion=experiencia.fecha_activacion
                AND (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)=(p_destino->>0,p_destino->>1,p_destino->>2,p_destino->>3) FOR SHARE;
        END IF;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'El destino no pertenece a la promoción' USING ERRCODE='23514', CONSTRAINT='ck_credencial_destino';
        END IF;
    END IF;
    codigo := upper(encode(extensions.gen_random_bytes(15),'hex'));
    INSERT INTO credencial_digital VALUES (codigo,p_fecha,p_monto,p_grupo,'emitido');
    INSERT INTO adquiere VALUES (codigo,visitante_actual);
    IF jsonb_array_length(p_destino)=1 THEN
        INSERT INTO reserva_comercio VALUES (codigo,p_destino->>0);
    ELSE
        INSERT INTO reserva_hito VALUES (codigo,p_destino->>0,p_destino->>1,p_destino->>2,p_destino->>3);
    END IF;
    INSERT INTO valida VALUES (codigo,p_validador);
    IF p_experiencia IS NOT NULL THEN
        INSERT INTO ampara VALUES (codigo,experiencia.titulo,experiencia.fecha_activacion);
    END IF;
END;
$$;

-- La cita nueva se programa a las HH:00. Para todas las credenciales, el primer
-- instante vencido es el inicio del minuto posterior al de la cita en Venezuela.
/**
 * @brief Vencimiento credencial.
 * @spec SDD-AC-03
 * @param p_fecha Fecha u hora de la operación (timestamp).
 * @return timestamp. Resultado según los parámetros y las comprobaciones de la rutina.
 */
CREATE FUNCTION fn_vencimiento_credencial(p_fecha timestamp) RETURNS timestamp
LANGUAGE sql IMMUTABLE STRICT AS $$
    SELECT date_trunc('minute',p_fecha) + interval '1 minute';
$$;

/**
 * @brief Estado credencial.
 * @spec SDD-AC-03
 * @param p_estado Nombre del estado (varchar).
 * @param p_fecha Fecha u hora de la operación (timestamp).
 * @return varchar. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Delega comprobaciones o cálculos en fn_vencimiento_credencial.
 * @see fn_vencimiento_credencial
 */
CREATE FUNCTION fn_estado_credencial(p_estado varchar,p_fecha timestamp) RETURNS varchar
LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN p_estado='emitido' AND rutasvzla.fn_vencimiento_credencial(p_fecha) <= (statement_timestamp() AT TIME ZONE 'America/Caracas')
                THEN 'vencido' ELSE p_estado END;
$$;

/**
 * @brief Mis credenciales.
 * @spec SDD-AC-03
 * @return SETOF jsonb. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: adquiere, credencial_digital, reserva_hito,
 * reserva_comercio, comercio, ampara. Delega comprobaciones o cálculos en
 * fn_visitante_actual, fn_estado_credencial.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_visitante_actual
 * @see fn_estado_credencial
 */
CREATE FUNCTION fn_mis_credenciales() RETURNS SETOF jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE visitante_actual varchar := fn_visitante_actual();
BEGIN
    RETURN QUERY SELECT jsonb_build_object(
        'codigo',c.codigo_credencial,'fecha',c.fecha_hora_programada,'monto',c.monto_abonado,
        'beneficiarios',c.cantidad_beneficiarios,'estado',fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada),
        'destino',COALESCE(h.nombre_hito,s.razon_social),'experiencia',e.titulo)
    FROM adquiere a JOIN credencial_digital c USING(codigo_credencial)
    LEFT JOIN reserva_hito h USING(codigo_credencial)
    LEFT JOIN reserva_comercio r USING(codigo_credencial) LEFT JOIN comercio s ON s.rif_juridico=r.rif_juridico
    LEFT JOIN ampara e ON e.codigo_credencial=c.codigo_credencial
    WHERE a.cedula_pasaporte=visitante_actual ORDER BY c.fecha_hora_programada DESC,c.codigo_credencial;
END;
$$;

/**
 * @brief Cancelar credencial.
 * @spec SDD-AC-03
 * @param p_codigo Código identificador del objeto (varchar).
 * @details Orígenes consultados: credencial_digital, adquiere. Escrituras declaradas: UPDATE
 * credencial_digital. Delega comprobaciones o cálculos en fn_visitante_actual,
 * fn_vencimiento_credencial.
 * @note Bloqueos explícitos de filas: FOR UPDATE, FOR SHARE. Se mantienen según la
 * transacción del llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 42501 Credencial no disponible.
 * @exception 23514 Solo se puede cancelar una credencial emitida.
 * @see fn_visitante_actual
 * @see fn_vencimiento_credencial
 */
CREATE PROCEDURE sp_cancelar_credencial(p_codigo varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    visitante_actual varchar := fn_visitante_actual();
    credencial credencial_digital%ROWTYPE;
BEGIN
    SELECT c.* INTO credencial FROM credencial_digital c JOIN adquiere a USING (codigo_credencial)
        WHERE c.codigo_credencial=p_codigo AND a.cedula_pasaporte=visitante_actual FOR UPDATE OF c FOR SHARE OF a;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Credencial no disponible' USING ERRCODE='42501';
    END IF;
    IF credencial.estado_credencial<>'emitido' OR fn_vencimiento_credencial(credencial.fecha_hora_programada) <= (clock_timestamp() AT TIME ZONE 'America/Caracas') THEN
        RAISE EXCEPTION 'Solo se puede cancelar una credencial emitida' USING ERRCODE='23514', CONSTRAINT='ck_credencial_cancelable';
    END IF;
    UPDATE credencial_digital SET estado_credencial='cancelado' WHERE codigo_credencial=p_codigo;
END;
$$;

-- HU-07. Consultar el código y la autorización sin modificar la credencial.
/**
 * @brief Comprueba la credencial desde el actor validador autorizado.
 * @spec SDD-AC-03
 * @param p_codigo Código identificador del objeto (varchar).
 * @return jsonb. Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: credencial_digital, valida, reserva_comercio, reserva_hito.
 * Delega comprobaciones o cálculos en fn_comercio_actual, fn_guia_actual, fn_cuenta_actual,
 * fn_vencimiento_credencial, fn_horario_credencial.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_comercio_actual, fn_guia_actual, fn_cuenta_actual. Fija
 * search_path a rutasvzla, pg_temp.
 * @exception 42501 Se requiere un comercio o un guía.
 * @see fn_comercio_actual
 * @see fn_guia_actual
 * @see fn_cuenta_actual
 * @see fn_vencimiento_credencial
 * @see fn_horario_credencial
 */
CREATE FUNCTION fn_validar_credencial(p_codigo varchar) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    cuenta integer;
    reserva record;
    destino jsonb;
    ahora timestamp;
    resultado text;
    estado varchar;
BEGIN
    CASE current_setting('role')
        WHEN 'rol_comercio' THEN PERFORM fn_comercio_actual();
        WHEN 'rol_guia' THEN PERFORM fn_guia_actual();
        ELSE RAISE EXCEPTION 'Se requiere un comercio o un guía' USING ERRCODE='42501';
    END CASE;
    cuenta := fn_cuenta_actual();
    SELECT c.estado_credencial, c.fecha_hora_programada AS fecha, v.id_cuenta INTO reserva
        FROM credencial_digital c JOIN valida v USING(codigo_credencial)
        WHERE c.codigo_credencial=p_codigo FOR SHARE OF c,v;
    IF NOT FOUND THEN RETURN jsonb_build_object('resultado','inexistente'); END IF;

    estado := reserva.estado_credencial;
    IF estado='emitido' AND fn_vencimiento_credencial(reserva.fecha) <= (clock_timestamp() AT TIME ZONE 'America/Caracas') THEN
        estado := 'vencido';
    END IF;
    IF reserva.id_cuenta<>cuenta THEN
        RETURN jsonb_build_object('resultado','otro_aliado','estado',estado);
    END IF;
    CASE estado
        WHEN 'canjeado' THEN resultado := 'ya_usada';
        WHEN 'cancelado' THEN resultado := 'cancelada';
        WHEN 'vencido' THEN resultado := 'vencida';
        ELSE
            SELECT jsonb_build_array(rif_juridico) INTO destino FROM reserva_comercio WHERE codigo_credencial=p_codigo FOR SHARE;
            IF NOT FOUND THEN
                SELECT jsonb_build_array(nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito) INTO STRICT destino
                    FROM reserva_hito WHERE codigo_credencial=p_codigo FOR SHARE;
            END IF;
            -- Volver a leer el horario vigente, aunque se hubiera autorizado al emitir.
            IF NOT fn_horario_credencial(destino,reserva.fecha) THEN
                resultado := 'fuera_horario';
            ELSE
                ahora := clock_timestamp() AT TIME ZONE 'America/Caracas';
                IF ahora >= fn_vencimiento_credencial(reserva.fecha) THEN
                    estado := 'vencido';
                    resultado := 'vencida';
                ELSIF ahora < reserva.fecha THEN
                    resultado := 'anticipada';
                ELSIF NOT fn_horario_credencial(destino,ahora) THEN
                    resultado := 'fuera_horario';
                ELSE
                    resultado := 'valida';
                END IF;
            END IF;
    END CASE;
    RETURN jsonb_build_object('resultado',resultado,'estado',estado,'fecha',reserva.fecha);
END;
$$;

/**
 * @brief Ejecuta el canje de la credencial según su validación.
 * @spec SDD-AC-03
 * @param p_codigo Código identificador del objeto (varchar).
 * @param[out] respuesta Resultado de la operación (jsonb).
 * @details Orígenes consultados: credencial_digital. Escrituras declaradas: UPDATE
 * credencial_digital. Delega comprobaciones o cálculos en fn_validar_credencial,
 * fn_vencimiento_credencial.
 * @note Bloqueos explícitos de filas: FOR UPDATE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_validar_credencial
 * @see fn_vencimiento_credencial
 */
CREATE PROCEDURE sp_canjear_credencial(IN p_codigo varchar, OUT respuesta jsonb)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Tomar el bloqueo exclusivo antes de validar evita que dos canjes intenten
    -- convertir un bloqueo compartido sobre la misma fila al mismo tiempo.
    PERFORM 1 FROM credencial_digital WHERE codigo_credencial=p_codigo FOR UPDATE;
    respuesta := fn_validar_credencial(p_codigo);
    IF respuesta->>'resultado' <> 'valida' THEN RETURN; END IF;

    UPDATE credencial_digital SET estado_credencial='canjeado'
        WHERE codigo_credencial=p_codigo AND estado_credencial='emitido'
          AND fn_vencimiento_credencial(fecha_hora_programada) > (clock_timestamp() AT TIME ZONE 'America/Caracas');
    IF FOUND THEN
        respuesta := respuesta || jsonb_build_object('estado','canjeado','resultado','canjeada');
    ELSE
        respuesta := fn_validar_credencial(p_codigo);
    END IF;
END;
$$;
