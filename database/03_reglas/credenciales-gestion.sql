-- ============================================================
/**
 * @file database/03_reglas/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Implementa las restricciones relacionales y las operaciones
 * de adquisición, consulta, cancelación, validación y canje de
 * credenciales digitales.
 * @spec SDD-AC-03
 *
 * @restriction RR-72, RR-73, RR-127, RR-128, RR-129, RR-130,
 * RR-131, RR-132, RR-133, RR-134
 *
 * @views
 * 1. v_destino_credencial
 * 2. v_validador_credencial
 *
 * @functions
 * 1. fn_verificar_vinculos_credencial
 * 2. tf_vinculos_credencial
 * 3. fn_opciones_credencial
 * 4. fn_horario_credencial
 * 5. fn_vencimiento_credencial
 * 6. fn_estado_credencial
 * 7. fn_mis_credenciales
 * 8. fn_validar_credencial
 *
 * @procedures
 * 1. sp_adquirir_credencial
 * 2. sp_cancelar_credencial
 * 3. sp_canjear_credencial
 *
 * @triggers
 * 1. tg_credencial_digital_vinculos_credencial
 * 2. tg_adquiere_vinculos_credencial
 * 3. tg_valida_vinculos_credencial
 * 4. tg_reserva_hito_vinculos_credencial
 * 5. tg_reserva_comercio_vinculos_credencial
 *
 * @pre Las relaciones, claves foráneas, funciones de identidad y
 * restricciones declarativas correspondientes deben existir.
 *
 * @note Los constraint triggers se generan mediante un bloque
 * PL/pgSQL. Las comprobaciones temporales utilizan la hora local
 * de Venezuela (America/Caracas).
 *
 * @security La identidad del adquirente y del validador se obtiene
 * del contexto transaccional. Los privilegios de ejecución se
 * establecen en la fase 04.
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

-- Qué hace: Revisa que la credencial tenga comprador, un único destino y el validador correcto (RR-72, RR-73, RR-128 a RR-130).
/**
 * @brief Comprueba las participaciones obligatorias de una credencial,
 * la exclusividad de su destino y la correspondencia de su validador.
 * @restriction RR-72, RR-73, RR-128, RR-129, RR-130
 *
 * @param p_codigo Código identificador de la credencial (varchar).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Bloquea la fila de credencial_digital mediante FOR UPDATE
 * para coordinar las comprobaciones concurrentes sobre la credencial.
 *
 * Si la credencial ya no existe, finaliza sin exigir sus asociaciones.
 *
 * Comprueba las siguientes condiciones:
 *
 * RR-72: Debe existir un visitante adquirente.
 *
 * RR-73: Debe existir una cuenta validadora.
 *
 * RR-128: La credencial debe reservar exactamente un tipo de destino,
 * representado por reserva_hito o reserva_comercio, pero no ambos.
 *
 * RR-129: La cuenta validadora debe corresponder a un guía o comercio.
 *
 * RR-130: Cuando el validador es un comercio y el destino reservado
 * también es un comercio, ambos deben corresponder al mismo RIF.
 *
 * Utiliza FOR SHARE sobre la asociación de identidad del validador
 * para protegerla frente a modificaciones concurrentes incompatibles.
 *
 * @exception check_violation (23514) Si falta el adquirente, el
 * validador, existe una combinación inválida de destinos o la
 * identidad del validador no corresponde a la reserva.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp. Cuando se ejecuta desde tf_vinculos_credencial(),
 * opera dentro del contexto SECURITY DEFINER de dicha función.
 *
 * @see tf_vinculos_credencial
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

    -- RR-72, RR-73 y RR-128: adquirente, validador y destino exclusivo.
    IF cuenta_validadora IS NULL OR NOT EXISTS (SELECT FROM adquiere WHERE codigo_credencial=p_codigo)
        OR tiene_hito = (comercio_reservado IS NOT NULL) THEN
        RAISE EXCEPTION 'La credencial requiere visitante, validador y un único destino' USING ERRCODE='23514';
    END IF;

    -- RR-129 y RR-130: tipo de actor y correspondencia del validador.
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

-- Qué hace: Revisa los vínculos obligatorios de la credencial cuando cambian sus tablas (RR-72, RR-73, RR-128 a RR-130).
/**
 * @brief Revalida las relaciones obligatorias de una credencial ante
 * modificaciones de las tablas que intervienen en su adquisición,
 * reserva y validación.
 * @restriction RR-72, RR-73, RR-128, RR-129, RR-130
 *
 * @details En DELETE comprueba la credencial identificada mediante
 * OLD.codigo_credencial.
 *
 * En INSERT y UPDATE comprueba la credencial identificada mediante
 * NEW.codigo_credencial. Si UPDATE modifica el código, también
 * comprueba la credencial anteriormente asociada.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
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
 * @brief Genera los constraint triggers que verifican las relaciones
 * obligatorias de las credenciales digitales.
 * @restriction RR-72, RR-73, RR-128, RR-129, RR-130
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Recorre las relaciones credencial_digital, adquiere,
 * valida, reserva_hito y reserva_comercio mediante FOREACH.
 *
 * Construye dinámicamente las sentencias CREATE CONSTRAINT TRIGGER
 * utilizando format() con el especificador %I para representar
 * correctamente los identificadores SQL.
 *
 * La evaluación diferida permite registrar la credencial y sus
 * asociaciones mediante sentencias independientes dentro de una
 * misma transacción.
 *
 * Las restricciones se comprueban al confirmar la transacción,
 * salvo evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_vinculos_credencial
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

/**
 * @brief Unifica los comercios y los hitos patrimoniales disponibles
 * como opciones de destino para una credencial.
 *
 * @details Construye una relación auxiliar mediante UNION ALL con
 * los siguientes atributos:
 *
 * - key: Arreglo JSONB que representa la clave natural del destino.
 * - label: Descripción legible del destino.
 *
 * Los comercios se identifican mediante un arreglo de un componente
 * que contiene su RIF jurídico.
 *
 * Los hitos se identifican mediante un arreglo de cuatro componentes
 * que contiene estado, municipio, parroquia y nombre del hito.
 *
 * @note La vista evita utilizar una subconsulta en la cláusula FROM.
 * No comprueba la disponibilidad del destino para una fecha concreta.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_opciones_credencial
 * @see fn_horario_credencial
 */
