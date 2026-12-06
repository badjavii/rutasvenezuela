-- ============================================================
/**
 * @file database/tests/actores-comercios.sql
 * @author Valeria Loreto
 * @brief Restricciones de comercios, cuentas, ubicaciones y disponibilidad.
 * @spec SDD-AC-02
 * @test Restricciones de comercios, cuentas, ubicaciones y disponibilidad.
 * @scenario Ejecuta los casos y las comprobaciones definidos en el script.
 * @expected Se aceptan asociaciones válidas y se rechazan dominios, participaciones u
 * horarios incompatibles.
 * @restriction RR-47, RR-119, RR-60, RR-121, RR-61, RR-48, RR-63, RR-66, RR-67
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 1 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Pruebas de actores-comercios (RR-47, RR-48, RR-60, RR-61, RR-63, RR-66, RR-67, RR-119, RR-121).
-- Todos los datos se revierten al final de la transacción.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
DECLARE
    v_tabla TEXT;
    v_cuenta_1 INTEGER;
    v_cuenta_2 INTEGER;
    v_cuenta_3 INTEGER;
    v_cuenta_4 INTEGER;
BEGIN
    FOREACH v_tabla IN ARRAY ARRAY['comercio', 'cuenta_comercio', 'ubicado', 'disponible'] LOOP
        IF to_regclass('rutasvzla.' || v_tabla) IS NULL THEN
            RAISE EXCEPTION 'Falta tabla de actores-comercios: %', v_tabla;
        END IF;
    END LOOP;

    -- Datos auxiliares compartidos.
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

    -- Caso válido completo (con horarios adyacentes 08:00-12:00 y 12:00-16:00, RR-119).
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

    -- RR-119: horario solapado el mismo día debe rechazarse.
    BEGIN
        INSERT INTO disponible VALUES ('J-40518822-1', 'lunes', '09:00', '13:00');
        RAISE EXCEPTION 'RR-119 permitió horarios solapados del mismo comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-119:%' THEN RAISE; END IF;
    END;

    -- RR-60: razón social nula o duplicada debe rechazarse.
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-2', NULL, 'sanitario', 10, 'PS-CCS-002', '01020000112233445577'
        );
        RAISE EXCEPTION 'RR-60 permitió razón social nula';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-2', 'Arepera Doña Petra C.A.', 'sanitario', 10, 'PS-CCS-002', '01020000112233445577'
        );
        RAISE EXCEPTION 'RR-60 permitió razón social duplicada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- RR-121: categoría inválida o aforo <= 0 debe rechazarse.
    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-3', 'Farmacia Prueba', 'farmacia', 10, 'PS-CCS-003', '01020000112233445588'
        );
        RAISE EXCEPTION 'RR-121 permitió categoría comercial inválida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO comercio VALUES (
            'J-40518822-3', 'Alquiler Prueba', 'alquiler de equipos', 0, 'PS-CCS-003', '01020000112233445588'
        );
        RAISE EXCEPTION 'RR-121 permitió aforo no positivo';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- RR-47: cuenta de comercio nula o duplicada debe rechazarse.
    BEGIN
        INSERT INTO cuenta_comercio VALUES ('J-40518822-1', NULL);
        RAISE EXCEPTION 'RR-47 permitió id_cuenta nulo';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    INSERT INTO cuenta (contrasena) VALUES ('hash-comercio-2') RETURNING id_cuenta INTO v_cuenta_2;
    INSERT INTO comercio VALUES (
        'J-40518822-4', 'Café San Jacinto C.A.', 'gastronómico', 30, 'PS-CCS-004', '01020000112233445599'
    );
    INSERT INTO ubicado VALUES ('J-40518822-4', 10.506000, -66.914000, 900.00);
    INSERT INTO disponible VALUES ('J-40518822-4', 'lunes', '08:00', '12:00');
    BEGIN
        INSERT INTO cuenta_comercio VALUES ('J-40518822-4', v_cuenta_1);
        RAISE EXCEPTION 'RR-47 permitió reutilizar id_cuenta en otro comercio';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    INSERT INTO cuenta_comercio VALUES ('J-40518822-4', v_cuenta_2);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-61: la misma cuenta no puede pertenecer a comercio y a visitante a la vez.
    BEGIN
        INSERT INTO visitante VALUES ('V-TEST-COM', 'Nombre', 'Apellido', 'Venezuela', 'Español', '04140000000', 'O+', 'Ninguna');
        INSERT INTO cuenta_visitante VALUES ('V-TEST-COM', v_cuenta_1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió asociar cuenta de comercio a visitante';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;

    -- RR-48: ubicación nula debe rechazarse.
    BEGIN
        INSERT INTO ubicado VALUES ('J-40518822-4', NULL, -66.914000, 900.00);
        RAISE EXCEPTION 'RR-48 permitió coordenada nula';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    -- RR-63: comercio sin cuenta debe rechazarse.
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

    -- RR-66: comercio sin ubicación debe rechazarse.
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

    -- RR-67: comercio sin horarios debe rechazarse.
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

    -- Quitar cuenta, ubicación o último horario de un comercio existente debe rechazarse.
    BEGIN
        DELETE FROM cuenta_comercio WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-63 permitió eliminar la cuenta del comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-63:%' THEN RAISE; END IF;
    END;

    BEGIN
        DELETE FROM ubicado WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-66 permitió eliminar la ubicación del comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-66:%' THEN RAISE; END IF;
    END;

    BEGIN
        DELETE FROM disponible WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-67 permitió eliminar todos los horarios del comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-67:%' THEN RAISE; END IF;
    END;

    -- Integridad referencial hacia catálogos externos y ON UPDATE CASCADE / ON DELETE CASCADE.
    BEGIN
        UPDATE ubicado SET latitud = 89, longitud = 179, elevacion = 1 WHERE rif_juridico = 'J-40518822-1';
        RAISE EXCEPTION 'FK de ubicado aceptó ubicación inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO disponible VALUES ('J-40518822-1', 'domingo', '06:00', '07:00');
        RAISE EXCEPTION 'FK de disponible aceptó horario inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    UPDATE comercio SET rif_juridico = 'J-40518822-9' WHERE rif_juridico = 'J-40518822-4';
    IF NOT EXISTS (SELECT 1 FROM cuenta_comercio WHERE rif_juridico = 'J-40518822-9' AND id_cuenta = v_cuenta_2)
       OR NOT EXISTS (SELECT 1 FROM ubicado WHERE rif_juridico = 'J-40518822-9')
       OR NOT EXISTS (SELECT 1 FROM disponible WHERE rif_juridico = 'J-40518822-9') THEN
        RAISE EXCEPTION 'ON UPDATE CASCADE no propagó el cambio de RIF del comercio';
    END IF;

    -- Eliminar comercio (sin experiencias ni credenciales) junto con su cuenta debe permitirse.
    DELETE FROM comercio WHERE rif_juridico = 'J-40518822-9';
    DELETE FROM cuenta WHERE id_cuenta = v_cuenta_2;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-61: eliminar comercio sin borrar la cuenta asociada debe rechazarse.
    BEGIN
        DELETE FROM comercio WHERE rif_juridico = 'J-40518822-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió dejar huérfana la cuenta de comercio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;
END $$;

ROLLBACK;
\echo 'OK: actores-comercios'
