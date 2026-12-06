-- ============================================================
/**
 * @file database/tests/movilidad-vias-y-tramos-rutinas.sql
 * @author Sebastián Armas
 * @brief Rutinas de administración de vías y tramos.
 * @spec SDD-MR-03
 * @test Rutinas de administración de vías y tramos.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected Las operaciones sobre vías, tramos y conexiones cumplen los casos y errores
 * esperados.
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 * @restriction RR-29, RR-30, RR-102, RR-103
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- ==========================================
-- tests/movilidad-vias-y-tramos-rutinas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/movilidad-vias-y-tramos/spec.md
-- Rutinas de HU-15.1 a HU-15.4 (vías) y HU-35.1 a HU-35.4 (tramos), llamadas como las
-- llama la aplicación: app_rv_admin con SET LOCAL ROLE rol_administrador y app.id_cuenta.
-- La identidad la resuelve fn_administrador_actual() (actores-identidades, Valeria).
-- Los bloqueos por paradas se prueban en movilidad-paradas-rutinas.sql; aquí, el
-- mensaje de los bloqueos por hitos. Todo se revierte al final.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------
-- Fixture: cuentas, territorio y una vía cuyo tramo 1 tiene un hito.
\ir fixtures/cuentas-rutinas.sql
\ir fixtures/hitos-prueba.sql

INSERT INTO estado VALUES ('Test RT');
INSERT INTO municipio VALUES ('Test RT', 'Municipio A'), ('Test RT', 'Municipio B');
INSERT INTO via VALUES ('Test RT', 'Municipio A', 'Calle Hito', 'calle', 'asfalto', 'habilitada');
INSERT INTO via_modo VALUES ('Test RT', 'Municipio A', 'Calle Hito', 'a pie');
INSERT INTO tramo VALUES ('Test RT', 'Municipio A', 'Calle Hito', 1, false, false),
                         ('Test RT', 'Municipio A', 'Calle Hito', 2, false, false);
DO $$ BEGIN PERFORM pg_temp.crear_hitos('Test RT', 'Municipio A', 'Parroquia A', 'Plaza RT'); END $$;
INSERT INTO se_ubica_en VALUES ('Test RT', 'Municipio A', 'Parroquia A', 'Plaza RT',
                                'Test RT', 'Municipio A', 'Calle Hito', 1);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- ------------------------------------------
-- Caso: registrar vía (HU-15.1; RR-29, RR-30, RR-102)
CREATE PROCEDURE pg_temp.test_registrar_via()
LANGUAGE plpgsql AS $$
DECLARE
    v_via record;
BEGIN
    -- Criterios 1, 2 y 4: nombre, tipo, modos, terreno, municipio y estado; los
    -- tramos se registran con la vía y se numeran desde 1.
    CALL sp_registrar_via('Test RT', 'Municipio A', 'Avenida Uno', 'avenida', 'asfalto', 'habilitada',
                          ARRAY['bicicleta', 'a pie'], ARRAY[false, true, false], ARRAY[false, false, true]);
    SELECT * INTO v_via FROM fn_consultar_vias('Test RT', 'Municipio A') WHERE nombre_via = 'Avenida Uno';
    IF v_via IS NULL OR v_via.tipo_via <> 'avenida' OR v_via.condicion_terreno <> 'asfalto'
       OR v_via.estado_via <> 'habilitada' OR v_via.modos <> ARRAY['a pie', 'bicicleta']::VARCHAR[]
       OR v_via.tramos <> 3 THEN
        RAISE EXCEPTION 'La vía registrada no se consulta con sus datos: %', v_via;
    END IF;
    -- V16 lista todas las vías con su municipio, su estado y sus paradas: sin estado ni
    -- municipio, la consulta no filtra.
    IF v_via.nombre_estado <> 'Test RT' OR v_via.nombre_municipio <> 'Municipio A' OR v_via.paradas <> 0
       OR NOT EXISTS (SELECT 1 FROM fn_consultar_vias(NULL, NULL)
                      WHERE nombre_estado = 'Test RT' AND nombre_municipio = 'Municipio A' AND nombre_via = 'Avenida Uno') THEN
        RAISE EXCEPTION 'V16 no lista las vías de todos los municipios: %', v_via;
    END IF;
    IF (SELECT array_agg(numero_tramo ORDER BY numero_tramo) FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno')) <> ARRAY[1, 2, 3]
       OR NOT (SELECT tiene_escalinata FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 2)
       OR NOT (SELECT tiene_desnivel FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 3) THEN
        RAISE EXCEPTION 'Los tramos de la vía no se registraron en orden con sus datos';
    END IF;

    -- Criterio 3: mismo nombre en el mismo municipio y estado.
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Avenida Uno', 'calle', 'tierra', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se registró una vía repetida (HU-15.1, criterio 3)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    -- El mismo nombre en otro municipio sí se acepta.
    CALL sp_registrar_via('Test RT', 'Municipio B', 'Avenida Uno', 'avenida', 'asfalto', 'habilitada',
                          ARRAY['a pie'], ARRAY[false], ARRAY[false]);

    -- Criterio 2: el municipio debe existir.
    BEGIN
        CALL sp_registrar_via('Test RT', 'Inexistente', 'Calle Sola', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se registró una vía en un municipio inexistente (HU-15.1, criterio 2)';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    -- RR-102: tipo, estado y modo de la lista.
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Autopista', 'autopista', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se aceptó un tipo de vía fuera de la lista (RR-102)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Avión', 'calle', 'asfalto', 'habilitada',
                              ARRAY['avión'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se aceptó un modo fuera de la lista (RR-102)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- Cada tramo indica si tiene escalinata y si tiene desnivel.
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Coja', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false, false], ARRAY[false]);
        RAISE EXCEPTION 'Se aceptaron tramos con datos incompletos';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    -- RR-29 y RR-30: sin tramos o sin modos, la vía no se confirma.
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Vacía', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[]::BOOLEAN[], ARRAY[]::BOOLEAN[]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin tramos (RR-29)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Sin Modo', 'calle', 'asfalto', 'habilitada',
                              ARRAY[]::VARCHAR[], ARRAY[false], ARRAY[false]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin modos (RR-30)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

-- ------------------------------------------
-- Caso: consultar y modificar vía (HU-15.2 y HU-15.3)
CREATE PROCEDURE pg_temp.test_modificar_via()
LANGUAGE plpgsql AS $$
DECLARE
    v_via record;
BEGIN
    CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Dos', 'calle', 'asfalto', 'habilitada',
                          ARRAY['a pie'], ARRAY[false], ARRAY[false]);

    -- HU-15.2, criterio 1: las vías del municipio con su estado.
    IF (SELECT array_agg(nombre_via ORDER BY nombre_via) FROM fn_consultar_vias('Test RT', 'Municipio A'))
       <> ARRAY['Avenida Uno', 'Calle Dos', 'Calle Hito']::VARCHAR[] THEN
        RAISE EXCEPTION 'La consulta no devuelve las vías del municipio';
    END IF;

    -- HU-15.3, criterio 1: datos, estado y modos; el nombre y el municipio también.
    CALL sp_modificar_via('Test RT', 'Municipio A', 'Calle Dos',
                          'Test RT', 'Municipio B', 'Calle Dos Bis', 'bulevar', 'adoquín',
                          'cierre total por mantenimiento', ARRAY['transporte público', 'a pie']);
    SELECT * INTO v_via FROM fn_consultar_vias('Test RT', 'Municipio B') WHERE nombre_via = 'Calle Dos Bis';
    IF v_via IS NULL OR v_via.tipo_via <> 'bulevar' OR v_via.condicion_terreno <> 'adoquín'
       OR v_via.estado_via <> 'cierre total por mantenimiento'
       OR v_via.modos <> ARRAY['a pie', 'transporte público']::VARCHAR[] OR v_via.tramos <> 1 THEN
        RAISE EXCEPTION 'La vía no quedó con los datos modificados: %', v_via;
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_vias('Test RT', 'Municipio A') WHERE nombre_via = 'Calle Dos') THEN
        RAISE EXCEPTION 'La vía sigue en su municipio anterior';
    END IF;

    -- HU-15.3, criterio 2: queda con el nombre de otra del mismo municipio y estado.
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio B', 'Calle Dos Bis',
                              'Test RT', 'Municipio B', 'Avenida Uno', 'bulevar', 'adoquín',
                              'habilitada', ARRAY['a pie']);
        RAISE EXCEPTION 'Una vía quedó con el nombre de otra (HU-15.3, criterio 2)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- HU-15.3, criterio 3: tipo y modos siguen en la lista.
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio B', 'Calle Dos Bis',
                              'Test RT', 'Municipio B', 'Calle Dos Bis', 'bulevar', 'adoquín',
                              'habilitada', ARRAY['patineta']);
        RAISE EXCEPTION 'Se aceptó un modo fuera de la lista (HU-15.3, criterio 3)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- RR-30: quitarle todos los modos no se confirma.
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio B', 'Calle Dos Bis',
                              'Test RT', 'Municipio B', 'Calle Dos Bis', 'bulevar', 'adoquín',
                              'habilitada', ARRAY[]::VARCHAR[]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin modos (RR-30)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;

    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio A', 'No existe',
                              'Test RT', 'Municipio A', 'No existe', 'calle', 'asfalto',
                              'habilitada', ARRAY['a pie']);
        RAISE EXCEPTION 'Se modificó una vía inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: tramos y conexiones (HU-35.1 a HU-35.3; RR-103)
CREATE PROCEDURE pg_temp.test_tramos()
LANGUAGE plpgsql AS $$
DECLARE
    v_numero INTEGER;
    v_tramo record;
BEGIN
    -- HU-35.1, criterios 1 y 2: el tramo pertenece a la vía y toma el siguiente número.
    CALL sp_registrar_tramo('Test RT', 'Municipio A', 'Avenida Uno', true, false, v_numero);
    IF v_numero IS DISTINCT FROM 4 THEN
        RAISE EXCEPTION 'El tramo nuevo debía ser el 4 y fue %', v_numero;
    END IF;
    BEGIN
        CALL sp_registrar_tramo('Test RT', 'Municipio A', 'No existe', false, false, v_numero);
        RAISE EXCEPTION 'Se registró un tramo en una vía inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    -- HU-35.3, criterio 1: si tiene desniveles o escalinatas.
    CALL sp_modificar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 4, false, true);
    SELECT * INTO v_tramo FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 4;
    IF v_tramo.tiene_escalinata OR NOT v_tramo.tiene_desnivel THEN
        RAISE EXCEPTION 'El tramo no quedó con los datos modificados';
    END IF;
    BEGIN
        CALL sp_modificar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 99, false, true);
        RAISE EXCEPTION 'Se modificó un tramo inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    -- HU-35.1, criterio 3: conexión con un tramo de otra vía, en otro municipio.
    CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 4,
                            'Test RT', 'Municipio B', 'Calle Dos Bis', 1);
    -- Cada conexión se guarda una vez: la inversa no la repite.
    CALL sp_conectar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis', 1,
                            'Test RT', 'Municipio A', 'Avenida Uno', 4);
    CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 1,
                            'Test RT', 'Municipio A', 'Avenida Uno', 2);

    -- HU-35.2, criterio 1: la conexión se ve desde los dos tramos.
    IF (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 4)
       <> '[{"estado": "Test RT", "municipio": "Municipio B", "via": "Calle Dos Bis", "tramo": 1}]'::jsonb
       OR (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis') WHERE numero_tramo = 1)
       <> '[{"estado": "Test RT", "municipio": "Municipio A", "via": "Avenida Uno", "tramo": 4}]'::jsonb
       OR (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 3)
       <> '[]'::jsonb THEN
        RAISE EXCEPTION 'Las conexiones no se leen en los dos sentidos';
    END IF;

    -- HU-35.1, criterio 4, y HU-35.3, criterio 3 (RR-103): no consigo mismo.
    BEGIN
        CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 2,
                                'Test RT', 'Municipio A', 'Avenida Uno', 2);
        RAISE EXCEPTION 'Un tramo se conectó consigo mismo (RR-103)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 2,
                                'Test RT', 'Municipio A', 'Avenida Uno', 99);
        RAISE EXCEPTION 'Se conectó un tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    -- HU-35.3, criterio 2: quitar una conexión, nombrada en cualquier sentido.
    CALL sp_desconectar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis', 1,
                               'Test RT', 'Municipio A', 'Avenida Uno', 4);
    IF (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 4) <> '[]'::jsonb THEN
        RAISE EXCEPTION 'La conexión no se quitó';
    END IF;
    BEGIN
        CALL sp_desconectar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis', 1,
                                   'Test RT', 'Municipio A', 'Avenida Uno', 4);
        RAISE EXCEPTION 'Se quitó una conexión inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: eliminar tramo y vía (HU-35.4 y HU-15.4; RR-29)
CREATE PROCEDURE pg_temp.test_eliminar()
LANGUAGE plpgsql AS $$
DECLARE
    v_clave TEXT;
    v_mensaje TEXT;
BEGIN
    -- HU-35.4, criterio 1: sin incidencias, paradas ni hitos, el tramo se elimina con
    -- sus conexiones.
    CALL sp_eliminar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 1);
    IF EXISTS (SELECT 1 FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 1)
       OR (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 2) <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El tramo o su conexión no se eliminaron';
    END IF;
    BEGIN
        CALL sp_eliminar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 1);
        RAISE EXCEPTION 'Se eliminó un tramo inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    -- RR-29: el último tramo de una vía no se elimina.
    BEGIN
        CALL sp_eliminar_tramo('Test RT', 'Municipio B', 'Avenida Uno', 1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin tramos (RR-29)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;

    -- HU-35.4, criterio 2: el tramo con un hito no se elimina, y el mensaje lo dice.
    BEGIN
        CALL sp_eliminar_tramo('Test RT', 'Municipio A', 'Calle Hito', 1);
        RAISE EXCEPTION 'Se eliminó un tramo con hitos (HU-35.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_se_ubica_en_tramo' OR v_mensaje NOT LIKE '%hitos%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    -- HU-15.4, criterio 1: tampoco la vía; el mensaje dice por qué.
    BEGIN
        CALL sp_eliminar_via('Test RT', 'Municipio A', 'Calle Hito');
        RAISE EXCEPTION 'Se eliminó una vía con un tramo con hitos (HU-15.4, criterio 1)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_se_ubica_en_tramo' OR v_mensaje NOT LIKE '%hitos%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    -- HU-15.4, criterio 1: sin bloqueos, la vía se elimina con sus tramos y modos.
    CALL sp_eliminar_via('Test RT', 'Municipio A', 'Avenida Uno');
    IF EXISTS (SELECT 1 FROM fn_consultar_vias('Test RT', 'Municipio A') WHERE nombre_via = 'Avenida Uno')
       OR EXISTS (SELECT 1 FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno')) THEN
        RAISE EXCEPTION 'La vía o sus tramos no se eliminaron';
    END IF;
    BEGIN
        CALL sp_eliminar_via('Test RT', 'Municipio A', 'Avenida Uno');
        RAISE EXCEPTION 'Se eliminó una vía inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

-- ------------------------------------------
-- Caso: privilegios efectivos (contrato de seguridad, sección 5). Solo rol_administrador
-- ejecuta cada rutina, y cada una comprueba la cuenta con fn_administrador_actual():
-- así un GRANT de más o una rutina sin esa comprobación no pasan inadvertidos.
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina IN SELECT p.oid::regprocedure FROM pg_proc p
                    WHERE p.pronamespace = 'rutasvzla'::regnamespace
                      AND p.proname = ANY (ARRAY['sp_registrar_via',
                                         'fn_consultar_vias',
                                         'sp_modificar_via',
                                         'sp_eliminar_via',
                                         'sp_registrar_tramo',
                                         'fn_consultar_tramos',
                                         'sp_modificar_tramo',
                                         'sp_conectar_tramos',
                                         'sp_desconectar_tramos',
                                         'sp_eliminar_tramo']) LOOP
        v_total := v_total + 1;
        IF NOT has_function_privilege('rol_administrador', v_rutina, 'EXECUTE') THEN
            RAISE EXCEPTION 'rol_administrador no puede ejecutar %', v_rutina;
        END IF;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') THEN
                RAISE EXCEPTION '% puede ejecutar %', v_rol, v_rutina;
            END IF;
        END LOOP;
        IF (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina) NOT LIKE '%PERFORM fn_administrador_actual();%' THEN
            RAISE EXCEPTION '% no comprueba la cuenta del administrador', v_rutina;
        END IF;
    END LOOP;
    IF v_total <> 10 THEN
        RAISE EXCEPTION 'Se esperaban 10 rutinas y hay %', v_total;
    END IF;
END
$$;

-- ------------------------------------------
-- Ejecutar los casos como la aplicación: app_rv_admin con el rol y la cuenta del administrador.
-- rv_owner no da EXECUTE a PUBLIC por defecto (00_esquema.sql): los casos se conceden
-- al rol que los ejecuta.
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_via() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_modificar_via() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_tramos() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_eliminar() TO rol_administrador;
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
SET SESSION AUTHORIZATION app_rv_admin;
-- Preparar el contexto de permisos de prueba: rol_administrador.
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset

CALL pg_temp.test_registrar_via();
CALL pg_temp.test_modificar_via();
CALL pg_temp.test_tramos();
CALL pg_temp.test_eliminar();

-- ------------------------------------------
-- Caso: solo el administrador (rol y cuenta) ejecuta las rutinas.
DO $$
BEGIN
    -- El rol de actor no lee las tablas directamente.
    BEGIN
        PERFORM 1 FROM via LIMIT 1;
        RAISE EXCEPTION 'El rol de administrador leyó la tabla via directamente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

-- Con el rol de administrador pero la cuenta de un visitante, fn_administrador_actual rechaza.
SELECT set_config('app.id_cuenta', :'visit_id', true) \gset
DO $$
BEGIN
    BEGIN
        PERFORM * FROM fn_consultar_vias('Test RT', 'Municipio A');
        RAISE EXCEPTION 'Una cuenta de visitante consultó las vías como administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

-- Otro rol de actor no tiene EXECUTE sobre las rutinas.
-- Preparar el contexto de permisos de prueba: rol_visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Intrusa', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'El rol de visitante registró una vía';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM * FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Calle Hito');
        RAISE EXCEPTION 'El rol de visitante consultó los tramos';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

ROLLBACK;
\echo 'OK: movilidad-vias-y-tramos (rutinas de HU-15 y HU-35)'