CREATE VIEW v_destino_credencial AS
SELECT jsonb_build_array(rif_juridico) AS key, razon_social || ' · ' || rif_juridico AS label FROM comercio
UNION ALL
SELECT jsonb_build_array(nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito),
    concat_ws(' · ',nombre_hito,nombre_parroquia,nombre_municipio,nombre_estado) FROM hito;

/**
 * @brief Unifica las cuentas de guías y comercios que pueden actuar
 * como validadores de credenciales.
 * @restriction RR-129, RR-130
 *
 * @details Construye una relación auxiliar mediante UNION ALL con
 * los siguientes atributos:
 *
 * - id: Identificador lógico de la cuenta validadora.
 * - label: Descripción legible del guía o comercio.
 * - rif: RIF jurídico del comercio; NULL cuando el actor es un guía.
 *
 * El identificador lógico permite seleccionar al validador sin
 * utilizar directamente las distintas claves naturales de los actores.
 *
 * @note La vista presenta candidatos a validación. La correspondencia
 * entre el validador seleccionado y el destino se comprueba mediante
 * fn_verificar_vinculos_credencial().
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_opciones_credencial
 * @see fn_verificar_vinculos_credencial
 */
CREATE VIEW v_validador_credencial AS
SELECT id_cuenta AS id, 'Guía · ' || rtn || ' · ' || codigo_licencia AS label, NULL::varchar AS rif FROM cuenta_guia
UNION ALL
SELECT id_cuenta, 'Comercio · ' || razon_social || ' · ' || rif_juridico, rif_juridico
FROM cuenta_comercio JOIN comercio USING (rif_juridico);

