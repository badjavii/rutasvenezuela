-- ============================================================
/**
 * @file database/03_reglas/visitantes-administracion.sql
 * @author Valeria Loreto
 * @brief Consulta y mantiene el perfil y la cuenta de los visitantes.
 * @spec SDD-AC-01
 *
 * @functions
 * 1. fn_visitantes_admin
 *
 * @procedures
 * 1. sp_guardar_visitante
 * 2. sp_eliminar_visitante
 *
 * @pre Las relaciones y restricciones de las fases 01 y 02 deben existir. Las
 * rutinas auxiliares de otras capacidades deben estar disponibles cuando se
 * invoquen.
 *
 * @note Implementa HU-09.1 a HU-09.4. La cuenta técnica de aplicación no
 * recibe las contraseñas almacenadas en la consulta de perfiles. Las
 * operaciones de alta, edición y eliminación coordinan perfil, cuenta y
 * asociación.
 *
 * @security Las tres rutinas comprueban la identidad administrativa mediante
 * fn_administrador_actual; la fase 04 determina los permisos de ejecución.
 */
-- ============================================================

-- Qué hace: Lista los visitantes con su cuenta para el administrador.
/**
 * @brief Consulta los perfiles de visitantes asociados a cuentas.
 *
 * @return TABLE con id_cuenta, cedula_pasaporte, nombres, apellidos,
 * pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo y
 * accesibilidad.
 *
 * @details Comprueba la identidad administrativa antes de leer datos. Une
 * visitante con cuenta_visitante por cedula_pasaporte para devolver el
 * identificador estable de la cuenta junto con el perfil. No consulta
 * cuenta.contrasena ni devuelve hashes.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La salida contiene datos
 * personales y de emergencia. Limitar el acceso a la rutina administrativa y
 * no registrar sus resultados indiscriminadamente.
 *
 * @see fn_administrador_actual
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

-- Qué hace: Crea o edita un visitante y su cuenta (administrador).
/**
 * @brief Registra o actualiza conjuntamente el perfil y la cuenta del
 * visitante.
 *
 * @param p_cuenta Identificador estable de la cuenta del visitante; NULL
 * solicita un alta (integer).
 *
 * @param p_documento Cédula o pasaporte del visitante (text).
 *
 * @param p_nombres Nombres del visitante (text).
 *
 * @param p_apellidos Apellidos del visitante (text).
 *
 * @param p_pais País de origen (text).
 *
 * @param p_idioma Idioma nativo (text).
 *
 * @param p_telefono Teléfono de emergencia (text).
 *
 * @param p_grupo Grupo sanguíneo (text).
 *
 * @param p_accesibilidad Información de accesibilidad (text).
 *
 * @param p_clave Contraseña inicial o nueva en claro; NULL en edición
 * conserva el hash (text).
 *
 * @details Valida al administrador y utiliza unnest sobre los campos del
 * perfil para detectar valores nulos, vacíos o compuestos solo por espacios.
 * Exige una contraseña en el alta y comprueba que cualquier contraseña
 * suministrada tenga de 1 a 72 bytes mediante octet_length.
 *
 * Si p_cuenta es NULL, inserta visitante, genera un hash bcrypt mediante
 * extensions.crypt y gen_salt con costo 10, recupera id_cuenta e inserta
 * cuenta_visitante. En edición, recupera de forma estricta el documento
 * anterior y bloquea visitante y cuenta_visitante con FOR UPDATE; actualiza
 * el perfil identificado por el documento anterior y solo reemplaza el hash
 * si p_clave no es NULL. Los valores recibidos no se normalizan por el hecho
 * de aplicar btrim en la validación.
 *
 * @exception 22023 (invalid_parameter_value) Si falta algún dato requerido o
 * la contraseña no cumple la condición de longitud.
 *
 * @exception no_data_found (P0002) o too_many_rows (P0003) Si SELECT INTO
 * STRICT no obtiene exactamente una fila.
 *
 * @transaction El perfil, la cuenta y su asociación se guardan en la
 * transacción del invocador.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. No almacenar ni registrar
 * la contraseña en claro. La rutina guarda el hash, no el valor de p_clave.
 *
 * @see fn_administrador_actual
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

-- Qué hace: Borra un visitante y su cuenta si no tiene actividad (rutas, recorridos, credenciales).
/**
 * @brief Elimina un visitante y su cuenta únicamente cuando no existe
 * actividad vinculada.
 *
 * @param p_cuenta Identificador estable de la cuenta del visitante (integer).
 *
 * @details Valida al administrador. Recupera el documento mediante SELECT
 * INTO STRICT y bloquea perfil, asociación y cuenta con FOR UPDATE OF v,cv,c.
 * Construye una descripción de la actividad con concat_ws y predicados EXISTS
 * sobre recorridos, evaluaciones respaldadas, credenciales, rutas propias,
 * contrataciones e incidencias.
 *
 * Si hay actividad, lanza 23503 con la etiqueta de restricción
 * actividad_visitante. En otro caso elimina cuenta_visitante, visitante y
 * cuenta, en ese orden. Las FK correspondientes preservan el historial y la
 * eliminación de la cuenta sin actividad elimina sus sesiones por la FK de
 * sesion_web, según la documentación original.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception 23503 (foreign_key_violation) Si se encuentra actividad
 * vinculada.
 *
 * @exception no_data_found (P0002) o too_many_rows (P0003) Si la búsqueda
 * estricta no devuelve exactamente una fila.
 *
 * @transaction Los bloqueos y las eliminaciones forman parte de la misma
 * transacción del invocador.
 *
 * @see fn_administrador_actual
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