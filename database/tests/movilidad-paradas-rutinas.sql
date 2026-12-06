-- ============================================================
/**
 * @file database/tests/movilidad-paradas-rutinas.sql
 * @author Sebastián Armas
 * @brief Rutinas de gestión de paradas, horarios y relaciones de movilidad.
 * @spec SDD-MR-02
 * @test Rutinas de gestión de paradas, horarios y relaciones de movilidad.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected Las operaciones y consultas producen los resultados comprobados.
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 * @restriction RR-31, RR-33, RR-101, RR-104, RR-105
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- ==========================================
-- tests/movilidad-paradas-rutinas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/movilidad-paradas/spec.md
-- Rutinas de HU-16.1 a HU-16.4 (paradas), llamadas como las llama la aplicación:
-- app_rv_admin con SET LOCAL ROLE rol_administrador y app.id_cuenta. La identidad la
-- resuelve fn_administrador_actual() (actores-identidades, Valeria). También prueba
-- el mensaje con que se rechaza eliminar la vía o el tramo de una parada (HU-15.4 y
-- HU-35.4, criterio 2). Todo se revierte al final.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------
-- Fixture: cuentas, una vía habilitada con dos tramos, una vía cerrada y un hito.
\ir fixtures/cuentas-rutinas.sql
\ir fixtures/hitos-prueba.sql

INSERT INTO estado VALUES ('Test RP');
INSERT INTO municipio VALUES ('Test RP', 'Municipio A');
INSERT INTO via VALUES ('Test RP', 'Municipio A', 'Avenida Parada', 'avenida', 'asfalto', 'habilitada'),
                       ('Test RP', 'Municipio A', 'Calle Cerrada', 'calle', 'asfalto', 'cierre total por mantenimiento');
INSERT INTO via_modo VALUES ('Test RP', 'Municipio A', 'Avenida Parada', 'transporte público'),
                            ('Test RP', 'Municipio A', 'Calle Cerrada', 'a pie');
INSERT INTO tramo VALUES ('Test RP', 'Municipio A', 'Avenida Parada', 1, false, false),
                         ('Test RP', 'Municipio A', 'Avenida Parada', 2, false, false),
                         ('Test RP', 'Municipio A', 'Calle Cerrada', 1, false, false);
DO $$ BEGIN PERFORM pg_temp.crear_hitos('Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP'); END $$;
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- ------------------------------------------
-- Caso: registrar y consultar parada (HU-16.1 y HU-16.2; RR-31, RR-33, RR-101, RR-104, RR-105)
CREATE PROCEDURE pg_temp.test_registrar_parada()
LANGUAGE plpgsql AS $$
DECLARE
    v_parada record;
BEGIN
    -- Criterios 2 a 6: datos, estado, equipamiento, ubicación, tramo y horarios.
    CALL sp_registrar_parada('RP-1', 'Estación Plaza', 'metro', 25.50, 'alta', 'activa', 4, 300,
                             ARRAY['vigilancia', 'taquilla'], 10.500000, -66.900000, 900.00,
                             'Test RP', 'Municipio A', 'Avenida Parada', 1,
                             ARRAY['sábado', 'lunes'], ARRAY['06:00', '05:30']::TIME[], ARRAY['22:00', '23:00']::TIME[]);
    SELECT * INTO v_parada FROM fn_consultar_parada('RP-1');
    IF v_parada IS NULL OR v_parada.nombre_parada <> 'Estación Plaza' OR v_parada.modalidad <> 'metro'
       OR v_parada.tarifa_basica <> 25.50 OR v_parada.nivel_adecuacion <> 'alta'
       OR v_parada.estado_parada <> 'activa' OR v_parada.frecuencia_paso <> 4 OR v_parada.aforo_maximo <> 300
       OR v_parada.equipamiento <> ARRAY['taquilla', 'vigilancia']::VARCHAR[]
       OR (v_parada.latitud, v_parada.longitud, v_parada.elevacion) <> (10.500000, -66.900000, 900.00)
       OR (v_parada.nombre_estado, v_parada.nombre_municipio, v_parada.nombre_via, v_parada.numero_tramo)
          <> ('Test RP', 'Municipio A', 'Avenida Parada', 1)
       OR v_parada.horarios <> '[{"dia": "lunes", "apertura": "05:30:00", "cierre": "23:00:00"},
                                 {"dia": "sábado", "apertura": "06:00:00", "cierre": "22:00:00"}]'::jsonb
       OR v_parada.hitos_cercanos <> '[]'::jsonb OR v_parada.rutas <> '[]'::jsonb THEN
        RAISE EXCEPTION 'La parada registrada no se consulta con sus datos: %', v_parada;
    END IF;

    -- Otra parada en la misma ubicación y con el mismo horario: los catálogos se comparten.
    CALL sp_registrar_parada('RP-2', 'Parada Plaza', 'autobús', 10, 'baja', 'activa', 10, 40,
                             ARRAY[]::VARCHAR[], 10.500000, -66.900000, 900.00,
                             'Test RP', 'Municipio A', 'Avenida Parada', 2,
                             ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
    -- V16 cuenta las paradas de cada vía.
    IF (SELECT paradas FROM fn_consultar_vias('Test RP', 'Municipio A') WHERE nombre_via = 'Avenida Parada') <> 2 THEN
        RAISE EXCEPTION 'V16 no cuenta las paradas de la vía';
    END IF;

    -- HU-16.2, criterio 1: las paradas de una vía con su estado.
    IF (SELECT array_agg(codigo_terminal || '/' || estado_parada || '/' || numero_tramo ORDER BY codigo_terminal)
        FROM fn_consultar_paradas('Test RP', 'Municipio A', 'Avenida Parada'))
       <> ARRAY['RP-1/activa/1', 'RP-2/activa/2'] THEN
        RAISE EXCEPTION 'La consulta no devuelve las paradas de la vía';
    END IF;
    -- V16: sin vía, todas las paradas, con su vía, su tarifa, su frecuencia y su aforo.
    IF (SELECT array_agg(codigo_terminal || '/' || nombre_estado || '/' || nombre_municipio || '/' || nombre_via || '/'
                         || numero_tramo || '/' || tarifa_basica || '/' || frecuencia_paso || '/' || aforo_maximo
                         ORDER BY codigo_terminal)
        FROM fn_consultar_paradas(NULL, NULL, NULL) WHERE codigo_terminal IN ('RP-1', 'RP-2'))
       IS DISTINCT FROM ARRAY['RP-1/Test RP/Municipio A/Avenida Parada/1/25.50/4/300',
                              'RP-2/Test RP/Municipio A/Avenida Parada/2/10.00/10/40'] THEN
        RAISE EXCEPTION 'V16 no lista todas las paradas con su vía y su operación';
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_parada('No existe')) THEN
        RAISE EXCEPTION 'Se consultó una parada inexistente';
    END IF;

    -- Criterio 1: código oficial de terminal repetido.
    BEGIN
        CALL sp_registrar_parada('RP-1', 'Otra', 'metro', 25, 'alta', 'activa', 4, 300,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se registró un código de terminal repetido (HU-16.1, criterio 1)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- Criterio 6: la vía debe estar habilitada, y el tramo debe existir.
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Cerrada', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Calle Cerrada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se registró una parada en una vía cerrada (HU-16.1, criterio 6)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Sin tramo', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 9,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se registró una parada en un tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    -- RR-104 y RR-105: listas y valores de la parada y su equipamiento.
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Tren', 'tren', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptó una modalidad fuera de la lista (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Gratis', 'autobús', -1, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptó una tarifa negativa (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Wifi', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY['wifi'], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptó un equipamiento fuera de la lista (RR-105)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- RR-101: dos horarios del mismo día no se cruzan.
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Cruce', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes', 'lunes'], ARRAY['05:00', '09:00']::TIME[], ARRAY['10:00', '12:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptaron horarios que se cruzan (RR-101)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- Cada horario tiene día, apertura y cierre.
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Incompleta', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes', 'martes'], ARRAY['05:00']::TIME[], ARRAY['10:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptaron horarios incompletos';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    -- RR-33: sin horarios, la parada no se confirma.
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Sin horario', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY[]::VARCHAR[], ARRAY[]::TIME[], ARRAY[]::TIME[]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una parada sin horario (RR-33)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

-- ------------------------------------------
-- Caso: hitos cercanos (HU-16.1, criterio 7; HU-16.3, criterio 4)
CREATE PROCEDURE pg_temp.test_hitos_cercanos()
LANGUAGE plpgsql AS $$
BEGIN
    CALL sp_agregar_hito_cercano('RP-1', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
    IF (SELECT hitos_cercanos FROM fn_consultar_parada('RP-1'))
       <> '[{"estado": "Test RP", "municipio": "Municipio A", "parroquia": "Parroquia A", "hito": "Plaza RP"}]'::jsonb THEN
        RAISE EXCEPTION 'El hito cercano no se consulta con la parada';
    END IF;
    BEGIN
        CALL sp_agregar_hito_cercano('RP-1', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
        RAISE EXCEPTION 'Se repitió un hito cercano';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        CALL sp_agregar_hito_cercano('RP-1', 'Test RP', 'Municipio A', 'Parroquia A', 'No existe');
        RAISE EXCEPTION 'Se asoció un hito inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    CALL sp_agregar_hito_cercano('RP-2', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
    CALL sp_quitar_hito_cercano('RP-2', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
    IF (SELECT hitos_cercanos FROM fn_consultar_parada('RP-2')) <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El hito cercano no se quitó';
    END IF;
    BEGIN
        CALL sp_quitar_hito_cercano('RP-2', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
        RAISE EXCEPTION 'Se quitó un hito que no era cercano';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: modificar parada (HU-16.3)
CREATE PROCEDURE pg_temp.test_modificar_parada()
LANGUAGE plpgsql AS $$
DECLARE
    v_parada record;
BEGIN
    -- Criterios 1 y 3: datos, estado, código, equipamiento, ubicación, tramo y horarios.
    CALL sp_modificar_parada('RP-1', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'en mantenimiento', 5, 350,
                             ARRAY['techo o marquesina'], 10.499000, -66.880000, 905.00,
                             'Test RP', 'Municipio A', 'Avenida Parada', 2,
                             ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
    SELECT * INTO v_parada FROM fn_consultar_parada('RP-10');
    IF v_parada IS NULL OR v_parada.nombre_parada <> 'Estación Plaza Venezuela' OR v_parada.tarifa_basica <> 30
       OR v_parada.nivel_adecuacion <> 'media' OR v_parada.estado_parada <> 'en mantenimiento'
       OR v_parada.frecuencia_paso <> 5 OR v_parada.aforo_maximo <> 350
       OR v_parada.equipamiento <> ARRAY['techo o marquesina']::VARCHAR[]
       OR (v_parada.latitud, v_parada.longitud, v_parada.elevacion) <> (10.499000, -66.880000, 905.00)
       OR v_parada.numero_tramo <> 2
       OR v_parada.horarios <> '[{"dia": "domingo", "apertura": "07:00:00", "cierre": "19:00:00"}]'::jsonb
       OR jsonb_array_length(v_parada.hitos_cercanos) <> 1 THEN
        RAISE EXCEPTION 'La parada no quedó con los datos modificados: %', v_parada;
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_parada('RP-1')) THEN
        RAISE EXCEPTION 'La parada sigue con su código anterior';
    END IF;

    -- Criterio 2: el código nuevo ya existe.
    BEGIN
        CALL sp_modificar_parada('RP-10', 'RP-2', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 2,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Una parada tomó el código de otra (HU-16.3, criterio 2)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- Criterio 3: no se pasa a una vía que no está habilitada.
    BEGIN
        CALL sp_modificar_parada('RP-10', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Calle Cerrada', 1,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Una parada pasó a una vía cerrada (HU-16.3, criterio 3)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- Si la vía se cierra después, la parada se conserva y sus otros datos se modifican
    -- (sección 8 de la spec).
    CALL sp_modificar_via('Test RP', 'Municipio A', 'Avenida Parada', 'Test RP', 'Municipio A', 'Avenida Parada',
                          'avenida', 'asfalto', 'cierre total por mantenimiento', ARRAY['transporte público']);
    CALL sp_modificar_parada('RP-10', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                             ARRAY['techo o marquesina'], 10.499, -66.88, 905,
                             'Test RP', 'Municipio A', 'Avenida Parada', 2,
                             ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
    IF (SELECT estado_parada FROM fn_consultar_parada('RP-10')) <> 'activa' THEN
        RAISE EXCEPTION 'No se modificó una parada cuya vía se cerró después';
    END IF;
    BEGIN
        CALL sp_modificar_parada('RP-10', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Una parada cambió de tramo en una vía cerrada (HU-16.3, criterio 3)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    CALL sp_modificar_via('Test RP', 'Municipio A', 'Avenida Parada', 'Test RP', 'Municipio A', 'Avenida Parada',
                          'avenida', 'asfalto', 'habilitada', ARRAY['transporte público']);

    BEGIN
        CALL sp_modificar_parada('No existe', 'No existe', 'X', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Se modificó una parada inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

-- ------------------------------------------
-- Caso: eliminar parada, y vía o tramo con paradas (HU-16.4; HU-15.4 y HU-35.4, criterio 2)
CREATE PROCEDURE pg_temp.test_eliminar_parada()
LANGUAGE plpgsql AS $$
DECLARE
    v_clave TEXT;
    v_mensaje TEXT;
BEGIN
    BEGIN
        CALL sp_eliminar_tramo('Test RP', 'Municipio A', 'Avenida Parada', 2);
        RAISE EXCEPTION 'Se eliminó un tramo con paradas (HU-35.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_esta_en_tramo' OR v_mensaje NOT LIKE '%paradas%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;
    BEGIN
        CALL sp_eliminar_via('Test RP', 'Municipio A', 'Avenida Parada');
        RAISE EXCEPTION 'Se eliminó una vía con paradas (HU-15.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_esta_en_tramo' OR v_mensaje NOT LIKE '%paradas%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    -- HU-16.4, criterio 1: sin rutas, la parada se elimina con sus datos.
    CALL sp_eliminar_parada('RP-2');
    IF EXISTS (SELECT 1 FROM fn_consultar_parada('RP-2')) THEN
        RAISE EXCEPTION 'La parada no se eliminó';
    END IF;
    BEGIN
        CALL sp_eliminar_parada('RP-2');
        RAISE EXCEPTION 'Se eliminó una parada inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: una parada que forma parte de una ruta (HU-16.2, criterio 2; HU-16.4, criterio 2)
CREATE PROCEDURE pg_temp.test_parada_en_ruta()
LANGUAGE plpgsql AS $$
DECLARE
    v_clave TEXT;
    v_mensaje TEXT;
BEGIN
    IF (SELECT rutas FROM fn_consultar_parada('RP-10'))
       <> '[{"estado": "Test RP", "municipio": "Municipio A", "ruta": "Ruta RP", "orden": 1}]'::jsonb THEN
        RAISE EXCEPTION 'La ruta asociada no se consulta con la parada';
    END IF;
    BEGIN
        CALL sp_eliminar_parada('RP-10');
        RAISE EXCEPTION 'Se eliminó una parada de una ruta (HU-16.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_usa_parada_transporte' OR v_mensaje NOT LIKE '%ruta%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;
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
                      AND p.proname = ANY (ARRAY['sp_registrar_parada',
                                         'fn_consultar_paradas',
                                         'fn_consultar_parada',
                                         'sp_modificar_parada',
                                         'sp_agregar_hito_cercano',
                                         'sp_quitar_hito_cercano',
                                         'sp_eliminar_parada']) LOOP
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
    IF v_total <> 7 THEN
        RAISE EXCEPTION 'Se esperaban 7 rutinas y hay %', v_total;
    END IF;
END
$$;

-- ------------------------------------------
-- Ejecutar los casos como la aplicación: app_rv_admin con el rol y la cuenta del administrador.
-- rv_owner no da EXECUTE a PUBLIC por defecto (00_esquema.sql): los casos se conceden
-- al rol que los ejecuta.
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_parada() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_hitos_cercanos() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_modificar_parada() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_eliminar_parada() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_parada_en_ruta() TO rol_administrador;
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
SET SESSION AUTHORIZATION app_rv_admin;
-- Preparar el contexto de permisos de prueba: rol_administrador.
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset

CALL pg_temp.test_registrar_parada();
CALL pg_temp.test_hitos_cercanos();
CALL pg_temp.test_modificar_parada();
CALL pg_temp.test_eliminar_parada();

-- La ruta de la parada la registra rutas-gestion: se inserta como dueño, sin pasar por
-- sus rutinas. Desde aquí no se confirman restricciones: la ruta está incompleta.
RESET SESSION AUTHORIZATION;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
INSERT INTO ruta_turistica VALUES ('Test RP', 'Municipio A', 'Ruta RP', 60, '09:00', 'baja');
INSERT INTO ruta_fija VALUES ('Test RP', 'Municipio A', 'Ruta RP');
INSERT INTO usa VALUES ('RP-10', 'Test RP', 'Municipio A', 'Ruta RP', 1);
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
SET SESSION AUTHORIZATION app_rv_admin;
-- Preparar el contexto de permisos de prueba: rol_administrador.
SET LOCAL ROLE rol_administrador;
CALL pg_temp.test_parada_en_ruta();

-- ------------------------------------------
-- Caso: solo el administrador ejecuta las rutinas.
-- Preparar el contexto de permisos de prueba: rol_visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    BEGIN
        CALL sp_eliminar_parada('RP-10');
        RAISE EXCEPTION 'El rol de visitante eliminó una parada';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM * FROM fn_consultar_parada('RP-10');
        RAISE EXCEPTION 'El rol de visitante consultó una parada con las rutinas del administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

ROLLBACK;
\echo 'OK: movilidad-paradas (rutinas de HU-16)'
