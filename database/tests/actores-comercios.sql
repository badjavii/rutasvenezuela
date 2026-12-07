-- ============================================================
/**
 * @file database/tests/actores-comercios.sql
 *
 * @author Valeria Loreto
 *
 * @brief Verifica restricciones de comercios y sus relaciones de
 * cuenta, ubicación y disponibilidad.
 *
 * @spec SDD-AC-02
 *
 * @test RR-47, RR-48, RR-60, RR-61, RR-63, RR-66, RR-67, RR-119 y
 * RR-121.
 *
 * @scenario Construye dos comercios válidos y contrasta dominios,
 * unicidad, participaciones, franjas adyacentes y solapadas. Evalúa
 * referencias externas, propagación de cambios de RIF y eliminación de
 * comercio y cuenta.
 *
 * @expected Los casos válidos sobreviven a SET CONSTRAINTS ALL
 * IMMEDIATE; los negativos son rechazados mediante el tipo de excepción
 * o el prefijo de regla comprobado.
 *
 * @restriction RR-47, RR-48, RR-60, RR-61, RR-63, RR-66, RR-67, RR-119,
 * RR-121
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo no deben
 * estar ocupados.
 *
 * @details Los bloques con EXCEPTION crean subtransacciones: si se
 * detecta una infracción, se revierten las operaciones del bloque y se
 * comprueba el error esperado. RAISE EXCEPTION señala un caso negativo
 * que no fue rechazado.
 *
 * @transaction BEGIN y ROLLBACK delimitan la prueba. Las comprobaciones
 * diferidas solo se fuerzan donde el script utiliza SET CONSTRAINTS ALL
 * IMMEDIATE; ROLLBACK no las ejecuta como si fuera COMMIT.
 *
 * @security Las cuentas de ensayo son ficticias y no se deben
 * reutilizar en producción. Los cambios de rol y de app.id_cuenta
 * reproducen los contextos de autorización del contrato SQL.
 *
 * @note Los identificadores, nombres y cuentas bancarias son datos de
 * ensayo. Las capturas genéricas de check_violation o
 * foreign_key_violation no prueban por sí solas el nombre de una
 * restricción.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/03_reglas/actores-comercios.sql
 *
 * @see specs/actors-commerce/actores-comercios/spec.md
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Las operaciones permanecen en la misma transacción hasta
 * ROLLBACK; no se confirma la preparación.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para preparar la prueba.
 *
 * @security La preparación directa se ejecuta con privilegios de
 * rv_owner, no con los permisos de un actor funcional.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres de la prueba.
 *
 * @details Prioriza rutasvzla y conserva los demás esquemas de la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Los esquemas de búsqueda deben pertenecer a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Ejecutar las pruebas de integridad comercial.
 *
 * @details Los casos negativos se aíslan mediante bloques BEGIN
 * EXCEPTION y los positivos fuerzan las restricciones diferidas.
 */
DO $$
DECLARE
    v_tabla TEXT;
    v_cuenta_1 INTEGER;
    v_cuenta_2 INTEGER;
    v_cuenta_3 INTEGER;
    v_cuenta_4 INTEGER;
