-- ============================================================
/**
 * @file database/03_reglas/comercios-administracion.sql
 * @author Valeria Loreto
 * @brief Implementa el registro, consulta, modificación y eliminación de
 * comercios aliados y sus relaciones.
 * @spec SDD-AC-02
 *
 * @views
 * 1. v_comercio_horarios_admin
 *
 * @functions
 * 1. fn_comercios_admin
 *
 * @procedures
 * 1. sp_guardar_comercio
 * 2. sp_eliminar_comercio
 *
 * @pre Las relaciones, claves foráneas y reglas de actores-comercios deben
 * existir. La ejecución requiere las funciones de resolución de identidad
 * y validación de horarios de credenciales.
 *
 * @note Implementa las operaciones administrativas correspondientes a
 * HU-30.1, HU-30.2, HU-30.3 y HU-30.4.
 *
 * @security Los privilegios de ejecución se establecen en la fase 04.
 * Las operaciones administrativas comprueban la identidad del actor
 * mediante fn_administrador_actual().
 */
-- ============================================================

/**
 * @brief Agrupa los horarios de disponibilidad de cada comercio.
 *
 * @details Agrupa las filas de disponible mediante rif_juridico y construye
 * un arreglo JSONB de objetos con las siguientes propiedades:
 *
 * - day: Día de la semana.
 * - opens: Hora de apertura.
 * - closes: Hora de cierre.
 *
 * Los elementos del arreglo se ordenan por día y hora de apertura, conforme
 * al orden SQL de dichas columnas.
 *
 * @note La vista permite incorporar los horarios mediante LEFT JOIN en
 * fn_comercios_admin(), evitando una subconsulta en la lista SELECT según
 * las convenciones académicas del proyecto.
 *
 * @security Vista convencional de uso interno. No recibe una concesión
 * directa de privilegios a los actores de la aplicación.
 *
 * @see fn_comercios_admin
 */
CREATE VIEW v_comercio_horarios_admin AS
SELECT d.rif_juridico,
       jsonb_agg(jsonb_build_object('day',d.dia_semana,'opens',d.hora_apertura,'closes',d.hora_cierre)
           ORDER BY d.dia_semana,d.hora_apertura) AS horarios
FROM disponible d
GROUP BY d.rif_juridico;

-- Qué hace: Lista los comercios con sus datos para la vista del administrador.
/**
 * @brief Consulta los comercios registrados y sus datos administrativos.
 *
 * @param p_cuenta Identificador lógico de la cuenta asociada al comercio
 * (integer). NULL permite consultar todos los comercios; un identificador
 * específico restringe la consulta al comercio correspondiente.
 *
 * @return TABLE con los atributos del comercio, su identidad lógica,
 * ubicación geográfica y horarios de disponibilidad:
 *
 * - id_cuenta: Identificador lógico de la cuenta.
 * - rif_juridico: RIF jurídico del comercio.
 * - razon_social: Denominación comercial registrada.
 * - categoria_comercial: Categoría del servicio ofrecido.
 * - aforo: Capacidad máxima del comercio.
 * - permiso_sanitario: Número del permiso sanitario.
 * - cuenta_bancaria: Información bancaria del comercio.
 * - latitud: Coordenada geográfica de latitud.
 * - longitud: Coordenada geográfica de longitud.
 * - elevacion: Elevación de la ubicación geográfica.
 * - horarios: Arreglo JSONB de intervalos de disponibilidad.
 *
 * Si el identificador proporcionado no corresponde a ningún comercio,
 * devuelve un conjunto vacío.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Une comercio, cuenta_comercio y ubicado mediante el RIF jurídico.
 * Incorpora los horarios mediante LEFT JOIN con la vista auxiliar
 * v_comercio_horarios_admin.
 *
 * Utiliza el identificador lógico de la cuenta como criterio de consulta,
 * permitiendo identificar al mismo comercio aunque su RIF sea modificado.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no es
 * válida o no corresponde a un administrador.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad administrativa se comprueba mediante
 * fn_administrador_actual(). La información bancaria es sensible y debe
 * mantenerse restringida al ámbito administrativo. No devuelve el hash
 * de la contraseña.
 *
 * @see fn_administrador_actual
 * @see v_comercio_horarios_admin
 */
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

