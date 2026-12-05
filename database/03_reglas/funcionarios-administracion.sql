/**
 * @file funcionarios-administracion.sql
 * @author Valeria Loreto
 * @brief Gestión del funcionario, su cuenta y su adscripción institucional (HU-26).
 * @see specs/actors-commerce/actores-identidades/spec.md
 */
-- HU-26. El rol habilita la rutina y la asociación de la cuenta identifica al administrador.
CREATE FUNCTION rutasvzla.fn_instituciones_para_funcionarios()
RETURNS TABLE (rif_institucional varchar, denominacion varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT e.rif_institucional,e.denominacion FROM ente_publico e ORDER BY e.denominacion;
END;
$$;

CREATE FUNCTION rutasvzla.fn_funcionarios_admin(p_institucion text)
RETURNS TABLE (id_cuenta integer,cedula_funcionario varchar,nombre_funcionario varchar,
    cargo varchar,rif_institucional varchar,denominacion varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT cf.id_cuenta,f.cedula_funcionario,f.nombre_funcionario,f.cargo,
        e.rif_institucional,e.denominacion FROM funcionario f
        JOIN cuenta_funcionario cf USING (cedula_funcionario)
        JOIN pertenece_a p USING (cedula_funcionario)
        JOIN ente_publico e ON e.rif_institucional=p.rif_institucional
        WHERE p_institucion IS NULL OR e.rif_institucional=p_institucion;
END;
$$;

/**
 * @param[in] p_cuenta Cuenta estable en edición, nula al registrar.
 * @param[in] p_clave En edición, una clave nula conserva la contraseña.
 * @transaction La adscripción, el perfil y la cuenta se escriben juntos.
 */
CREATE PROCEDURE rutasvzla.sp_guardar_funcionario(p_cuenta integer,p_cedula text,p_nombre text,
    p_cargo text,p_institucion text,p_clave text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE nueva integer; anterior varchar;
BEGIN
    PERFORM fn_administrador_actual();
    IF EXISTS (SELECT FROM unnest(ARRAY[p_cedula,p_nombre,p_cargo,p_institucion]) campo
               WHERE nullif(btrim(campo),'') IS NULL) THEN
        RAISE EXCEPTION 'Completa los datos del funcionario' USING ERRCODE='22023';
    END IF;
    IF (p_cuenta IS NULL AND p_clave IS NULL) OR
       (p_clave IS NOT NULL AND octet_length(p_clave) NOT BETWEEN 1 AND 72) THEN
        RAISE EXCEPTION 'Revisa la longitud de la contraseña' USING ERRCODE='22023';
    END IF;
    IF p_cuenta IS NULL THEN
        INSERT INTO funcionario VALUES (p_cedula,p_nombre,p_cargo);
        INSERT INTO pertenece_a VALUES (p_cedula,p_institucion);
        INSERT INTO cuenta(contrasena) VALUES (extensions.crypt(p_clave,extensions.gen_salt('bf',10)))
            RETURNING id_cuenta INTO nueva;
        INSERT INTO cuenta_funcionario VALUES (p_cedula,nueva);
    ELSE
        SELECT f.cedula_funcionario INTO STRICT anterior FROM funcionario f
            JOIN cuenta_funcionario cf USING (cedula_funcionario)
            WHERE cf.id_cuenta=p_cuenta FOR UPDATE OF f,cf;
        UPDATE funcionario SET cedula_funcionario=p_cedula,nombre_funcionario=p_nombre,cargo=p_cargo
            WHERE cedula_funcionario=anterior;
        UPDATE pertenece_a SET rif_institucional=p_institucion WHERE cedula_funcionario=p_cedula;
        IF p_clave IS NOT NULL THEN
            UPDATE cuenta SET contrasena=extensions.crypt(p_clave,extensions.gen_salt('bf',10)) WHERE id_cuenta=p_cuenta;
        END IF;
    END IF;
END;
$$;

/** @transaction Bloquea el perfil, su asociación y la cuenta antes del borrado.
 * @throws 23503 Las incidencias vinculadas impiden eliminar el historial de la cuenta.
 */
CREATE PROCEDURE rutasvzla.sp_eliminar_funcionario(p_cuenta integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE documento varchar;
BEGIN
    PERFORM fn_administrador_actual();
    SELECT f.cedula_funcionario INTO STRICT documento FROM funcionario f
        JOIN cuenta_funcionario cf USING (cedula_funcionario) JOIN cuenta c USING (id_cuenta)
        WHERE cf.id_cuenta=p_cuenta FOR UPDATE OF f,cf,c;
    IF EXISTS (SELECT FROM verifica WHERE cedula_funcionario=documento)
       OR EXISTS (SELECT FROM cierra WHERE cedula_funcionario=documento) THEN
        RAISE EXCEPTION 'El funcionario verificó o cerró incidencias.' USING ERRCODE='23503', CONSTRAINT='actividad_funcionario';
    END IF;
    DELETE FROM pertenece_a WHERE cedula_funcionario=documento;
    DELETE FROM cuenta_funcionario WHERE id_cuenta=p_cuenta;
    DELETE FROM funcionario WHERE cedula_funcionario=documento;
    DELETE FROM cuenta WHERE id_cuenta=p_cuenta;
END;
$$;