BEGIN

    /**
     * @brief Verificar las tablas requeridas.
     *
     * @details to_regclass comprueba comercio, cuenta_comercio, ubicado
     * y disponible.
     */
    FOREACH v_tabla IN ARRAY ARRAY['comercio', 'cuenta_comercio', 'ubicado', 'disponible'] LOOP
        IF to_regclass('rutasvzla.' || v_tabla) IS NULL THEN
            RAISE EXCEPTION 'Falta tabla de actores-comercios: %', v_tabla;
        END IF;
    END LOOP;

    /**
     * @brief Preparar catálogos compartidos.
     *
     * @details La ubicación y los intervalos se insertan con ON
     * CONFLICT DO NOTHING. Se incluyen dos franjas adyacentes, una
     * solapada y una de otro día.
     */
    INSERT INTO ubicacion_geografica VALUES (10.506000, -66.914000, 900.00)
        ON CONFLICT DO NOTHING;
    INSERT INTO horario VALUES ('lunes', '08:00', '12:00')
        ON CONFLICT DO NOTHING;
    INSERT INTO horario VALUES ('lunes', '12:00', '16:00')
        ON CONFLICT DO NOTHING;
    INSERT INTO horario VALUES ('lunes', '09:00', '13:00')
        ON CONFLICT DO NOTHING;
    INSERT INTO horario VALUES ('martes', '08:00', '12:00')
        ON CONFLICT DO NOTHING;

    /**
     * @brief Construir el primer comercio válido.
     *
     * @details Se asocian cuenta, ubicación y tres horarios. Se fija
     * app.id_cuenta y se verifica fn_comercio_actual. Las franjas del
     * lunes comparten el límite de las 12:00 sin solaparse.
     *
     * @expected La validación inmediata no genera error.
     */
    INSERT INTO cuenta (contrasena) VALUES ('hash-comercio-1') RETURNING id_cuenta INTO v_cuenta_1;
    INSERT INTO comercio VALUES (
        'J-40518822-1', 'Arepera Doña Petra C.A.', 'gastronómico', 45,
        'PS-CCS-001', '01020000112233445566'
    );
    INSERT INTO cuenta_comercio VALUES ('J-40518822-1', v_cuenta_1);
    PERFORM set_config('app.id_cuenta', v_cuenta_1::text, true);
    ASSERT fn_comercio_actual() IS NOT DISTINCT FROM 'J-40518822-1';
    INSERT INTO ubicado VALUES ('J-40518822-1', 10.506000, -66.914000, 900.00);
    INSERT INTO disponible VALUES ('J-40518822-1', 'lunes', '08:00', '12:00');
    INSERT INTO disponible VALUES ('J-40518822-1', 'lunes', '12:00', '16:00');
    INSERT INTO disponible VALUES ('J-40518822-1', 'martes', '08:00', '12:00');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-119: solapamiento de horarios.
     *
     * @details La franja del lunes 09:00–13:00 se cruza con ambas
     * franjas existentes.
     *
     * @expected check_violation con prefijo RR-119:
     */
    BEGIN
        INSERT INTO disponible VALUES ('J-40518822-1', 'lunes', '09:00', '13:00');
        RAISE EXCEPTION 'RR-119 permitió horarios solapados del mismo comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-119:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-60: razón social nula.
     *
     * @details Se omite la denominación obligatoria.
     *
     * @expected not_null_violation (23502).
     */
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-2', NULL, 'sanitario', 10, 'PS-CCS-002', '01020000112233445577'
        );
        RAISE EXCEPTION 'RR-60 permitió razón social nula';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief RR-60: razón social duplicada.
     *
     * @details Se reutiliza la razón social del primer comercio.
     *
     * @expected unique_violation (23505).
     */
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-2', 'Arepera Doña Petra C.A.', 'sanitario', 10, 'PS-CCS-002', '01020000112233445577'
        );
        RAISE EXCEPTION 'RR-60 permitió razón social duplicada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief RR-121: categoría inválida.
     *
     * @details El literal farmacia no pertenece al dominio esperado.
     *
     * @expected check_violation (23514).
     */
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-3', 'Farmacia Prueba', 'farmacia', 10, 'PS-CCS-003', '01020000112233445588'
        );
        RAISE EXCEPTION 'RR-121 permitió categoría comercial inválida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-121: aforo cero.
     *
     * @details Se intenta registrar un comercio con aforo no positivo.
     *
     * @expected check_violation (23514).
     */
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-3', 'Alquiler Prueba', 'alquiler de equipos', 0, 'PS-CCS-003', '01020000112233445588'
        );
        RAISE EXCEPTION 'RR-121 permitió aforo no positivo';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-47: cuenta nula.
     *
     * @details Se intenta asociar un identificador NULL.
     *
     * @expected not_null_violation (23502).
     */
    BEGIN
        INSERT INTO cuenta_comercio VALUES ('J-40518822-1', NULL);
        RAISE EXCEPTION 'RR-47 permitió id_cuenta nulo';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief Preparar el segundo comercio.
     *
     * @details Comparte ubicación y franja del catálogo, pero se le
     * reserva una cuenta independiente. La asociación incorrecta se
     * prueba antes de insertar la correcta.
     */
    INSERT INTO cuenta (contrasena) VALUES ('hash-comercio-2') RETURNING id_cuenta INTO v_cuenta_2;
    INSERT INTO comercio VALUES (
        'J-40518822-4', 'Café San Jacinto C.A.', 'gastronómico', 30, 'PS-CCS-004', '01020000112233445599'
    );
    INSERT INTO ubicado VALUES ('J-40518822-4', 10.506000, -66.914000, 900.00);
    INSERT INTO disponible VALUES ('J-40518822-4', 'lunes', '08:00', '12:00');

    /**
     * @brief RR-47: cuenta reutilizada.
     *
     * @details El segundo comercio intenta utilizar la cuenta del
     * primero.
     *
     * @expected unique_violation (23505).
     */
    BEGIN
        INSERT INTO cuenta_comercio VALUES ('J-40518822-4', v_cuenta_1);
        RAISE EXCEPTION 'RR-47 permitió reutilizar id_cuenta en otro comercio';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    INSERT INTO cuenta_comercio VALUES ('J-40518822-4', v_cuenta_2);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-61: exclusividad de actor.
     *
     * @details Una cuenta comercial se intenta asociar a un visitante.
     *
     * @expected check_violation con prefijo RR-61:
     */
    BEGIN
        INSERT INTO visitante VALUES ('V-TEST-COM', 'Nombre', 'Apellido', 'Venezuela', 'Español', '04140000000', 'O+', 'Ninguna');
        INSERT INTO cuenta_visitante VALUES ('V-TEST-COM', v_cuenta_1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió asociar cuenta de comercio a visitante';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-48: ubicación incompleta.
     *
     * @details Se prueba una coordenada NULL.
     *
     * @expected not_null_violation (23502).
     */
    BEGIN
        INSERT INTO ubicado VALUES ('J-40518822-4', NULL, -66.914000, 900.00);
        RAISE EXCEPTION 'RR-48 permitió coordenada nula';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief RR-63: participación de cuenta.
     *
     * @details Se prepara el comercio con ubicación y horario, pero sin
     * asociación de cuenta.
     *
     * @expected check_violation con prefijo RR-63:
     */
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-5', 'Sin Cuenta C.A.', 'sanitario', 5, 'PS-CCS-005', '01020000112233445500'
        );
        INSERT INTO ubicado VALUES ('J-40518822-5', 10.506000, -66.914000, 900.00);
        INSERT INTO disponible VALUES ('J-40518822-5', 'lunes', '08:00', '12:00');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-63 permitió comercio sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-63:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-66: participación de ubicación.
     *
     * @details Se prepara cuenta y horario sin ubicación.
     *
     * @expected check_violation con prefijo RR-66:
     */
    BEGIN
        INSERT INTO cuenta (contrasena) VALUES ('hash-comercio-6') RETURNING id_cuenta INTO v_cuenta_3;
        INSERT INTO comercio VALUES (
            'J-40518822-6', 'Sin Ubicación C.A.', 'sanitario', 5, 'PS-CCS-006', '01020000112233445501'
        );
        INSERT INTO cuenta_comercio VALUES ('J-40518822-6', v_cuenta_3);
        INSERT INTO disponible VALUES ('J-40518822-6', 'lunes', '08:00', '12:00');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-66 permitió comercio sin ubicación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-66:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-67: participación de horarios.
     *
     * @details Se prepara cuenta y ubicación sin disponibilidad.
     *
     * @expected check_violation con prefijo RR-67:
     */
    BEGIN
        INSERT INTO cuenta (contrasena) VALUES ('hash-comercio-7') RETURNING id_cuenta INTO v_cuenta_4;
        INSERT INTO comercio VALUES (
            'J-40518822-7', 'Sin Horario C.A.', 'alquiler de equipos', 8, 'PS-CCS-007', '01020000112233445502'
        );
        INSERT INTO cuenta_comercio VALUES ('J-40518822-7', v_cuenta_4);
        INSERT INTO ubicado VALUES ('J-40518822-7', 10.506000, -66.914000, 900.00);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-67 permitió comercio sin horarios';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-67:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-63: eliminar asociación obligatoria.
     *
     * @details Se elimina cuenta_comercio del primer comercio.
     *
     * @expected check_violation con prefijo RR-63:
     */
    BEGIN
        DELETE FROM cuenta_comercio WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-63 permitió eliminar la cuenta del comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-63:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-66: eliminar ubicación obligatoria.
     *
     * @details Se elimina ubicado del primer comercio.
     *
     * @expected check_violation con prefijo RR-66:
     */
    BEGIN
        DELETE FROM ubicado WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-66 permitió eliminar la ubicación del comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-66:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-67: eliminar disponibilidad obligatoria.
     *
     * @details Se eliminan todas las franjas del primer comercio.
     *
     * @expected check_violation con prefijo RR-67:
     */
    BEGIN
        DELETE FROM disponible WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-67 permitió eliminar todos los horarios del comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-67:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Referencia de ubicación inexistente.
     *
     * @details Se modifica la clave de ubicación a una combinación no
     * cargada.
     *
     * @expected foreign_key_violation (23503).
     */
    BEGIN
        UPDATE ubicado SET latitud = 89, longitud = 179, elevacion = 1 WHERE rif_juridico = 'J-40518822-1';
        RAISE EXCEPTION 'FK de ubicado aceptó ubicación inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Referencia de horario inexistente.
     *
     * @details Se utiliza una franja que no está en el catálogo.
     *
     * @expected foreign_key_violation (23503).
     */
    BEGIN
        INSERT INTO disponible VALUES ('J-40518822-1', 'domingo', '06:00', '07:00');
        RAISE EXCEPTION 'FK de disponible aceptó horario inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Verificar propagación del cambio de RIF.
     *
     * @details ON UPDATE CASCADE debe conservar las relaciones
     * cuenta_comercio, ubicado y disponible con el nuevo identificador.
     *
     * @expected Las tres asociaciones existen para J-40518822-9.
     */
    UPDATE comercio SET rif_juridico = 'J-40518822-9' WHERE rif_juridico = 'J-40518822-4';
    IF NOT EXISTS (SELECT 1 FROM cuenta_comercio WHERE rif_juridico = 'J-40518822-9' AND id_cuenta = v_cuenta_2)
       OR NOT EXISTS (SELECT 1 FROM ubicado WHERE rif_juridico = 'J-40518822-9')
       OR NOT EXISTS (SELECT 1 FROM disponible WHERE rif_juridico = 'J-40518822-9') THEN
        RAISE EXCEPTION 'ON UPDATE CASCADE no propagó el cambio de RIF del comercio';
    END IF;

    /**
     * @brief Eliminar un comercio sin dependencias de negocio.
     *
     * @details Se elimina el comercio y su cuenta en la misma unidad
     * transaccional, antes de forzar las restricciones.
     *
     * @expected No quedan participaciones inválidas.
     */
    DELETE FROM comercio WHERE rif_juridico = 'J-40518822-9';
    DELETE FROM cuenta WHERE id_cuenta = v_cuenta_2;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-61: eliminación sin cuenta.
     *
     * @details Se elimina el comercio sin eliminar su cuenta y se
     * fuerza la restricción.
     *
     * @expected check_violation con prefijo RR-61:
     */
    BEGIN
        DELETE FROM comercio WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió dejar huérfana la cuenta de comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;
END $$;

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;
\echo 'OK: actores-comercios'