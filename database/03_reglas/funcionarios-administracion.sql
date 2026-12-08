-- ============================================================
/**
 * @file database/03_reglas/funcionarios-administracion.sql
 * @author Valeria Loreto
 * @brief Implementa el registro, consulta, modificación y eliminación de
 * funcionarios, sus cuentas lógicas y adscripciones institucionales.
 * @spec SDD-AC-01
 *
 * @restriction RR-49, RR-50, RR-61, RR-64, RR-68
 *
 * @functions
 * 1. fn_instituciones_para_funcionarios
 * 2. fn_funcionarios_admin
 *
 * @procedures
 * 1. sp_guardar_funcionario
 * 2. sp_eliminar_funcionario
 *
 * @pre Las relaciones de identidad, los entes públicos, sus claves
 * foráneas y las funciones de resolución de identidad deben existir.
 *
 * @note Implementa las operaciones administrativas correspondientes
 * a HU-26. Los privilegios de ejecución se establecen en la fase 04.
 *
 * @security Las operaciones administrativas comprueban la identidad
 * del actor mediante fn_administrador_actual().
 */
-- ============================================================

-- Qué hace: Lista los entes a los que se puede adscribir un funcionario.
/**
 * @brief Consulta las instituciones disponibles para la adscripción de
 * funcionarios.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - rif_institucional: RIF identificador del ente público.
 * - denominacion: Denominación oficial de la institución.
 *
 * Los registros se ordenan por denominación institucional.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera los entes públicos registrados para proporcionar
 * las opciones de adscripción institucional durante el registro o
 * modificación de un funcionario.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no
 * corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad administrativa se comprueba mediante
 * fn_administrador_actual().
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION rutasvzla.fn_instituciones_para_funcionarios()
RETURNS TABLE (rif_institucional varchar, denominacion varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT e.rif_institucional,e.denominacion FROM ente_publico e ORDER BY e.denominacion;
END;
$$;

-- Qué hace: Lista los funcionarios con su cuenta y su ente para el administrador.
/**
 * @brief Consulta los funcionarios registrados, sus cuentas lógicas y
 * las instituciones a las que pertenecen.
 *
 * @param p_institucion RIF institucional del ente público (text).
 * NULL permite consultar todos los funcionarios; un RIF específico
 * restringe los resultados a la institución correspondiente.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - id_cuenta: Identificador lógico de la cuenta.
 * - cedula_funcionario: Documento de identidad del funcionario.
 * - nombre_funcionario: Nombre registrado del funcionario.
 * - cargo: Cargo desempeñado dentro de la institución.
 * - rif_institucional: RIF del ente público asociado.
 * - denominacion: Denominación oficial de la institución.
 *
 * Si no existen funcionarios que satisfagan el criterio de consulta,
 * devuelve un conjunto vacío.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Une funcionario con cuenta_funcionario y pertenece_a mediante
 * la cédula del funcionario. Recupera la información institucional
 * mediante la relación ente_publico.
 *
 * El identificador lógico de la cuenta permite reconocer al funcionario
 * durante las operaciones administrativas, incluso cuando se modifica
 * su documento de identidad.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no
 * corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER, comprueba la identidad administrativa y fija
 * search_path a rutasvzla, pg_temp.
 *
 * No devuelve las contraseñas ni sus hashes.
 *
 * @see fn_administrador_actual
 */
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