-- Qué hace: Devuelve los hitos, comercios y experiencias que se pueden elegir al comprar una credencial.
/**
 * @brief Recupera las opciones necesarias para adquirir una
 * credencial digital.
 *
 * @return JSONB con las siguientes propiedades:
 *
 * - destinations: Arreglo de destinos y sus claves naturales.
 * - validators: Arreglo de cuentas validadoras y sus descripciones.
 * - promotions: Arreglo de claves de experiencias turísticas,
 *   representadas mediante título y fecha de activación.
 *
 * Cada colección se representa mediante un arreglo vacío cuando
 * no existen registros.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 *
 * @details Consulta las vistas auxiliares de destinos y validadores,
 * y selecciona las experiencias cuya fecha de vencimiento no es
 * anterior al día actual de Venezuela.
 *
 * Utiliza agregaciones JSONB independientes para construir las
 * colecciones sin subconsultas en la lista SELECT.
 *
 * @note Las opciones no constituyen una autorización definitiva
 * de la adquisición. La disponibilidad, vigencia, cupo y destino
 * incluido se comprueban al registrar la credencial.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un visitante válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_visitante_actual
 * @see v_destino_credencial
 * @see v_validador_credencial
 * @see sp_adquirir_credencial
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

-- Qué hace: Dice si el destino está abierto en la fecha y hora pedidas (RR-132).
/**
 * @brief Determina si un destino se encuentra disponible en la fecha
 * y hora indicadas.
 * @restriction RR-132
 *
 * @param p_destino Arreglo JSONB que representa la clave del destino.
 * Contiene un componente para comercios o cuatro componentes para hitos.
 *
 * @param p_fecha Fecha y hora local de Venezuela que se desea
 * comprobar (timestamp).
 *
 * @return boolean. TRUE si el destino posee un intervalo de
 * disponibilidad aplicable o corresponde a un hito de libre acceso;
 * FALSE si no satisface dichas condiciones.
 *
 * @pre El llamador debe proporcionar una clave de destino con la
 * estructura esperada y una fecha interpretada en hora de Venezuela.
 *
 * @details Obtiene el día de la semana mediante extract(isodow)
 * y recupera la hora mediante una conversión al tipo time.
 *
 * Para comercios, comprueba los intervalos registrados en disponible.
 * Para hitos, consulta libre_acceso y, cuando corresponde, los
 * intervalos registrados en abre.
 *
 * La hora de apertura es inclusiva y la hora de cierre es exclusiva.
 * Por tanto, una reserva en el instante exacto de cierre no se
 * considera disponible.
 *
 * Utiliza FOR SHARE sobre las filas consultadas para coordinar
 * las comprobaciones con modificaciones concurrentes del destino
 * y sus horarios.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @note La función comprueba horarios; no determina por sí sola
 * la autorización del actor ni la validez completa de la credencial.
 *
 * @see sp_adquirir_credencial
 * @see fn_validar_credencial
 */
CREATE FUNCTION fn_horario_credencial(p_destino jsonb, p_fecha timestamp) RETURNS boolean
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    dia text := (ARRAY['lunes','martes','miércoles','jueves','viernes','sábado','domingo'])[extract(isodow FROM p_fecha)::integer];
    hora time := p_fecha::time;
    libre boolean;
BEGIN
    IF jsonb_array_length(p_destino)=1 THEN
        -- Coordina la comprobación con los cambios de horario o RIF.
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