-- Qué hace: Crea o edita un comercio con su cuenta, ubicación y horarios (administrador).
/**
 * @brief Registra un comercio o modifica sus datos, cuenta lógica, ubicación
 * geográfica y horarios de disponibilidad.
 * @restriction RR-47, RR-48, RR-60, RR-61, RR-63, RR-66, RR-67, RR-119, RR-121
 *
 * @param p_cuenta Identificador lógico de la cuenta (integer). NULL indica
 * el registro de un comercio nuevo. Un valor existente identifica al
 * comercio que se desea modificar.
 *
 * @param p_rif RIF jurídico del comercio (text).
 * @param p_razon Razón social del comercio (text).
 * @param p_categoria Categoría comercial (text).
 * @param p_aforo Capacidad máxima del comercio (integer).
 * @param p_permiso Número del permiso sanitario (text).
 * @param p_banco Cuenta bancaria del comercio (text).
 * @param p_latitud Latitud geográfica (numeric), con hasta seis decimales.
 * @param p_longitud Longitud geográfica (numeric), con hasta seis decimales.
 * @param p_elevacion Elevación geográfica (numeric), con hasta dos decimales.
 *
 * @param p_horarios Arreglo JSONB no vacío de objetos con las propiedades
 * day, opens y closes. Es obligatorio al registrar un comercio. Durante
 * una modificación, NULL conserva los horarios existentes.
 *
 * @param p_clave Contraseña de acceso (text), de entre 1 y 72 bytes cuando
 * se proporciona. Es obligatoria durante el registro. Durante una
 * modificación, NULL conserva el hash de la contraseña existente.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details La operación comprende las siguientes etapas:
 *
 * 1. Validación de los datos obligatorios, precisión de las coordenadas,
 *    longitud de la contraseña y estructura básica de los horarios.
 *
 * 2. Registro o modificación del comercio según el valor de p_cuenta.
 *    Las restricciones declarativas complementan las comprobaciones de
 *    dominio, obligatoriedad y unicidad.
 *
 * 3. Registro o actualización de la ubicación geográfica. Reutiliza las
 *    coordenadas existentes en ubicacion_geografica mediante ON CONFLICT
 *    DO NOTHING y actualiza la asociación en ubicado.
 *
 * 4. Sustitución de los horarios cuando p_horarios no es NULL. Incorpora
 *    los intervalos al catálogo horario y reemplaza las asociaciones
 *    existentes en disponible.
 *
 * 5. Comprobación de las reservas asociadas al comercio. Rechaza la
 *    modificación si alguna fecha y hora programada queda fuera de los
 *    nuevos intervalos de disponibilidad.
 *
 * Durante el registro se crean el comercio, su cuenta lógica y la
 * asociación en cuenta_comercio.
 *
 * Durante la modificación se identifica el RIF anterior mediante la
 * cuenta lógica. Las filas de comercio y cuenta_comercio se bloquean con
 * FOR UPDATE antes de actualizar los datos.
 *
 * El identificador lógico de la cuenta permanece intacto aunque cambie
 * el RIF jurídico. Las claves foráneas ON UPDATE CASCADE propagan las
 * modificaciones de la clave referenciada.
 *
 * @post Si la operación y las restricciones de la transacción se satisfacen,
 * el comercio conserva su cuenta, ubicación y horarios obligatorios.
 * El procedimiento no ejecuta un COMMIT propio.
 *
 * @exception invalid_parameter_value (22023) Si faltan datos obligatorios,
 * las coordenadas no satisfacen las comprobaciones de entrada, la
 * contraseña tiene una longitud inválida o los horarios no presentan
 * la estructura requerida.
 *
 * @exception check_violation (23514) Si alguna reserva queda fuera del
 * nuevo horario o se incumplen restricciones que utilizan dicho código.
 *
 * @exception unique_violation (23505) Si el RIF, la razón social u otra
 * clave única se encuentra duplicada.
 *
 * @exception no_data_found (P0002) Si la cuenta indicada para una
 * modificación no tiene un comercio asociado.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no
 * corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER, comprueba la identidad administrativa y fija search_path a
 * rutasvzla, pg_temp.
 *
 * Las contraseñas se procesan mediante crypt() y gen_salt() de pgcrypto,
 * utilizando bcrypt con un factor de costo de 10. No deben registrarse
 * los valores de p_clave ni exponerse los datos bancarios.
 *
 * @note La modificación de la contraseña no revoca por sí sola las sesiones
 * web previamente emitidas.
 *
 * @see fn_administrador_actual
 * @see fn_horario_credencial
 */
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

-- Qué hace: Borra un comercio y su cuenta si no tiene registros que lo impidan.
/**
 * @brief Elimina un comercio y su cuenta lógica cuando las restricciones
 * de integridad referencial lo permiten.
 *
 * @param p_cuenta Identificador lógico de la cuenta asociada al comercio
 * que se desea eliminar (integer).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El comercio debe existir y no presentar referencias que impidan
 * su eliminación o la de su cuenta.
 *
 * @details Recupera el RIF jurídico del comercio mediante cuenta_comercio.
 * Utiliza SELECT INTO STRICT para exigir la existencia de una única
 * asociación correspondiente al identificador proporcionado.
 *
 * Bloquea las filas de comercio y cuenta_comercio mediante FOR UPDATE
 * antes de ejecutar las eliminaciones.
 *
 * Elimina primero el comercio, permitiendo que las claves foráneas
 * ON DELETE CASCADE retiren sus asociaciones en cuenta_comercio, ubicado
 * y disponible. Posteriormente elimina la cuenta lógica.
 *
 * Las ubicaciones geográficas y horarios de los catálogos compartidos
 * no se eliminan mediante estas operaciones.
 *
 * Las referencias protegidas desde experiencias, reservas y cuentas
 * validadoras pueden impedir la eliminación del comercio o de la cuenta,
 * conforme a las acciones referenciales de la fase 02.
 *
 * @post Si ambas eliminaciones se completan y las restricciones de la
 * transacción se satisfacen, el comercio y su cuenta lógica dejan de
 * existir.
 *
 * @exception no_data_found (P0002) Si el identificador proporcionado no
 * corresponde a un comercio existente.
 *
 * @exception foreign_key_violation (23503) Si existen referencias que
 * impiden eliminar el comercio o su cuenta lógica.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual no
 * corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER, comprueba la identidad administrativa y fija search_path a
 * rutasvzla, pg_temp.
 *
 * @note El procedimiento no confirma parcialmente sus operaciones. Si
 * alguna eliminación falla, el error impide completar la operación.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE rutasvzla.sp_eliminar_comercio(p_cuenta integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE rif varchar;
BEGIN
    PERFORM fn_administrador_actual();
    SELECT c.rif_juridico INTO STRICT rif FROM comercio c JOIN cuenta_comercio cc USING (rif_juridico)
        WHERE cc.id_cuenta=p_cuenta FOR UPDATE OF c,cc;
    -- Las FK protegen las referencias existentes al comercio y su cuenta lógica.
    DELETE FROM comercio WHERE rif_juridico=rif;
    DELETE FROM cuenta WHERE id_cuenta=p_cuenta;
END;
$$;