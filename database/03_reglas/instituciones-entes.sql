-- ============================================================
/**
 * @file database/03_reglas/instituciones-entes.sql
 * @author Javier Otero
 * @brief Implementa las restricciones relacionales y las operaciones
 * administrativas de los entes públicos, sus cuentas lógicas y
 * competencias territoriales.
 * @spec SDD-TP-03
 *
 * @restriction RR-16, RR-17, RR-82
 *
 * @functions
 * 1. fn_verificar_ente
 * 2. tf_ente_relaciones
 * 3. fn_hash_contrasena_ente
 * 4. fn_reemplazar_competencias
 * 5. fn_consultar_entes
 * 6. fn_consultar_competencias
 *
 * @procedures
 * 1. sp_registrar_ente
 * 2. sp_modificar_ente
 * 3. sp_eliminar_ente
 *
 * @triggers
 * 1. tg_ente_publico_ente
 * 2. tg_competencia_ente
 * 3. tg_cuenta_ente_publico_ente
 *
 * @pre Las relaciones, claves foráneas y funciones de identidad
 * administrativa deben existir.
 *
 * @note Implementa las operaciones correspondientes a HU-31.
 * Las restricciones de participación y competencia territorial
 * se verifican mediante constraint triggers diferidos.
 *
 * @security Las operaciones administrativas comprueban la identidad
 * mediante fn_administrador_actual(). Los privilegios de ejecución
 * se establecen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions para
 * los objetos compartidos y de extensiones.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog
 * y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles
 * de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- Qué hace: Revisa que el ente tenga cuenta y competencias acordes a su nivel territorial (RR-16, RR-17, RR-82).
/**
 * @brief Comprueba las participaciones obligatorias del ente público
 * y la correspondencia de sus competencias con su nivel territorial.
 * @restriction RR-16, RR-17, RR-82
 *
 * @param p_rif RIF institucional del ente público (VARCHAR).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Recupera el nivel territorial del ente y bloquea su fila
 * mediante FOR NO KEY UPDATE para coordinar las comprobaciones
 * concurrentes.
 *
 * Si el ente ya no existe, finaliza sin exigir sus asociaciones.
 *
 * Obtiene la cantidad de municipios asociados y la cantidad de
 * estados distintos a los que pertenecen dichos municipios.
 *
 * RR-16: Todo ente público debe tener competencia sobre al menos
 * un municipio.
 *
 * RR-17: Todo ente público debe tener una cuenta lógica asociada.
 *
 * RR-82: Un ente municipal debe tener competencia sobre exactamente
 * un municipio. Un ente estadal debe tener competencia sobre
 * municipios pertenecientes a un mismo estado. Para un ente nacional
 * no se establece aquí un límite de estados.
 *
 * @exception check_violation (23514) Si falta la competencia
 * territorial, la cuenta lógica o existe una incompatibilidad
 * entre las competencias y el nivel territorial.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp. Cuando se ejecuta desde una rutina SECURITY
 * DEFINER, utiliza el contexto de dicha rutina.
 *
 * @see tf_ente_relaciones
 */
CREATE FUNCTION fn_verificar_ente(p_rif VARCHAR) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_nivel VARCHAR(30);
    v_municipios INTEGER;
    v_estados INTEGER;
BEGIN
    SELECT nivel_territorial INTO v_nivel FROM ente_publico WHERE rif_institucional = p_rif FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- RR-16: participación mínima del ente público en competencia.
    SELECT count(*), count(DISTINCT nombre_estado) INTO v_municipios, v_estados
        FROM competencia WHERE rif_institucional = p_rif;
    IF v_municipios = 0 THEN
        RAISE EXCEPTION 'RR-16: el ente requiere competencia sobre algún municipio' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-82: correspondencia entre competencia y nivel territorial.
    IF (v_nivel = 'municipal' AND v_municipios <> 1) OR (v_nivel = 'estadal' AND v_estados <> 1) THEN
        RAISE EXCEPTION 'RR-82: la competencia no corresponde al nivel territorial' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-17: participación obligatoria del ente en cuenta_ente_publico.
    IF NOT EXISTS (SELECT 1 FROM cuenta_ente_publico WHERE rif_institucional = p_rif) THEN
        RAISE EXCEPTION 'RR-17: el ente requiere una cuenta' USING ERRCODE = 'check_violation';
    END IF;