-- Qué hace: Compra una credencial digital para el visitante de la sesión con su destino y validador (RR-127 a RR-134).
/**
 * @brief Registra una credencial digital junto con su adquirente,
 * destino reservado, validador y experiencia turística opcional.
 * @restriction RR-72, RR-73, RR-127, RR-128, RR-129, RR-130,
 * RR-131, RR-132, RR-133, RR-134
 *
 * @param p_fecha Fecha y hora programada de la visita (timestamp),
 * expresada en hora local de Venezuela. Debe ser futura y coincidir
 * con una hora en punto.
 *
 * @param p_monto Monto abonado por la credencial (numeric).
 * @param p_grupo Cantidad de beneficiarios (integer).
 *
 * @param p_destino Arreglo JSONB con la clave natural del destino:
 * un componente para un comercio o cuatro para un hito.
 *
 * @param p_validador Identificador lógico de la cuenta validadora
 * seleccionada (integer).
 *
 * @param p_experiencia Arreglo JSONB con el título y la fecha de
 * activación de una experiencia turística. NULL indica que la
 * credencial no está amparada por una experiencia.
 *
 * @param[out] codigo Código de la credencial generada (varchar),
 * representado mediante 30 caracteres hexadecimales en mayúsculas.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre El destino debe estar disponible en la fecha programada.
 *
 * @details Comprueba que la fecha sea finita, posterior al instante
 * actual de Venezuela y coincida con una hora en punto.
 *
 * Valida la estructura de p_destino y comprueba su disponibilidad
 * mediante fn_horario_credencial().
 *
 * Si se selecciona una experiencia, comprueba la existencia de su
 * edición, la vigencia para la fecha programada, el cupo máximo y
 * la inclusión del destino reservado.
 *
 * Utiliza FOR SHARE sobre la experiencia y el vínculo con el destino
 * para coordinar la adquisición con modificaciones concurrentes.
 *
 * Genera el código mediante 15 bytes aleatorios de pgcrypto y
 * registra la credencial con estado inicial emitido.
 *
 * Posteriormente crea las asociaciones en adquiere, reserva_hito
 * o reserva_comercio, valida y, cuando corresponde, ampara.
 *
 * Las restricciones declarativas y los constraint triggers
 * complementan las comprobaciones de integridad.
 *
 * @post Si la operación y las restricciones de la transacción se
 * satisfacen, la credencial queda emitida con sus asociaciones.
 *
 * @exception check_violation (23514) Si la fecha no es válida,
 * no corresponde a una hora en punto, el destino no está disponible,
 * la experiencia no cubre la fecha o cantidad de beneficiarios,
 * el destino no pertenece a la experiencia o se incumplen otras
 * restricciones de integridad.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un visitante válido.
 *
 * @exception foreign_key_violation (23503) Si alguna referencia
 * obligatoria no corresponde a un registro existente.
 *
 * @exception unique_violation (23505) Si el código generado coincide
 * con una credencial existente.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad del adquirente se obtiene mediante fn_visitante_actual(),
 * no mediante un documento proporcionado por el cliente.
 *
 * @note El cupo comprobado corresponde a la cantidad de beneficiarios
 * de esta credencial, no a un cálculo acumulado de todas las reservas.
 *
 * @see fn_visitante_actual
 * @see fn_horario_credencial
 * @see fn_verificar_vinculos_credencial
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

    -- RR-132: disponibilidad del destino en la fecha programada.
    IF p_destino IS NULL OR jsonb_typeof(p_destino)<>'array' OR jsonb_array_length(p_destino) NOT IN (1,4)
        OR NOT fn_horario_credencial(p_destino,p_fecha) THEN
        RAISE EXCEPTION 'Destino u horario no disponible' USING ERRCODE='23514', CONSTRAINT='ck_credencial_horario';
    END IF;

    -- RR-133 y RR-134: inclusión del destino, vigencia y cupo.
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

    -- Genera la identidad de la credencial mediante bytes aleatorios.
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

-- Qué hace: Calcula desde cuándo una credencial queda vencida (RR-131).
/**
 * @brief Calcula el instante a partir del cual una credencial se
 * considera vencida.
 * @restriction RR-131
 *
 * @param p_fecha Fecha y hora programada de la visita (timestamp).
 *
 * @return timestamp correspondiente al inicio del minuto siguiente
 * al de la cita. NULL si p_fecha es NULL.
 *
 * @details Trunca los segundos y fracciones de segundo mediante
 * date_trunc() y agrega un intervalo de un minuto.
 *
 * Por ejemplo, una visita programada a las 10:00 vence a las 10:01.
 * La función también conserva este criterio para credenciales cuya
 * fecha programada no coincida con una hora en punto.
 *
 * @note Se declara IMMUTABLE porque el resultado depende únicamente
 * del argumento recibido, y STRICT porque un argumento nulo produce
 * directamente un resultado nulo.
 */
CREATE FUNCTION fn_vencimiento_credencial(p_fecha timestamp) RETURNS timestamp
LANGUAGE sql IMMUTABLE STRICT AS $$
    SELECT date_trunc('minute',p_fecha) + interval '1 minute';
$$;

