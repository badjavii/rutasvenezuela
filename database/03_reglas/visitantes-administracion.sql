/**
 * @file database/03_reglas/visitantes-administracion.sql
 * @author Valeria Loreto
 * @brief Consulta y mantenimiento del perfil y la cuenta del visitante. HU-09.1 a HU-09.4.
 * @see specs/actors-commerce/actores-identidades/spec.md
 * @spec SDD-AC-01
 */
/**
 * @brief Visitantes admin.
 * @spec SDD-AC-01
 * @return TABLE (id_cuenta integer, cedula_pasaporte varchar, nombres varchar, apellidos
 * varchar, pais_origen varchar, idioma_nativo varchar, telefono_emergencia varchar,
 * grupo_sanguineo varchar, accesibilidad varchar). Resultado según los parámetros de la
 * rutina.
 * @details Orígenes consultados: visitante, cuenta_visitante. Delega comprobaciones o
 * cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * security Comprueba la identidad administrativa antes de devolver datos personales.
 */
CREATE FUNCTION rutasvzla.fn_visitantes_admin()
RETURNS TABLE (id_cuenta integer, cedula_pasaporte varchar, nombres varchar, apellidos varchar,
    pais_origen varchar, idioma_nativo varchar, telefono_emergencia varchar,
    grupo_sanguineo varchar, accesibilidad varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT cv.id_cuenta,v.cedula_pasaporte,v.nombres,v.apellidos,v.pais_origen,
        v.idioma_nativo,v.telefono_emergencia,v.grupo_sanguineo,v.accesibilidad
        FROM visitante v JOIN cuenta_visitante cv USING (cedula_pasaporte);
END;
$$;

/**
 * @brief Guardar visitante.
 * @spec SDD-AC-01
 * @param p_cuenta cuenta (integer).
 * @param p_documento documento (text).
 * @param p_nombres nombres (text).
 * @param p_apellidos apellidos (text).
 * @param p_pais pais (text).
 * @param p_idioma idioma (text).
 * @param p_telefono telefono (text).
 * @param p_grupo grupo (text).
 * @param p_accesibilidad accesibilidad (text).
 * @param p_clave clave (text).
 * @details Orígenes consultados: unnest, cuenta_visitante, visitante. Escrituras declaradas:
 * INSERT INTO visitante; INSERT INTO cuenta; INSERT INTO cuenta_visitante; UPDATE visitante;
 * UPDATE cuenta. Delega comprobaciones o cálculos en fn_administrador_actual.
 * @note Bloqueos de filas: FOR UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 22023 Completa los datos del visitante; Revisa la longitud de la contraseña.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_cuenta Identificador estable en edición. Un valor nulo solicita un alta.
 * param[in] p_clave Contraseña inicial o nueva. Un valor nulo en edición conserva el hash.
 * transaction El perfil, la cuenta y su asociación se guardan en la misma transacción.
 */
CREATE PROCEDURE rutasvzla.sp_guardar_visitante(p_cuenta integer,p_documento text,p_nombres text,
    p_apellidos text,p_pais text,p_idioma text,p_telefono text,p_grupo text,p_accesibilidad text,p_clave text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE cuenta_nueva integer; documento_anterior varchar;
BEGIN
    PERFORM fn_administrador_actual();
    IF EXISTS (SELECT FROM unnest(ARRAY[p_documento,p_nombres,p_apellidos,p_pais,p_idioma,p_telefono,
            p_grupo,p_accesibilidad]) AS campo WHERE nullif(btrim(campo),'') IS NULL) THEN
        RAISE EXCEPTION 'Completa los datos del visitante' USING ERRCODE='22023';
    END IF;
    IF (p_cuenta IS NULL AND p_clave IS NULL) OR
       (p_clave IS NOT NULL AND octet_length(p_clave) NOT BETWEEN 1 AND 72) THEN
        RAISE EXCEPTION 'Revisa la longitud de la contraseña' USING ERRCODE='22023';
    END IF;
    IF p_cuenta IS NULL THEN
        INSERT INTO visitante VALUES (p_documento,p_nombres,p_apellidos,p_pais,p_idioma,p_telefono,p_grupo,p_accesibilidad);
        INSERT INTO cuenta(contrasena) VALUES (extensions.crypt(p_clave,extensions.gen_salt('bf',10)))
            RETURNING id_cuenta INTO cuenta_nueva;
        INSERT INTO cuenta_visitante VALUES (p_documento,cuenta_nueva);
    ELSE
        SELECT cv.cedula_pasaporte INTO STRICT documento_anterior FROM cuenta_visitante cv
            JOIN visitante v USING (cedula_pasaporte) WHERE cv.id_cuenta=p_cuenta FOR UPDATE OF v,cv;
        UPDATE visitante SET cedula_pasaporte=p_documento,nombres=p_nombres,apellidos=p_apellidos,
            pais_origen=p_pais,idioma_nativo=p_idioma,telefono_emergencia=p_telefono,
            grupo_sanguineo=p_grupo,accesibilidad=p_accesibilidad WHERE cedula_pasaporte=documento_anterior;
        IF p_clave IS NOT NULL THEN
            UPDATE cuenta SET contrasena=extensions.crypt(p_clave,extensions.gen_salt('bf',10)) WHERE id_cuenta=p_cuenta;
        END IF;
    END IF;
END;
$$;

/**
 * @brief Eliminar visitante.
 * @spec SDD-AC-01
 * @param p_cuenta cuenta (integer).
 * @details Orígenes consultados: cuenta_visitante, visitante, cuenta, realiza,
 * respaldada_por, adquiere, crea, contrata_visitante, genera. Escrituras declaradas: DELETE
 * FROM cuenta_visitante; DELETE FROM visitante; DELETE FROM cuenta. Delega comprobaciones o
 * cálculos en fn_administrador_actual.
 * @note Bloqueos de filas: FOR UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception 23503 El visitante tiene %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * transaction Bloquea la cuenta, el perfil y su asociación antes de comprobar actividad.
 * throws 23503 Si hay actividad vinculada. Al eliminar una cuenta sin actividad, la FK
 * de sesion_web elimina sus sesiones.
 */
CREATE PROCEDURE rutasvzla.sp_eliminar_visitante(p_cuenta integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE documento varchar; actividad text;
BEGIN
    PERFORM fn_administrador_actual();
    SELECT cv.cedula_pasaporte INTO STRICT documento FROM cuenta_visitante cv
        JOIN visitante v USING (cedula_pasaporte) JOIN cuenta c USING (id_cuenta)
        WHERE cv.id_cuenta=p_cuenta FOR UPDATE OF v,cv,c;
    actividad := concat_ws(', ',
        CASE WHEN EXISTS (SELECT FROM realiza WHERE cedula_pasaporte=documento) THEN 'recorridos' END,
        CASE WHEN EXISTS (SELECT FROM realiza JOIN respaldada_por USING (id_recorrido)
                          WHERE cedula_pasaporte=documento) THEN 'evaluaciones' END,
        CASE WHEN EXISTS (SELECT FROM adquiere WHERE cedula_pasaporte=documento) THEN 'credenciales' END,
        CASE WHEN EXISTS (SELECT FROM crea WHERE cedula_pasaporte=documento) THEN 'rutas propias' END,
        CASE WHEN EXISTS (SELECT FROM contrata_visitante WHERE cedula_pasaporte=documento) THEN 'contrataciones de guía' END,
        CASE WHEN EXISTS (SELECT FROM genera WHERE id_cuenta=p_cuenta) THEN 'incidencias' END);
    IF actividad<>'' THEN
        RAISE EXCEPTION 'El visitante tiene %.',actividad USING ERRCODE='23503', CONSTRAINT='actividad_visitante';
    END IF;
    DELETE FROM cuenta_visitante WHERE id_cuenta=p_cuenta;
    DELETE FROM visitante WHERE cedula_pasaporte=documento;
    DELETE FROM cuenta WHERE id_cuenta=p_cuenta;
END;
$$;