END;
$$;

-- Qué hace: Revisa las reglas del ente cuando cambian sus datos o competencias (RR-16, RR-17, RR-82).
/**
 * @brief Revalida las restricciones del ente público ante
 * modificaciones de sus entidades y asociaciones.
 * @restriction RR-16, RR-17, RR-82
 *
 * @details En UPDATE y DELETE comprueba el ente identificado
 * mediante OLD.rif_institucional.
 *
 * En INSERT y UPDATE comprueba el ente identificado mediante
 * NEW.rif_institucional.
 *
 * La comprobación de ambas versiones durante UPDATE contempla
 * modificaciones del RIF institucional y de las asociaciones.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_ente
 */
CREATE FUNCTION tf_ente_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Revalida el ente anteriormente asociado.
        PERFORM fn_verificar_ente(OLD.rif_institucional);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Revalida el ente correspondiente al nuevo registro.
        PERFORM fn_verificar_ente(NEW.rif_institucional);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en ente_publico: revisa las reglas del ente cuando cambian sus datos o competencias (RR-16, RR-17, RR-82); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad relacional al modificar un ente
 * público.
 * @restriction RR-16, RR-17, RR-82
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar el ente, su cuenta y sus competencias
 * mediante sentencias independientes de una misma transacción.
 *
 * Las restricciones se comprueban al confirmar la transacción,
 * salvo evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_ente_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_ente_publico_ente
    AFTER INSERT OR UPDATE OR DELETE ON ente_publico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- Qué hace: Al insertar, modificar o borrar en competencia: revisa las reglas del ente cuando cambian sus datos o competencias (RR-16, RR-17, RR-82); se comprueba al COMMIT.
/**
 * @brief Revalida las competencias territoriales al modificar
 * las asociaciones de un ente público con los municipios.
 * @restriction RR-16, RR-82
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el ente conserve al menos un municipio
 * asociado y que sus competencias sean compatibles con su nivel
 * territorial.
 *
 * La evaluación diferida permite sustituir las competencias
 * mediante operaciones coordinadas de eliminación e inserción.
 *
 * @see tf_ente_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_competencia_ente
    AFTER INSERT OR UPDATE OR DELETE ON competencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- Qué hace: Al insertar, modificar o borrar en cuenta_ente_publico: revisa las reglas del ente cuando cambian sus datos o competencias (RR-16, RR-17, RR-82); se comprueba al COMMIT.
/**
 * @brief Revalida la participación obligatoria del ente público
 * en cuenta_ente_publico.
 * @restriction RR-17
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que los entes afectados conserven una cuenta
 * lógica al evaluar la restricción, siempre que continúen existiendo.
 *
 * @see tf_ente_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_ente_publico_ente
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_ente_publico
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ente_relaciones();

-- Qué hace: Convierte la contraseña del ente en un hash bcrypt.
/**
 * @brief Genera el hash de una contraseña de acceso institucional
 * mediante bcrypt.
 *
 * @param p_contrasena Contraseña en texto plano (TEXT), de entre
 * 1 y 72 bytes.
 *
 * @return TEXT. Hash bcrypt generado con una sal aleatoria y un
 * factor de costo de 10.
 *
 * @details Comprueba que la contraseña no sea nula y que su longitud
 * en bytes se encuentre dentro del intervalo admitido.
 *
 * Utiliza las funciones crypt() y gen_salt() de pgcrypto,
 * referenciadas explícitamente mediante el esquema extensions.
 *
 * @exception invalid_parameter_value (22023) Si la contraseña
 * es nula o su longitud se encuentra fuera del intervalo admitido.
 *
 * @security Utiliza los privilegios del invocador. La contraseña
 * recibida no debe registrarse en logs ni exponerse en las respuestas
 * de la aplicación.
 *
 * @see sp_registrar_ente
 * @see sp_modificar_ente
 */
CREATE FUNCTION fn_hash_contrasena_ente(p_contrasena TEXT) RETURNS TEXT
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_contrasena IS NULL OR octet_length(p_contrasena) NOT BETWEEN 1 AND 72 THEN
        RAISE EXCEPTION 'Contraseña inválida para el hash bcrypt' USING ERRCODE='invalid_parameter_value';
    END IF;
    RETURN extensions.crypt(p_contrasena, extensions.gen_salt('bf', 10));