-- Qué hace: Devuelve el estado real de la credencial: emitida, canjeada, cancelada o vencida (RR-131).
/**
 * @brief Determina el estado efectivo de una credencial según su
 * estado almacenado y su vencimiento.
 * @restriction RR-131
 *
 * @param p_estado Estado almacenado de la credencial (varchar).
 * @param p_fecha Fecha y hora programada de la visita (timestamp).
 *
 * @return varchar. Devuelve vencido cuando la credencial está
 * emitida y ha alcanzado su instante de vencimiento. En los demás
 * casos devuelve el estado recibido.
 *
 * @details Compara el vencimiento con statement_timestamp()
 * convertido a la hora local de Venezuela.
 *
 * Se declara STABLE porque utiliza el instante de inicio de la
 * sentencia, que permanece constante durante su ejecución.
 *
 * @note Calcula el estado para efectos de consulta. No modifica
 * el estado almacenado en credencial_digital.
 *
 * @see fn_vencimiento_credencial
 */
CREATE FUNCTION fn_estado_credencial(p_estado varchar,p_fecha timestamp) RETURNS varchar
LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN p_estado='emitido' AND rutasvzla.fn_vencimiento_credencial(p_fecha) <= (statement_timestamp() AT TIME ZONE 'America/Caracas')
                THEN 'vencido' ELSE p_estado END;
$$;