-- Qué hace: Crea o edita un funcionario con su cuenta y su ente (administrador).
/**
 * @brief Registra un funcionario o modifica su perfil, cuenta lógica
 * y adscripción institucional.
 * @restriction RR-49, RR-50, RR-61, RR-64, RR-68
 *
 * @param p_cuenta Identificador lógico de la cuenta (integer).
 * NULL indica el registro de un funcionario nuevo. Un identificador
 * existente determina el funcionario que se desea modificar.
 *
 * @param p_cedula Documento de identidad del funcionario (text).
 * @param p_nombre Nombre del funcionario (text).
 * @param p_cargo Cargo desempeñado dentro de la institución (text).
 * @param p_institucion RIF del ente público al que pertenece (text).
 *
 * @param p_clave Contraseña de acceso (text), de entre 1 y 72 bytes
 * cuando se proporciona. Es obligatoria durante el registro. Durante
 * una modificación, NULL conserva el hash existente.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El ente público indicado debe existir.
 *
 * @details Valida que los atributos obligatorios no sean nulos, vacíos
 * ni estén compuestos únicamente por espacios. También comprueba la
 * presencia y longitud de la contraseña según el tipo de operación.
 *
 * Durante el registro se crean el funcionario, su adscripción
 * institucional, su cuenta lógica y la asociación en cuenta_funcionario.
 *
 * Durante la modificación se recupera la cédula anterior mediante
 * p_cuenta y se bloquean las filas de funcionario y cuenta_funcionario
 * utilizando FOR UPDATE.
 *
 * Posteriormente se actualizan el perfil y la adscripción institucional.
 * Si se proporciona una contraseña, también se actualiza su hash.
 *
 * El identificador lógico de la cuenta permanece intacto aunque cambie
 * la cédula del funcionario. Las claves foráneas ON UPDATE CASCADE
 * propagan las modificaciones de la clave referenciada.
 *
 * @post Si la operación y las restricciones de la transacción se
 * satisfacen, el funcionario conserva una cuenta lógica y una
 * adscripción institucional válidas.
 *
 * @exception invalid_parameter_value (22023) Si faltan datos
 * obligatorios o la contraseña no satisface las condiciones de entrada.
 *
 * @exception unique_violation (23505) Si la cédula u otra clave única
 * se encuentra duplicada.
 *
 * @exception foreign_key_violation (23503) Si la institución indicada
 * no existe.
 *
 * @exception no_data_found (P0002) Si la cuenta indicada para una
 * modificación no corresponde a un funcionario existente.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no
 * corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * Las contraseñas se procesan mediante crypt() y gen_salt() de pgcrypto,
 * utilizando bcrypt con un factor de costo de 10.
 *
 * @note El perfil, la adscripción y la cuenta se modifican dentro de
 * la transacción del llamador. El procedimiento no ejecuta un COMMIT
 * propio ni revoca directamente las sesiones web existentes.
 *
 * @see fn_administrador_actual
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

-- Qué hace: Borra un funcionario si nunca verificó ni cerró incidencias.
/**
 * @brief Elimina un funcionario, su adscripción institucional y su
 * cuenta lógica, preservando el historial de gestión de incidencias.
 *
 * @param p_cuenta Identificador lógico de la cuenta asociada al
 * funcionario que se desea eliminar (integer).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El funcionario no debe haber verificado ni cerrado incidencias.
 *
 * @details Recupera la cédula del funcionario mediante cuenta_funcionario.
 * Utiliza SELECT INTO STRICT para exigir una única asociación con la
 * cuenta proporcionada.
 *
 * Bloquea las filas de funcionario, cuenta_funcionario y cuenta mediante
 * FOR UPDATE antes de comprobar las dependencias y eliminar los datos.
 *
 * Consulta verifica y cierra para determinar si el funcionario posee
 * actividad registrada en la gestión de incidencias.
 *
 * Si no existen dichas referencias, elimina las relaciones en el
 * siguiente orden:
 *
 * 1. Adscripción institucional en pertenece_a.
 * 2. Asociación de identidad en cuenta_funcionario.
 * 3. Perfil registrado en funcionario.
 * 4. Cuenta lógica en cuenta.
 *
 * Las restricciones diferidas permiten retirar las asociaciones antes
 * de eliminar las entidades correspondientes dentro de la misma
 * transacción.
 *
 * @post Si todas las eliminaciones se completan y las restricciones
 * de la transacción se satisfacen, el funcionario y su cuenta lógica
 * dejan de existir. El ente público asociado permanece intacto.
 *
 * @exception no_data_found (P0002) Si la cuenta proporcionada no
 * corresponde a un funcionario existente.
 *
 * @exception foreign_key_violation (23503) Si el funcionario verificó
 * o cerró incidencias, o existen otras referencias que impiden la
 * eliminación del funcionario o de su cuenta.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no
 * corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER, comprueba la identidad administrativa y fija
 * search_path a rutasvzla, pg_temp.
 *
 * @note La eliminación participa en la transacción del llamador.
 * Si alguna operación falla, no se confirma parcialmente el borrado.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE rutasvzla.sp_eliminar_funcionario(p_cuenta integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE documento varchar;
BEGIN
    PERFORM fn_administrador_actual();
    SELECT f.cedula_funcionario INTO STRICT documento FROM funcionario f
        JOIN cuenta_funcionario cf USING (cedula_funcionario) JOIN cuenta c USING (id_cuenta)
        WHERE cf.id_cuenta=p_cuenta FOR UPDATE OF f,cf,c;

    -- Preserva el historial de verificación y cierre de incidencias.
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