END $$;

-- Qué hace: Reemplaza los municipios de competencia de un ente (RR-16, RR-82).
/**
 * @brief Sustituye el conjunto de competencias territoriales
 * asociadas a un ente público.
 * @restriction RR-16, RR-82
 *
 * @param p_rif RIF institucional del ente público (VARCHAR).
 *
 * @param p_municipios Arreglo JSONB de objetos que contienen las
 * propiedades nombre_estado y nombre_municipio.
 *
 * @return VOID. No devuelve un valor de negocio.
 *
 * @pre El ente público y los municipios indicados deben existir.
 *
 * @details Comprueba que p_municipios sea un arreglo JSONB no nulo.
 *
 * Elimina las competencias anteriores y convierte el arreglo
 * recibido en un conjunto de registros mediante jsonb_to_recordset().
 * Posteriormente inserta las nuevas asociaciones en competencia.
 *
 * @post Las competencias del ente quedan sustituidas dentro
 * de la transacción del llamador.
 *
 * @exception invalid_parameter_value (22023) Si p_municipios
 * es nulo o no corresponde a un arreglo JSONB.
 *
 * @exception foreign_key_violation (23503) Si alguna referencia
 * territorial no corresponde a un registro existente.
 *
 * @note La función no rechaza por sí sola un arreglo vacío.
 * La participación mínima y el alcance territorial se comprueban
 * mediante fn_verificar_ente() y los constraint triggers.
 *
 * @security Función auxiliar que utiliza los privilegios del
 * invocador. No comprueba directamente la identidad administrativa.
 *
 * @see fn_verificar_ente
 * @see sp_registrar_ente
 * @see sp_modificar_ente
 */
CREATE FUNCTION fn_reemplazar_competencias(p_rif VARCHAR,p_municipios JSONB) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_municipios IS NULL OR jsonb_typeof(p_municipios) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'Se requiere una lista de municipios' USING ERRCODE='invalid_parameter_value';
    END IF;

    -- Sustituye las asociaciones territoriales del ente público.
    DELETE FROM competencia WHERE rif_institucional=p_rif;
    INSERT INTO competencia(rif_institucional,nombre_estado,nombre_municipio)
        SELECT p_rif,m.nombre_estado,m.nombre_municipio
        FROM jsonb_to_recordset(p_municipios) AS m(nombre_estado TEXT,nombre_municipio TEXT);
END $$;

-- Qué hace: Registra un ente público con su cuenta y sus competencias (administrador).
/**
 * @brief Registra un ente público junto con su cuenta lógica y
 * sus competencias territoriales.
 * @restriction RR-16, RR-17, RR-61, RR-82
 *
 * @param p_rif RIF institucional del ente público (VARCHAR).
 * @param p_denominacion Denominación de la institución (VARCHAR).
 * @param p_nivel Nivel territorial del ente público (VARCHAR).
 * @param p_enlace Funcionario de enlace institucional (VARCHAR).
 * @param p_decreto Decreto de adscripción institucional (VARCHAR).
 * @param p_contrasena Contraseña de acceso institucional (TEXT).
 *
 * @param p_municipios Arreglo JSONB de objetos con las claves
 * territoriales de los municipios bajo su competencia.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre Los municipios indicados deben existir.
 *
 * @details Registra los datos institucionales en ente_publico.
 * Genera el hash de la contraseña y crea una cuenta lógica,
 * recuperando su identificador mediante RETURNING INTO.
 *
 * Establece la asociación en cuenta_ente_publico y registra
 * las competencias mediante fn_reemplazar_competencias().
 *
 * Finalmente ejecuta fn_verificar_ente() para comprobar las
 * restricciones del ente antes de finalizar el procedimiento.
 *
 * @post Si la operación y las restricciones de la transacción se
 * satisfacen, el ente queda registrado con su cuenta lógica
 * y sus competencias territoriales.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @exception invalid_parameter_value (22023) Si la contraseña
 * o el arreglo de municipios no satisfacen sus condiciones.
 *
 * @exception check_violation (23514) Si se incumplen las
 * restricciones de participación o competencia territorial.
 *
 * @exception unique_violation (23505) Si se intenta registrar
 * una clave que ya existe.
 *
 * @exception foreign_key_violation (23503) Si algún municipio
 * indicado no existe.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad administrativa se comprueba antes de registrar
 * los datos institucionales.
 *
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_ente
 * @see fn_reemplazar_competencias
 * @see fn_verificar_ente
 */