-- Qué hace: Lista las credenciales compradas por el visitante de la sesión.
/**
 * @brief Consulta las credenciales adquiridas por el visitante actual.
 *
 * @return SETOF jsonb. Cada elemento contiene las siguientes
 * propiedades:
 *
 * - codigo: Identificador de la credencial.
 * - fecha: Fecha y hora programada.
 * - monto: Monto abonado.
 * - beneficiarios: Cantidad de beneficiarios.
 * - estado: Estado efectivo de la credencial.
 * - destino: Nombre del hito o razón social del comercio reservado.
 * - experiencia: Título de la experiencia asociada, cuando existe.
 *
 * Los registros se ordenan por fecha programada descendente y
 * código de credencial.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 *
 * @details Recupera las credenciales mediante adquiere y
 * credencial_digital, restringiendo los resultados al documento
 * del visitante obtenido desde el contexto transaccional.
 *
 * Incorpora los destinos y experiencias opcionales mediante LEFT
 * JOIN. Utiliza fn_estado_credencial() para presentar el estado
 * efectivo sin modificar los datos almacenados.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un visitante válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La consulta se restringe a las credenciales adquiridas por
 * el visitante actual.
 *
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

-- Qué hace: Cancela una credencial propia que esté emitida y no vencida (RR-131).
/**
 * @brief Cancela una credencial emitida y no vencida perteneciente
 * al visitante actual.
 * @restriction RR-131
 *
 * @param p_codigo Código identificador de la credencial que se desea
 * cancelar (varchar).
 *
 * @pre La cuenta actual debe corresponder al visitante adquirente.
 * @pre La credencial debe estar emitida y no haber vencido.
 *
 * @details Recupera la credencial y su asociación de adquisición,
 * restringiendo la búsqueda al visitante actual.
 *
 * Bloquea la credencial mediante FOR UPDATE y la asociación en
 * adquiere mediante FOR SHARE para coordinar la cancelación con
 * operaciones concurrentes.
 *
 * Comprueba el estado almacenado y compara el vencimiento con el
 * instante actual de Venezuela mediante clock_timestamp().
 *
 * Si las condiciones se satisfacen, actualiza el estado a cancelado
 * sin eliminar la credencial ni sus asociaciones.
 *
 * @post Si la operación se confirma, la credencial queda cancelada.
 *
 * @exception insufficient_privilege (42501) Si la identidad no es
 * válida o la credencial no pertenece al visitante actual.
 *
 * @exception check_violation (23514) Si la credencial no se encuentra
 * emitida o ya alcanzó su instante de vencimiento.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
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

-- Qué hace: Le dice al guía o comercio si una credencial es válida para usarse ahora (RR-129 a RR-132).
/**
 * @brief Comprueba la validez de una credencial desde la perspectiva
 * de un guía o comercio.
 * @restriction RR-73, RR-129, RR-130, RR-131, RR-132
 *
 * @param p_codigo Código identificador de la credencial (varchar).
 *
 * @return JSONB con el resultado de la comprobación y, según el caso,
 * el estado efectivo y la fecha programada de la credencial.
 *
 * Los valores posibles de resultado son:
 *
 * - inexistente: No se encontró la credencial con su validador.
 * - otro_aliado: La cuenta actual no es la validadora asignada.
 * - ya_usada: La credencial ya fue canjeada.
 * - cancelada: La credencial fue cancelada.
 * - vencida: La credencial alcanzó su vencimiento.
 * - fuera_horario: El destino no se encuentra disponible.
 * - anticipada: Todavía no comienza el intervalo de validación.
 * - valida: La credencial puede canjearse en el instante comprobado.
 *
 * @pre El rol activo debe corresponder a un guía o comercio y la
 * cuenta actual debe representar al actor correspondiente.
 *
 * @details Identifica el rol activo mediante current_setting('role')
 * y verifica la identidad utilizando fn_comercio_actual() o
 * fn_guia_actual().
 *
 * Recupera la credencial y su validador mediante bloqueos FOR SHARE.
 * Comprueba que la cuenta validadora coincida con la cuenta actual.
 *
 * Determina el estado efectivo de la credencial y recupera la
 * clave del destino cuando es necesario evaluar su disponibilidad.
 *
 * Comprueba nuevamente el horario de la fecha programada, incluso
 * cuando dicho horario había sido autorizado durante la adquisición.
 *
 * Compara el instante actual de Venezuela con la fecha programada
 * y su vencimiento. También comprueba la disponibilidad del destino
 * en el instante actual.
 *
 * @exception insufficient_privilege (42501) Si el rol activo o
 * la identidad no corresponden a un guía o comercio válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La asignación del validador se comprueba mediante el identificador
 * lógico de la cuenta actual.
 *
 * @note Implementa HU-07. La función consulta la validez de la
 * credencial, pero no modifica su estado ni realiza el canje.
 *
 * @see fn_comercio_actual
 * @see fn_guia_actual
 * @see fn_cuenta_actual
 * @see fn_vencimiento_credencial
 * @see fn_horario_credencial
 * @see sp_canjear_credencial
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

            -- RR-132: comprueba nuevamente el horario vigente del destino.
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

-- Qué hace: Marca la credencial como canjeada cuando la valida quien corresponde y en su horario.
/**
 * @brief Ejecuta el canje de una credencial cuando su validador
 * autorizado y las condiciones temporales permiten utilizarla.
 * @restriction RR-73, RR-129, RR-130, RR-131, RR-132
 *
 * @param[in] p_codigo Código identificador de la credencial que se
 * desea canjear (varchar).
 *
 * @param[out] respuesta Objeto JSONB con el resultado de la
 * validación o del canje realizado.
 *
 * @pre El actor debe corresponder al guía o comercio autorizado
 * como validador de la credencial.
 *
 * @details Adquiere un bloqueo FOR UPDATE sobre la credencial antes
 * de ejecutar fn_validar_credencial().
 *
 * La adquisición anticipada del bloqueo evita que dos intentos de
 * canje obtengan primero bloqueos compartidos y posteriormente
 * intenten convertirlos simultáneamente en bloqueos exclusivos.
 *
 * Si la validación no devuelve el resultado valida, finaliza sin
 * modificar el estado.
 *
 * Si la credencial continúa emitida y no ha vencido, actualiza su
 * estado a canjeado y devuelve el resultado canjeada.
 *
 * La sentencia UPDATE comprueba nuevamente el vencimiento para
 * contemplar el tiempo transcurrido entre la validación y el canje.
 *
 * Si la actualización no afecta ninguna fila, vuelve a consultar
 * la validación para obtener el resultado correspondiente.
 *
 * @post Si el canje se completa y la transacción se confirma,
 * la credencial queda almacenada con estado canjeado.
 *
 * @exception insufficient_privilege (42501) Si el rol o la identidad
 * del actor no satisfacen las comprobaciones de validación.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * Delega la comprobación de identidad y autorización en
 * fn_validar_credencial().
 *
 * @note El procedimiento participa en la transacción del llamador.
 * No ejecuta un COMMIT propio.
 *
 * @see fn_validar_credencial
 * @see fn_vencimiento_credencial
 */
CREATE PROCEDURE sp_canjear_credencial(IN p_codigo varchar, OUT respuesta jsonb)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Adquiere el bloqueo de escritura antes de validar la credencial.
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