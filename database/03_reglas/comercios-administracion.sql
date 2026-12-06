/**
 * @file comercios-administracion.sql
 * @author Valeria Loreto
 * @brief Registro, actualización y eliminación de comercios con sus relaciones.
 */
-- Los horarios de cada comercio, para unirlos con LEFT JOIN en vez de una subconsulta en
-- el SELECT. Sin GRANT: solo la lee la función SECURITY DEFINER.
CREATE VIEW v_comercio_horarios_admin AS
SELECT d.rif_juridico,
       jsonb_agg(jsonb_build_object('day',d.dia_semana,'opens',d.hora_apertura,'closes',d.hora_cierre)
           ORDER BY d.dia_semana,d.hora_apertura) AS horarios
FROM disponible d
GROUP BY d.rif_juridico;

-- HU-30. El id de cuenta identifica al comercio aun después de cambiar su RIF.
CREATE FUNCTION rutasvzla.fn_comercios_admin(p_cuenta integer)
RETURNS TABLE (id_cuenta integer,rif_juridico varchar,razon_social varchar,categoria_comercial varchar,
    aforo integer,permiso_sanitario varchar,cuenta_bancaria varchar,latitud numeric,longitud numeric,
    elevacion numeric,horarios jsonb)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT cc.id_cuenta,c.rif_juridico,c.razon_social,c.categoria_comercial,c.aforo,
        c.permiso_sanitario,c.cuenta_bancaria,u.latitud,u.longitud,u.elevacion,h.horarios
        FROM comercio c JOIN cuenta_comercio cc USING (rif_juridico) JOIN ubicado u USING (rif_juridico)
        LEFT JOIN v_comercio_horarios_admin h ON h.rif_juridico=c.rif_juridico
        WHERE p_cuenta IS NULL OR cc.id_cuenta=p_cuenta;
END;
$$;

CREATE PROCEDURE rutasvzla.sp_guardar_comercio(p_cuenta integer,p_rif text,p_razon text,p_categoria text,p_aforo integer,
    p_permiso text,p_banco text,p_latitud numeric,p_longitud numeric,p_elevacion numeric,p_horarios jsonb,p_clave text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE anterior varchar; nueva integer;
BEGIN
    PERFORM fn_administrador_actual();
    IF EXISTS (SELECT FROM unnest(ARRAY[p_rif,p_razon,p_categoria,p_permiso,p_banco]) campo
               WHERE nullif(btrim(campo),'') IS NULL) OR p_aforo IS NULL THEN
        RAISE EXCEPTION 'Completa los datos del comercio' USING ERRCODE='22023';
    END IF;
    IF p_latitud IS NULL OR p_longitud IS NULL OR p_elevacion IS NULL OR p_elevacion='NaN'::numeric
       OR p_latitud<>round(p_latitud,6) OR p_longitud<>round(p_longitud,6) OR p_elevacion<>round(p_elevacion,2) THEN
        RAISE EXCEPTION 'Revisa las coordenadas' USING ERRCODE='22023';
    END IF;
    IF (p_cuenta IS NULL AND p_clave IS NULL) OR
       (p_clave IS NOT NULL AND octet_length(p_clave) NOT BETWEEN 1 AND 72) THEN
        RAISE EXCEPTION 'Revisa la longitud de la contraseña' USING ERRCODE='22023';
    END IF;
    IF p_cuenta IS NULL AND p_horarios IS NULL OR p_horarios='[]'::jsonb
       OR jsonb_typeof(p_horarios)<>'array' THEN
        RAISE EXCEPTION 'Se requiere al menos una franja horaria' USING ERRCODE='22023';
    END IF;
    IF p_cuenta IS NULL THEN
        INSERT INTO comercio VALUES (p_rif,p_razon,p_categoria,p_aforo,p_permiso,p_banco);
        INSERT INTO cuenta(contrasena) VALUES (extensions.crypt(p_clave,extensions.gen_salt('bf',10)))
            RETURNING id_cuenta INTO nueva;
        INSERT INTO cuenta_comercio VALUES (p_rif,nueva);
    ELSE
        SELECT c.rif_juridico INTO STRICT anterior FROM comercio c JOIN cuenta_comercio cc USING (rif_juridico)
            WHERE cc.id_cuenta=p_cuenta FOR UPDATE OF c,cc;
        UPDATE comercio SET rif_juridico=p_rif,razon_social=p_razon,categoria_comercial=p_categoria,
            aforo=p_aforo,permiso_sanitario=p_permiso,cuenta_bancaria=p_banco WHERE rif_juridico=anterior;
        IF p_clave IS NOT NULL THEN
            UPDATE cuenta SET contrasena=extensions.crypt(p_clave,extensions.gen_salt('bf',10)) WHERE id_cuenta=p_cuenta;
        END IF;
    END IF;
    INSERT INTO ubicacion_geografica VALUES (p_latitud,p_longitud,p_elevacion) ON CONFLICT DO NOTHING;
    INSERT INTO ubicado VALUES (p_rif,p_latitud,p_longitud,p_elevacion) ON CONFLICT (rif_juridico)
        DO UPDATE SET latitud=excluded.latitud,longitud=excluded.longitud,elevacion=excluded.elevacion;
    IF p_horarios IS NOT NULL THEN
        INSERT INTO horario SELECT s.day,s.opens,s.closes
            FROM jsonb_to_recordset(p_horarios) AS s(day text,opens time,closes time) ON CONFLICT DO NOTHING;
        DELETE FROM disponible WHERE rif_juridico=p_rif;
        INSERT INTO disponible SELECT p_rif,s.day,s.opens,s.closes
            FROM jsonb_to_recordset(p_horarios) AS s(day text,opens time,closes time);
        IF EXISTS (SELECT FROM reserva_comercio r JOIN credencial_digital c USING (codigo_credencial)
            WHERE r.rif_juridico=p_rif AND NOT fn_horario_credencial(jsonb_build_array(p_rif),c.fecha_hora_programada)) THEN
            RAISE EXCEPTION 'Una reserva queda fuera del nuevo horario' USING ERRCODE='23514', CONSTRAINT='horario_comercio_reservado';
        END IF;
    END IF;
END;
$$;

CREATE PROCEDURE rutasvzla.sp_eliminar_comercio(p_cuenta integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE rif varchar;
BEGIN
    PERFORM fn_administrador_actual();
    SELECT c.rif_juridico INTO STRICT rif FROM comercio c JOIN cuenta_comercio cc USING (rif_juridico)
        WHERE cc.id_cuenta=p_cuenta FOR UPDATE OF c,cc;
    -- Las FK protegen experiencias, reservas y la cuenta de un validador. Al rechazarse
    -- cualquiera de las dos eliminaciones se revierte la operación completa.
    DELETE FROM comercio WHERE rif_juridico=rif;
    DELETE FROM cuenta WHERE id_cuenta=p_cuenta;
END;
$$;