CREATE PROCEDURE sp_registrar_ente(p_rif VARCHAR,p_denominacion VARCHAR,p_nivel VARCHAR,
    p_enlace VARCHAR,p_decreto VARCHAR,p_contrasena TEXT,p_municipios JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta INTEGER;
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO ente_publico VALUES (p_rif,p_denominacion,p_nivel,p_enlace,p_decreto);
    INSERT INTO cuenta(contrasena) VALUES (fn_hash_contrasena_ente(p_contrasena))
        RETURNING id_cuenta INTO v_cuenta;

    -- RR-17: establece la identidad lógica del ente público.
    INSERT INTO cuenta_ente_publico VALUES (p_rif,v_cuenta);

    -- RR-16 y RR-82: establece y verifica su competencia territorial.
    PERFORM fn_reemplazar_competencias(p_rif,p_municipios);
    PERFORM fn_verificar_ente(p_rif);
END $$;

-- Qué hace: Lista los entes públicos registrados.
/**
 * @brief Consulta los entes públicos registrados en el sistema.
 *
 * @return SETOF ente_publico. Conjunto de registros institucionales,
 * ordenados por denominación y RIF institucional.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera todos los atributos de ente_publico, sin incluir
 * los datos de autenticación de las cuentas asociadas.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_entes() RETURNS SETOF ente_publico
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT e.* FROM ente_publico e ORDER BY e.denominacion,e.rif_institucional;
END $$;

-- Qué hace: Lista los municipios de competencia de un ente.
/**
 * @brief Consulta las competencias territoriales de un ente público.
 *
 * @param p_rif RIF institucional del ente público (VARCHAR).
 *
 * @return SETOF competencia. Conjunto de asociaciones territoriales,
 * ordenadas por estado y municipio. Devuelve un conjunto vacío
 * cuando no existen asociaciones para el RIF proporcionado.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Restringe la consulta de competencia al ente indicado.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * Esta consulta tiene alcance administrativo. No representa
 * la consulta institucional restringida mediante rv_reader y RLS.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_competencias(p_rif VARCHAR) RETURNS SETOF competencia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT c.* FROM competencia c WHERE c.rif_institucional=p_rif
        ORDER BY c.nombre_estado,c.nombre_municipio;
END $$;

-- Qué hace: Edita un ente, su contraseña opcional y sus competencias.
/**
 * @brief Modifica los datos institucionales, la contraseña opcional
 * y las competencias territoriales de un ente público.
 * @restriction RR-16, RR-17, RR-82
 *
 * @param p_rif RIF institucional actual del ente (VARCHAR).
 * @param p_nuevo_rif Nuevo RIF institucional (VARCHAR).
 * @param p_denominacion Nueva denominación institucional (VARCHAR).
 * @param p_nivel Nuevo nivel territorial (VARCHAR).
 * @param p_enlace Funcionario de enlace institucional (VARCHAR).
 * @param p_decreto Decreto de adscripción institucional (VARCHAR).
 *
 * @param p_contrasena Nueva contraseña de acceso (TEXT).
 * NULL conserva el hash de la contraseña existente.
 *
 * @param p_municipios Arreglo JSONB con las nuevas competencias
 * territoriales. Sustituye el conjunto anterior de municipios.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El ente público que se desea modificar debe existir.
 *
 * @details Actualiza los atributos institucionales mediante el
 * RIF anterior. Las claves foráneas ON UPDATE CASCADE propagan
 * el cambio de RIF hacia las relaciones dependientes correspondientes.
 *
 * Si p_contrasena no es NULL, genera un nuevo hash y actualiza
 * la cuenta lógica asociada al ente.
 *
 * Sustituye las competencias territoriales y comprueba su
 * correspondencia con el nivel territorial actualizado mediante
 * fn_verificar_ente().
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, el ente conserva su identidad lógica y presenta
 * los nuevos datos institucionales y competencias.
 *
 * @exception no_data_found (P0002) Si el RIF anterior no
 * corresponde a un ente existente.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @exception invalid_parameter_value (22023) Si la contraseña
 * o el arreglo de municipios no satisfacen sus condiciones.
 *
 * @exception check_violation (23514) Si las nuevas competencias
 * incumplen las restricciones territoriales o de integridad.
 *
 * @exception unique_violation (23505) Si alguna clave única
 * entra en conflicto con un registro existente.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note La modificación de la contraseña no revoca directamente
 * las sesiones web previamente emitidas.
 *
 * Todas las escrituras participan en la transacción del llamador.
 *
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_ente
 * @see fn_reemplazar_competencias
 * @see fn_verificar_ente
 */
CREATE PROCEDURE sp_modificar_ente(p_rif VARCHAR,p_nuevo_rif VARCHAR,p_denominacion VARCHAR,
    p_nivel VARCHAR,p_enlace VARCHAR,p_decreto VARCHAR,p_contrasena TEXT,p_municipios JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE ente_publico SET rif_institucional=p_nuevo_rif,denominacion=p_denominacion,
        nivel_territorial=p_nivel,funcionario_enlace=p_enlace,decreto_adscripcion=p_decreto
        WHERE rif_institucional=p_rif;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ente inexistente' USING ERRCODE='no_data_found'; END IF;
    IF p_contrasena IS NOT NULL THEN
        UPDATE cuenta SET contrasena=fn_hash_contrasena_ente(p_contrasena)
            WHERE id_cuenta=(SELECT id_cuenta FROM cuenta_ente_publico WHERE rif_institucional=p_nuevo_rif);
    END IF;
    PERFORM fn_reemplazar_competencias(p_nuevo_rif,p_municipios);
    PERFORM fn_verificar_ente(p_nuevo_rif);
END $$;

-- Qué hace: Borra un ente y su cuenta si no tiene funcionarios.
/**
 * @brief Elimina un ente público, sus competencias territoriales
 * y su cuenta lógica cuando las restricciones lo permiten.
 *
 * @param p_rif RIF institucional del ente que se desea eliminar
 * (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El ente debe existir y no tener funcionarios adscritos.
 *
 * @details Bloquea la fila de ente_publico mediante FOR UPDATE
 * antes de comprobar las asociaciones existentes.
 *
 * Consulta pertenece_a para determinar si existen funcionarios
 * adscritos a la institución. Si existen, rechaza la eliminación.
 *
 * Recupera el identificador lógico de la cuenta mediante
 * SELECT INTO STRICT y elimina los registros en el siguiente orden:
 *
 * 1. Competencias territoriales.
 * 2. Asociación en cuenta_ente_publico.
 * 3. Entidad institucional en ente_publico.
 * 4. Cuenta lógica en cuenta.
 *
 * Las restricciones diferidas permiten retirar las asociaciones
 * antes de eliminar las entidades correspondientes.
 *
 * @post Si todas las operaciones se completan y las restricciones
 * de la transacción se satisfacen, el ente y su cuenta lógica
 * dejan de existir.
 *
 * @exception no_data_found (P0002) Si el ente no existe o no se
 * encuentra su asociación de cuenta obligatoria.
 *
 * @exception foreign_key_violation (23503) Si el ente tiene
 * funcionarios adscritos u otras referencias que impiden
 * completar su eliminación.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note El procedimiento participa en la transacción del llamador.
 * No confirma parcialmente las eliminaciones.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_ente(p_rif VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta INTEGER;
BEGIN
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM ente_publico WHERE rif_institucional=p_rif FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Ente inexistente' USING ERRCODE='no_data_found'; END IF;

    -- Protege las adscripciones institucionales existentes.
    IF EXISTS (SELECT 1 FROM pertenece_a WHERE rif_institucional=p_rif) THEN
        RAISE EXCEPTION 'El ente tiene funcionarios asociados' USING ERRCODE='foreign_key_violation';
    END IF;

    SELECT id_cuenta INTO STRICT v_cuenta FROM cuenta_ente_publico WHERE rif_institucional=p_rif;
    DELETE FROM competencia WHERE rif_institucional=p_rif;
    DELETE FROM cuenta_ente_publico WHERE rif_institucional=p_rif;
    DELETE FROM ente_publico WHERE rif_institucional=p_rif;
    DELETE FROM cuenta WHERE id_cuenta=v_cuenta;
END $$;