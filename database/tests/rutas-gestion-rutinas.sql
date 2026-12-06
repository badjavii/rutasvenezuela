/**
 * @file database/tests/rutas-gestion-rutinas.sql
 * @author Sebastián Armas
 * @brief Operaciones de rutas fijas y dinámicas.
 * @spec SDD-MR-04
 * @test Operaciones de rutas fijas y dinámicas.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las operaciones autorizadas, visibilidad y secuencias satisfacen las aserciones.
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 * @restriction RR-34, RR-107, RR-111, RR-109, RR-22, RR-36
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- ==========================================
-- tests/rutas-gestion-rutinas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/rutas-gestion/spec.md
-- Rutinas de HU-17.1 a HU-17.4 (rutas fijas, administrador), HU-25.1 a HU-25.4 (rutas
-- dinámicas, visitante), HU-03 (catálogo por categoría y territorio, visitante) y el
-- detalle de ruta de V04 (visitante),
-- llamadas como las llama la aplicación: app_rv con SET LOCAL ROLE y app.id_cuenta.
-- La identidad la resuelven fn_administrador_actual() y fn_visitante_actual()
-- (actores-identidades, Valeria). Todo se revierte al final.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------
-- Fixture: cuentas, territorio, hitos de dos categorías, una parada, otro visitante
-- con su ruta privada, una ruta con un recorrido y un guía adscrito a ella.
\ir fixtures/cuentas-rutinas.sql
\ir fixtures/hitos-prueba.sql

INSERT INTO estado VALUES ('Test RGR');
INSERT INTO municipio VALUES ('Test RGR', 'Municipio A'), ('Test RGR', 'Municipio B');
INSERT INTO categoria VALUES ('Categoría RGR') ON CONFLICT DO NOTHING;
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test RGR', 'Municipio A', 'Parroquia A', 'Hito 1', 'Hito 2', 'Hito 3');
    PERFORM pg_temp.crear_hitos('Test RGR', 'Municipio B', 'Parroquia B', 'Hito 4');
END $$;
-- Hito 4 tiene además la categoría propia de esta prueba (HU-03).
INSERT INTO clasifica VALUES ('Test RGR', 'Municipio B', 'Parroquia B', 'Hito 4', 'Categoría RGR');

INSERT INTO via VALUES ('Test RGR', 'Municipio A', 'Calle RGR', 'calle', 'asfalto', 'habilitada');
INSERT INTO via_modo VALUES ('Test RGR', 'Municipio A', 'Calle RGR', 'a pie');
INSERT INTO tramo VALUES ('Test RGR', 'Municipio A', 'Calle RGR', 1, false, false);
INSERT INTO horario VALUES ('lunes', '06:00', '22:00') ON CONFLICT DO NOTHING;
INSERT INTO parada_transporte VALUES ('PT-RGR', 'Parada RGR', 'autobús', 1, 'media', 'activa', 10, 40);
INSERT INTO se_localiza VALUES ('PT-RGR', 0, 0, 0);
INSERT INTO esta_en VALUES ('PT-RGR', 'Test RGR', 'Municipio A', 'Calle RGR', 1);
INSERT INTO funciona VALUES ('PT-RGR', 'lunes', '06:00', '22:00');

-- Otro visitante y su ruta privada.
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_id \gset
INSERT INTO visitante VALUES ('V-OTRO', 'Otro', 'Visitante', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('V-OTRO', :otro_id);
INSERT INTO ruta_turistica VALUES ('Test RGR', 'Municipio A', 'Ruta Ajena', NULL, NULL, NULL);
INSERT INTO ruta_dinamica VALUES ('Test RGR', 'Municipio A', 'Ruta Ajena', 'privada', 'a pie');
INSERT INTO crea VALUES ('Test RGR', 'Municipio A', 'Ruta Ajena', 'V-OTRO');
INSERT INTO conforma VALUES ('Test RGR', 'Municipio A', 'Ruta Ajena', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                            ('Test RGR', 'Municipio A', 'Ruta Ajena', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 2', 2);

-- Ruta fija con un recorrido (su historial impide eliminarla) y un guía adscrito.
INSERT INTO ruta_turistica VALUES ('Test RGR', 'Municipio A', 'Ruta Historial', 90, '09:00', 'media');
INSERT INTO ruta_fija VALUES ('Test RGR', 'Municipio A', 'Ruta Historial');
INSERT INTO conforma VALUES ('Test RGR', 'Municipio A', 'Ruta Historial', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                            ('Test RGR', 'Municipio A', 'Ruta Historial', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-12-01 09:00') RETURNING id_recorrido AS rec_id \gset
INSERT INTO realiza VALUES (:rec_id, 'V-RUT');
INSERT INTO sobre VALUES (:rec_id, 'Test RGR', 'Municipio A', 'Ruta Historial');
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS guia_id \gset
INSERT INTO guia VALUES ('RTN-RGR', 'LIC-RGR', 'Guía de prueba', 3, 10);
INSERT INTO cuenta_guia VALUES ('RTN-RGR', 'LIC-RGR', :guia_id);
INSERT INTO guia_idioma VALUES ('RTN-RGR', 'LIC-RGR', 'español');
INSERT INTO guia_especialidad VALUES ('RTN-RGR', 'LIC-RGR', 'historia');
INSERT INTO trabaja VALUES ('RTN-RGR', 'LIC-RGR', 'Test RGR', 'Municipio A');
INSERT INTO sirve VALUES ('RTN-RGR', 'LIC-RGR', 'Test RGR', 'Municipio A', 'Ruta Historial');
-- Ruta Valorada: dos recorridos completados, cada uno con su evaluación, para el
-- promedio que muestra V02 (HU-03).
INSERT INTO ruta_turistica VALUES ('Test RGR', 'Municipio A', 'Ruta Valorada', 45, '10:00', 'baja');
INSERT INTO ruta_fija VALUES ('Test RGR', 'Municipio A', 'Ruta Valorada');
INSERT INTO conforma VALUES ('Test RGR', 'Municipio A', 'Ruta Valorada', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 3', 1),
                            ('Test RGR', 'Municipio A', 'Ruta Valorada', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
DO $$
DECLARE
    v_id recorrido.id_recorrido%TYPE;
    v_n INTEGER;
BEGIN
    FOR v_n IN 1 .. 2 LOOP
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES (('2026-11-0' || v_n || ' 08:00')::TIMESTAMP, ('2026-11-0' || v_n || ' 10:00')::TIMESTAMP, 'completado')
            RETURNING id_recorrido INTO v_id;
        INSERT INTO realiza VALUES (v_id, 'V-RUT');
        INSERT INTO sobre VALUES (v_id, 'Test RGR', 'Municipio A', 'Ruta Valorada');
        INSERT INTO transita VALUES (v_id, 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 3', ('2026-11-0' || v_n || ' 08:30')::TIMESTAMP),
                                    (v_id, 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 2', ('2026-11-0' || v_n || ' 09:30')::TIMESTAMP);
        INSERT INTO evaluacion_experiencia VALUES ('E-RGR-' || v_n, 3 + v_n, 4, 'Bien señalizada.', '2026-11-05', true);
        INSERT INTO respaldada_por VALUES ('E-RGR-' || v_n, v_id);
        INSERT INTO evalua_ruta VALUES ('E-RGR-' || v_n, 'Test RGR', 'Municipio A', 'Ruta Valorada');
    END LOOP;
END
$$;

-- Ruta dinámica de V-RUT con un recorrido suyo (HU-25.4, criterio 3).
INSERT INTO ruta_turistica VALUES ('Test RGR', 'Municipio A', 'Mi Usada', NULL, NULL, NULL);
INSERT INTO ruta_dinamica VALUES ('Test RGR', 'Municipio A', 'Mi Usada', 'privada', 'a pie');
INSERT INTO crea VALUES ('Test RGR', 'Municipio A', 'Mi Usada', 'V-RUT');
INSERT INTO conforma VALUES ('Test RGR', 'Municipio A', 'Mi Usada', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 2', 1),
                            ('Test RGR', 'Municipio A', 'Mi Usada', 'Test RGR', 'Municipio A', 'Parroquia A', 'Hito 3', 2);
INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-12-02 09:00') RETURNING id_recorrido AS rec_din_id \gset
INSERT INTO realiza VALUES (:rec_din_id, 'V-RUT');
INSERT INTO sobre VALUES (:rec_din_id, 'Test RGR', 'Municipio A', 'Mi Usada');
-- Ruta Detalle (V04): hito, parada y hito en Municipio B, con el segundo hito a unos
-- 1000 m al norte de los otros dos puntos. Sus hitos solo son de la categoría de
-- prueba y su origen no está en Municipio A, así que HU-03 no la lista en sus casos.
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test RGR', 'Municipio B', 'Parroquia B', 'Hito D1', 'Hito D2');
END $$;
INSERT INTO ubicacion_geografica VALUES (0.009, 0, 0) ON CONFLICT DO NOTHING;
UPDATE registra SET latitud = 0.009 WHERE nombre_hito = 'Hito D2';
INSERT INTO ruta_turistica VALUES ('Test RGR', 'Municipio B', 'Ruta Detalle', 30, '07:30', 'alta');
INSERT INTO ruta_fija VALUES ('Test RGR', 'Municipio B', 'Ruta Detalle');
INSERT INTO conforma VALUES ('Test RGR', 'Municipio B', 'Ruta Detalle', 'Test RGR', 'Municipio B', 'Parroquia B', 'Hito D1', 1),
                            ('Test RGR', 'Municipio B', 'Ruta Detalle', 'Test RGR', 'Municipio B', 'Parroquia B', 'Hito D2', 3);
INSERT INTO usa VALUES ('PT-RGR', 'Test RGR', 'Municipio B', 'Ruta Detalle', 2);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- Secuencias de prueba: cada elemento es un hito o una parada; el orden es su posición.
CREATE FUNCTION pg_temp.h(p_municipio text, p_parroquia text, p_nombre text) RETURNS jsonb
LANGUAGE sql AS $$
    SELECT jsonb_build_object('tipo', 'hito', 'estado', 'Test RGR', 'municipio', p_municipio,
                              'parroquia', p_parroquia, 'nombre', p_nombre)
$$;
CREATE FUNCTION pg_temp.p(p_codigo text) RETURNS jsonb
LANGUAGE sql AS $$ SELECT jsonb_build_object('tipo', 'parada', 'codigo', p_codigo) $$;
GRANT EXECUTE ON FUNCTION pg_temp.h(text, text, text), pg_temp.p(text) TO rol_administrador, rol_visitante;

-- ------------------------------------------
-- Caso: registrar y consultar ruta fija (HU-17.1, HU-17.2; RR-34, RR-107 a RR-111)
CREATE PROCEDURE pg_temp.test_registrar_ruta_fija()
LANGUAGE plpgsql AS $$
DECLARE
    v_ruta record;
    v_detalle record;
BEGIN
    -- HU-17.1, criterios 1, 2 y 4: secuencia de hitos y paradas, con sus datos.
    CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno', 120, '08:00', 'baja',
        jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.p('PT-RGR'),
                          pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
    -- HU-17.2, criterio 1: el listado.
    SELECT * INTO v_ruta FROM fn_consultar_rutas_fijas()
    WHERE nombre_estado = 'Test RGR' AND nombre_ruta = 'Ruta Uno';
    IF v_ruta IS NULL OR v_ruta.duracion_estimada <> 120 OR v_ruta.nivel_dificultad <> 'baja'
       OR v_ruta.hitos <> 2 OR v_ruta.paradas <> 1 THEN
        RAISE EXCEPTION 'La ruta fija no se lista con sus datos: %', v_ruta;
    END IF;
    -- HU-17.2, criterio 2: secuencia, duración, horario, dificultad y guías.
    SELECT * INTO v_detalle FROM fn_consultar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno');
    IF jsonb_array_length(v_detalle.secuencia) <> 3
       OR v_detalle.secuencia -> 0 ->> 'tipo' <> 'hito' OR v_detalle.secuencia -> 0 ->> 'nombre' <> 'Hito 1'
       OR (v_detalle.secuencia -> 1 ->> 'orden')::int <> 2 OR v_detalle.secuencia -> 1 ->> 'codigo' <> 'PT-RGR'
       OR v_detalle.mejor_horario_inicio <> '08:00' OR v_detalle.guias <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El detalle de la ruta fija no coincide: %', v_detalle;
    END IF;
    -- V17 ofrece como elementos de la secuencia los hitos y las paradas registrados.
    IF NOT EXISTS (SELECT 1 FROM fn_elementos_ruta_fija()
                   WHERE tipo = 'hito' AND nombre_estado = 'Test RGR' AND nombre_municipio = 'Municipio A'
                     AND nombre_parroquia = 'Parroquia A' AND nombre = 'Hito 1' AND codigo_terminal IS NULL)
       OR NOT EXISTS (SELECT 1 FROM fn_elementos_ruta_fija()
                      WHERE tipo = 'parada' AND codigo_terminal = 'PT-RGR' AND nombre IS NOT NULL
                        AND modalidad IS NOT NULL AND nombre_parroquia IS NULL) THEN
        RAISE EXCEPTION 'V17 no ofrece los hitos y las paradas para la secuencia';
    END IF;
    SELECT * INTO v_detalle FROM fn_consultar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Historial');
    IF v_detalle.guias -> 0 ->> 'rtn' <> 'RTN-RGR' THEN
        RAISE EXCEPTION 'El detalle no muestra los guías de la ruta: %', v_detalle.guias;
    END IF;

    -- HU-17.1, criterio 5: mismo nombre en el mismo municipio; en otro, se acepta.
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno', 60, '08:00', 'media',
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 3')));
        RAISE EXCEPTION 'Se registró una ruta repetida (HU-17.1, criterio 5)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    CALL sp_registrar_ruta_fija('Test RGR', 'Municipio B', 'Ruta Uno', 60, '08:00', 'media',
        jsonb_build_array(pg_temp.h('Municipio B', 'Parroquia B', 'Hito 4'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1')));

    -- HU-17.1, criterio 2 (RR-34): un solo hito.
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Corta', 60, '08:00', 'media',
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1')));
        RAISE EXCEPTION 'Se registró una ruta con un solo hito (RR-34)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- RR-109: la secuencia empieza con un hito.
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Parada', 60, '08:00', 'media',
            jsonb_build_array(pg_temp.p('PT-RGR'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'),
                              pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
        RAISE EXCEPTION 'Se registró una ruta que empieza en una parada (RR-109)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- RR-111: el origen está en el municipio de la ruta.
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Lejana', 60, '08:00', 'media',
            jsonb_build_array(pg_temp.h('Municipio B', 'Parroquia B', 'Hito 4'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1')));
        RAISE EXCEPTION 'Se registró una ruta con el origen en otro municipio (RR-111)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- HU-17.1, criterio 4 (RR-107): sin dificultad.
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Sin Datos', 60, '08:00', NULL,
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
        RAISE EXCEPTION 'Se registró una ruta fija sin dificultad (RR-107)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- Un hito que no existe y un elemento que no es hito ni parada.
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Fantasma', 60, '08:00', 'media',
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'No existe')));
        RAISE EXCEPTION 'Se registró una ruta con un hito inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Rara', 60, '08:00', 'media',
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), '{"tipo": "tren"}'::jsonb,
                              pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
        RAISE EXCEPTION 'Se registró un elemento que no es hito ni parada';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: modificar ruta fija (HU-17.3)
CREATE PROCEDURE pg_temp.test_modificar_ruta_fija()
LANGUAGE plpgsql AS $$
DECLARE
    v_detalle record;
BEGIN
    -- Criterio 1: datos, nombre y secuencia.
    CALL sp_modificar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno', 'Test RGR', 'Municipio A', 'Ruta Uno Bis',
        150, '07:30', 'alta',
        jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 3'),
                          pg_temp.p('PT-RGR'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
    SELECT * INTO v_detalle FROM fn_consultar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno Bis');
    IF jsonb_array_length(v_detalle.secuencia) <> 4 OR v_detalle.nivel_dificultad <> 'alta'
       OR v_detalle.secuencia -> 2 ->> 'codigo' <> 'PT-RGR' THEN
        RAISE EXCEPTION 'La ruta fija no quedó modificada: %', v_detalle;
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_rutas_fijas() WHERE nombre_estado = 'Test RGR' AND nombre_ruta = 'Ruta Uno'
                                                          AND nombre_municipio = 'Municipio A') THEN
        RAISE EXCEPTION 'La ruta conserva su nombre anterior';
    END IF;
    -- Sin secuencia, se conserva la que tenía.
    CALL sp_modificar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno Bis', 'Test RGR', 'Municipio A', 'Ruta Uno Bis',
        100, '07:30', 'alta', NULL);
    SELECT * INTO v_detalle FROM fn_consultar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno Bis');
    IF jsonb_array_length(v_detalle.secuencia) <> 4 OR v_detalle.duracion_estimada <> 100 THEN
        RAISE EXCEPTION 'Modificar sin secuencia cambió la secuencia o no cambió la duración';
    END IF;

    -- Criterio 5: el nombre de otra ruta del mismo municipio.
    BEGIN
        CALL sp_modificar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno Bis', 'Test RGR', 'Municipio A', 'Ruta Historial',
            100, '07:30', 'alta', NULL);
        RAISE EXCEPTION 'Se renombró una ruta con el nombre de otra (HU-17.3, criterio 5)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    -- Criterios 2 y 4: la secuencia y los datos siguen cumpliendo las RR.
    BEGIN
        CALL sp_modificar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno Bis', 'Test RGR', 'Municipio A', 'Ruta Uno Bis',
            100, '07:30', 'alta', jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1')));
        RAISE EXCEPTION 'La ruta quedó con un solo hito (HU-17.3, criterio 2)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_modificar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Uno Bis', 'Test RGR', 'Municipio A', 'Ruta Uno Bis',
            NULL, '07:30', 'alta', NULL);
        RAISE EXCEPTION 'La ruta fija quedó sin duración (HU-17.3, criterio 4)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- Una ruta que no existe, o que es dinámica, no se modifica como fija.
    BEGIN
        CALL sp_modificar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Ajena', 'Test RGR', 'Municipio A', 'Ruta Ajena',
            100, '07:30', 'alta', NULL);
        RAISE EXCEPTION 'Se modificó como fija una ruta dinámica';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: eliminar ruta fija (HU-17.4)
CREATE PROCEDURE pg_temp.test_eliminar_ruta_fija()
LANGUAGE plpgsql AS $$
BEGIN
    -- Criterio 1: sin recorridos, experiencias ni contrataciones, se elimina.
    CALL sp_eliminar_ruta_fija('Test RGR', 'Municipio B', 'Ruta Uno');
    IF EXISTS (SELECT 1 FROM fn_consultar_rutas_fijas() WHERE nombre_estado = 'Test RGR' AND nombre_municipio = 'Municipio B'
               AND nombre_ruta = 'Ruta Uno') THEN
        RAISE EXCEPTION 'La ruta fija no se eliminó';
    END IF;
    -- Criterio 2: con recorridos no se borra, y el mensaje dice por qué.
    BEGIN
        CALL sp_eliminar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Historial');
        RAISE EXCEPTION 'Se eliminó una ruta con recorridos (HU-17.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%recorridos%' THEN
            RAISE EXCEPTION 'El mensaje no dice que la ruta tiene recorridos: %', SQLERRM;
        END IF;
    END;
    BEGIN
        CALL sp_eliminar_ruta_fija('Test RGR', 'Municipio A', 'No existe');
        RAISE EXCEPTION 'Se eliminó una ruta que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    -- Una ruta dinámica no se elimina como fija.
    BEGIN
        CALL sp_eliminar_ruta_fija('Test RGR', 'Municipio A', 'Ruta Ajena');
        RAISE EXCEPTION 'Se eliminó como fija una ruta dinámica';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: rutas dinámicas del visitante (HU-25.1 a HU-25.4; RR-22, RR-34, RR-36)
CREATE PROCEDURE pg_temp.test_rutas_dinamicas()
LANGUAGE plpgsql AS $$
DECLARE
    v_ruta record;
BEGIN
    -- HU-25.1, criterios 1, 3 y 5: hitos, orden, transporte y visibilidad; los datos de
    -- toda ruta pueden quedar en blanco.
    CALL sp_registrar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Ruta', 'privada', 'a pie', NULL, NULL, NULL,
        jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
    CALL sp_registrar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Pública', 'pública', 'bicicleta', 60, '09:00', 'media',
        jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2'), pg_temp.h('Municipio B', 'Parroquia B', 'Hito 4')));
    CALL sp_registrar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Privada', 'privada', 'a pie', NULL, NULL, NULL,
        jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 3'), pg_temp.h('Municipio B', 'Parroquia B', 'Hito 4')));

    -- HU-25.2, criterio 1: solo mis rutas, privadas y públicas.
    IF (SELECT array_agg(nombre_ruta ORDER BY nombre_ruta) FROM fn_consultar_mis_rutas())
       <> ARRAY['Mi Privada', 'Mi Pública', 'Mi Ruta', 'Mi Usada']::VARCHAR[] THEN
        RAISE EXCEPTION 'El visitante no ve exactamente sus rutas: %',
            (SELECT array_agg(nombre_ruta) FROM fn_consultar_mis_rutas());
    END IF;
    -- V07: cuántos recorridos tiene cada ruta propia.
    IF (SELECT array_agg(nombre_ruta || '/' || recorridos ORDER BY nombre_ruta) FROM fn_consultar_mis_rutas())
       IS DISTINCT FROM ARRAY['Mi Privada/0', 'Mi Pública/0', 'Mi Ruta/0', 'Mi Usada/1'] THEN
        RAISE EXCEPTION 'V07 no cuenta los recorridos de cada ruta';
    END IF;
    -- V07: los hitos que el visitante puede poner en su ruta (HU-25.1, criterio 1).
    IF NOT EXISTS (SELECT 1 FROM fn_hitos_ruta_dinamica()
                   WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
                         = ('Test RGR', 'Municipio B', 'Parroquia B', 'Hito 4')) THEN
        RAISE EXCEPTION 'V07 no ofrece los hitos registrados';
    END IF;
    -- HU-25.2, criterio 2: hitos, orden y preferencia de transporte.
    SELECT * INTO v_ruta FROM fn_consultar_mi_ruta('Test RGR', 'Municipio A', 'Mi Pública');
    IF v_ruta.preferencia_transporte <> 'bicicleta' OR v_ruta.visibilidad <> 'pública'
       OR jsonb_array_length(v_ruta.hitos) <> 2 OR v_ruta.hitos -> 1 ->> 'nombre' <> 'Hito 4' THEN
        RAISE EXCEPTION 'El detalle de la ruta dinámica no coincide: %', v_ruta;
    END IF;
    -- La ruta de otro visitante no se consulta, ni se modifica, ni se elimina.
    BEGIN
        PERFORM * FROM fn_consultar_mi_ruta('Test RGR', 'Municipio A', 'Ruta Ajena');
        RAISE EXCEPTION 'Un visitante consultó la ruta de otro (sección 8)';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    BEGIN
        CALL sp_modificar_ruta_dinamica('Test RGR', 'Municipio A', 'Ruta Ajena', 'Test RGR', 'Municipio A', 'Ruta Ajena',
            'pública', 'a pie', NULL, NULL, NULL, NULL);
        RAISE EXCEPTION 'Un visitante modificó la ruta de otro (HU-25.3, criterio 1)';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    BEGIN
        CALL sp_eliminar_ruta_dinamica('Test RGR', 'Municipio A', 'Ruta Ajena');
        RAISE EXCEPTION 'Un visitante eliminó la ruta de otro (HU-25.4, criterio 1)';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    -- HU-25.1, criterio 2: al menos dos hitos; criterio 4: nombre repetido, aunque sea
    -- de una ruta de otro (sección 8).
    BEGIN
        CALL sp_registrar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Corta', 'privada', 'a pie', NULL, NULL, NULL,
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1')));
        RAISE EXCEPTION 'Se registró una ruta dinámica con un solo hito';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_ruta_dinamica('Test RGR', 'Municipio A', 'Ruta Ajena', 'privada', 'a pie', NULL, NULL, NULL,
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
        RAISE EXCEPTION 'Se registró una ruta dinámica repetida';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    -- Solo hitos: la ruta dinámica no lleva paradas (HU-25.1, criterio 1).
    BEGIN
        CALL sp_registrar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Parada', 'privada', 'a pie', NULL, NULL, NULL,
            jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.p('PT-RGR'),
                              pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
        RAISE EXCEPTION 'Se registró una parada en una ruta dinámica';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    -- HU-25.3, criterios 2 y 3: hitos, orden, transporte y visibilidad.
    CALL sp_modificar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Ruta', 'Test RGR', 'Municipio A', 'Mi Ruta',
        'pública', 'transporte público', 45, NULL, 'baja',
        jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1'), pg_temp.h('Municipio A', 'Parroquia A', 'Hito 3'),
                          pg_temp.h('Municipio A', 'Parroquia A', 'Hito 2')));
    SELECT * INTO v_ruta FROM fn_consultar_mi_ruta('Test RGR', 'Municipio A', 'Mi Ruta');
    IF v_ruta.visibilidad <> 'pública' OR v_ruta.preferencia_transporte <> 'transporte público'
       OR jsonb_array_length(v_ruta.hitos) <> 3 OR v_ruta.hitos -> 1 ->> 'nombre' <> 'Hito 3' THEN
        RAISE EXCEPTION 'La ruta dinámica no quedó modificada: %', v_ruta;
    END IF;
    -- HU-25.3, criterio 4.
    BEGIN
        CALL sp_modificar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Ruta', 'Test RGR', 'Municipio A', 'Mi Ruta',
            'pública', 'a pie', NULL, NULL, NULL, jsonb_build_array(pg_temp.h('Municipio A', 'Parroquia A', 'Hito 1')));
        RAISE EXCEPTION 'La ruta dinámica quedó con un solo hito';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- HU-25.3, criterio 5: el nombre de otra ruta del mismo municipio, aunque sea ajena.
    BEGIN
        CALL sp_modificar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Ruta', 'Test RGR', 'Municipio A', 'Ruta Ajena',
            'pública', 'a pie', NULL, NULL, NULL, NULL);
        RAISE EXCEPTION 'Se renombró una ruta dinámica con el nombre de otra';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- HU-25.4, criterio 3: con recorridos no se borra, y el mensaje dice por qué.
    BEGIN
        CALL sp_eliminar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Usada');
        RAISE EXCEPTION 'Se eliminó una ruta dinámica con recorridos (HU-25.4, criterio 3)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%recorridos%' THEN
            RAISE EXCEPTION 'El mensaje no dice que la ruta tiene recorridos: %', SQLERRM;
        END IF;
    END;
    -- HU-25.4, criterio 2: se elimina.
    CALL sp_eliminar_ruta_dinamica('Test RGR', 'Municipio A', 'Mi Privada');
    IF EXISTS (SELECT 1 FROM fn_consultar_mis_rutas() WHERE nombre_ruta = 'Mi Privada') THEN
        RAISE EXCEPTION 'La ruta dinámica no se eliminó';
    END IF;
END;
$$;

-- ------------------------------------------
-- Caso: rutas por categoría y territorio (HU-03)
CREATE PROCEDURE pg_temp.test_listar_rutas()
LANGUAGE plpgsql AS $$
BEGIN
    -- Criterios 2 y 3: rutas con algún hito de la categoría y origen en el municipio;
    -- fijas y dinámicas públicas, no privadas (Ruta Ajena es privada).
    IF (SELECT array_agg(nombre_ruta || ':' || tipo_ruta ORDER BY nombre_ruta)
        FROM fn_listar_rutas('Categoría de prueba', 'Test RGR', 'Municipio A'))
       <> ARRAY['Mi Pública:dinámica', 'Mi Ruta:dinámica', 'Ruta Historial:fija', 'Ruta Uno Bis:fija',
                'Ruta Valorada:fija']::TEXT[] THEN
        RAISE EXCEPTION 'HU-03 no lista las rutas esperadas: %',
            (SELECT array_agg(nombre_ruta) FROM fn_listar_rutas('Categoría de prueba', 'Test RGR', 'Municipio A'));
    END IF;
    -- Por categoría y en todo el estado (criterio 1): las que pasan por el Hito 4, con
    -- origen en cualquiera de sus municipios.
    IF (SELECT array_agg(nombre_ruta || ' @ ' || nombre_municipio ORDER BY nombre_ruta)
        FROM fn_listar_rutas('Categoría RGR', 'Test RGR', NULL))
       <> ARRAY['Mi Pública @ Municipio A', 'Ruta Uno @ Municipio B']::TEXT[] THEN
        RAISE EXCEPTION 'HU-03 no filtra por categoría en el estado: %',
            (SELECT array_agg(nombre_ruta) FROM fn_listar_rutas('Categoría RGR', 'Test RGR', NULL));
    END IF;
    -- En un municipio, solo las que tienen allí su origen (criterio 2).
    IF (SELECT array_agg(nombre_ruta) FROM fn_listar_rutas('Categoría RGR', 'Test RGR', 'Municipio B'))
       <> ARRAY['Ruta Uno']::VARCHAR[] THEN
        RAISE EXCEPTION 'HU-03 listó rutas con origen fuera del municipio';
    END IF;
    -- Criterio 4: sin rutas, la lista viene vacía (la interfaz lo indica).
    IF EXISTS (SELECT 1 FROM fn_listar_rutas('Categoría sin rutas', 'Test RGR', NULL)) THEN
        RAISE EXCEPTION 'HU-03 listó rutas de una categoría que ninguna ruta tiene';
    END IF;
    -- V02 muestra de cada ruta su origen (el primer hito), cuántos de sus hitos son de la
    -- categoría, su calificación promedio y, si es dinámica, quién la creó.
    IF (SELECT array_agg(concat_ws('|', nombre_ruta, origen, hitos_categoria, total_hitos,
                                   calificacion_promedio, evaluaciones, creador) ORDER BY nombre_ruta)
        FROM fn_listar_rutas('Categoría RGR', 'Test RGR', NULL))
       <> ARRAY['Mi Pública|Hito 2|1|2|0|Nombre Apellido', 'Ruta Uno|Hito 4|1|2|0']::TEXT[] THEN
        RAISE EXCEPTION 'HU-03 no da origen, hitos de la categoría ni autor: %',
            (SELECT array_agg(concat_ws('|', nombre_ruta, origen, hitos_categoria, total_hitos,
                                        calificacion_promedio, evaluaciones, creador))
             FROM fn_listar_rutas('Categoría RGR', 'Test RGR', NULL));
    END IF;
    IF (SELECT concat_ws('|', origen, hitos_categoria, total_hitos, calificacion_promedio, evaluaciones)
        FROM fn_listar_rutas('Categoría de prueba', 'Test RGR', 'Municipio A')
        WHERE nombre_ruta = 'Ruta Valorada') <> 'Hito 3|2|2|4.5|2' THEN
        RAISE EXCEPTION 'HU-03 no promedia las evaluaciones de la ruta';
    END IF;
    -- Criterio 1: el visitante elige entre las categorías y los territorios registrados.
    IF NOT EXISTS (SELECT 1 FROM fn_categorias_explorar() WHERE denominacion = 'Categoría RGR')
       OR (SELECT array_agg(nombre_municipio ORDER BY nombre_municipio) FROM fn_territorios_explorar()
           WHERE nombre_estado = 'Test RGR') <> ARRAY['Municipio A', 'Municipio B']::VARCHAR[] THEN
        RAISE EXCEPTION 'HU-03 no ofrece las categorías y los territorios para filtrar';
    END IF;
END;
$$;

-- ------------------------------------------
-- Caso: detalle de una ruta para el visitante (V04)
CREATE PROCEDURE pg_temp.test_detalle_ruta()
LANGUAGE plpgsql AS $$
DECLARE
    v_detalle RECORD;
BEGIN
    -- Datos de la ruta, categorías de sus hitos, guías adscritos (HU-28, criterio 4) y
    -- pasos en orden, con la modalidad de la parada, la posición y la distancia desde el
    -- paso anterior (HU-04, criterio 4).
    SELECT * INTO v_detalle FROM fn_detalle_ruta('Test RGR', 'Municipio B', 'Ruta Detalle');
    IF concat_ws('|', v_detalle.tipo_ruta, v_detalle.duracion_estimada, v_detalle.mejor_horario_inicio,
                 v_detalle.nivel_dificultad, array_to_string(v_detalle.categorias, ','),
                 v_detalle.calificacion_promedio, v_detalle.evaluaciones, cardinality(v_detalle.guias))
       <> 'fija|30|07:30:00|alta|Categoría de prueba|0|0' THEN
        RAISE EXCEPTION 'V04 no devuelve los datos de la ruta: %', v_detalle;
    END IF;
    IF (SELECT array_agg(concat_ws('|', p->>'orden', p->>'tipo', p->>'nombre', p->>'modalidad',
                                   p->>'latitud', p->>'distancia_m') ORDER BY (p->>'orden')::INTEGER)
        FROM jsonb_array_elements(v_detalle.pasos) p)
       <> ARRAY['1|hito|Hito D1|0', '2|parada|Parada RGR|autobús|0|0', '3|hito|Hito D2|0.009|1001']::TEXT[] THEN
        RAISE EXCEPTION 'V04 no devuelve la secuencia: %', v_detalle.pasos;
    END IF;
    -- Cada hito trae su estado, municipio y parroquia para abrir su ficha (V03); una
    -- parada no los trae.
    IF (SELECT array_agg(concat_ws('|', p->>'orden', p->>'estado', p->>'municipio', p->>'parroquia')
                         ORDER BY (p->>'orden')::INTEGER)
        FROM jsonb_array_elements(v_detalle.pasos) p)
       <> ARRAY['1|Test RGR|Municipio B|Parroquia B', '2', '3|Test RGR|Municipio B|Parroquia B']::TEXT[] THEN
        RAISE EXCEPTION 'V04 no identifica cada hito para abrir su ficha: %', v_detalle.pasos;
    END IF;
    -- Calificación promedio de las evaluaciones y guías adscritos de una ruta fija.
    SELECT * INTO v_detalle FROM fn_detalle_ruta('Test RGR', 'Municipio A', 'Ruta Valorada');
    IF concat_ws('|', v_detalle.calificacion_promedio, v_detalle.evaluaciones) <> '4.5|2' THEN
        RAISE EXCEPTION 'V04 no promedia las evaluaciones: %', v_detalle;
    END IF;
    SELECT * INTO v_detalle FROM fn_detalle_ruta('Test RGR', 'Municipio A', 'Ruta Historial');
    IF v_detalle.guias <> ARRAY['RTN-RGR']::VARCHAR[] THEN
        RAISE EXCEPTION 'V04 no muestra los guías adscritos: %', v_detalle.guias;
    END IF;
    -- El autor consulta su ruta dinámica privada; una ruta dinámica no tiene guías.
    SELECT * INTO v_detalle FROM fn_detalle_ruta('Test RGR', 'Municipio A', 'Mi Usada');
    IF v_detalle.tipo_ruta <> 'dinámica' OR cardinality(v_detalle.guias) <> 0 THEN
        RAISE EXCEPTION 'V04 no muestra la ruta privada a su autor: %', v_detalle;
    END IF;
    -- La ruta privada de otro visitante y una ruta inexistente responden igual.
    BEGIN
        PERFORM * FROM fn_detalle_ruta('Test RGR', 'Municipio A', 'Ruta Ajena');
        RAISE EXCEPTION 'V04 mostró la ruta privada de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    BEGIN
        PERFORM * FROM fn_detalle_ruta('Test RGR', 'Municipio A', 'Ruta Inexistente');
        RAISE EXCEPTION 'V04 mostró una ruta que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: privilegios efectivos (contrato de seguridad, sección 5). Cada rutina la
-- ejecuta solo su rol y comprueba la cuenta con la función de identidad de ese rol.
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_propio TEXT;
    v_identidad TEXT;
    v_fuente TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina, v_propio IN
        SELECT p.oid::regprocedure,
               CASE WHEN p.proname LIKE '%fija%' THEN 'rol_administrador' ELSE 'rol_visitante' END
        FROM pg_proc p
        WHERE p.pronamespace = 'rutasvzla'::regnamespace
          AND p.proname = ANY (ARRAY['sp_registrar_ruta_fija', 'fn_consultar_rutas_fijas', 'fn_consultar_ruta_fija',
                                     'sp_modificar_ruta_fija', 'sp_eliminar_ruta_fija', 'fn_listar_rutas',
                                     'sp_registrar_ruta_dinamica', 'fn_consultar_mis_rutas', 'fn_consultar_mi_ruta',
                                     'sp_modificar_ruta_dinamica', 'sp_eliminar_ruta_dinamica',
                                     'fn_categorias_explorar', 'fn_territorios_explorar', 'fn_detalle_ruta',
                                     'fn_elementos_ruta_fija', 'fn_hitos_ruta_dinamica']) LOOP
        v_total := v_total + 1;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') <> (v_rol = v_propio) THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
        v_identidad := CASE v_propio WHEN 'rol_administrador' THEN 'fn_administrador_actual'
                                     ELSE 'fn_visitante_actual' END;
        SELECT p.prosrc INTO v_fuente FROM pg_proc p WHERE p.oid = v_rutina;
        IF v_fuente NOT LIKE '%PERFORM ' || v_identidad || '();%'
           AND v_fuente NOT LIKE '%v_visitante := ' || v_identidad || '();%' THEN
            RAISE EXCEPTION '% no comprueba la cuenta de su actor', v_rutina;
        END IF;
    END LOOP;
    IF v_total <> 16 THEN
        RAISE EXCEPTION 'Se esperaban 16 rutinas y hay %', v_total;
    END IF;
END
$$;

-- La regla de qué rutas puede consultar o recorrer cada actor vive en una sola función
-- interna, fn_ruta_visible, que usan HU-04, HU-05, VA-1 y VA-2. Ningún rol la ejecuta.
DO $$
DECLARE
    v_rol TEXT;
BEGIN
    IF EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'rutasvzla'::regnamespace
               AND p.proname IN ('fn_ruta_consultable', 'fn_ruta_recorrible')) THEN
        RAISE EXCEPTION 'Sigue duplicada la regla de visibilidad de rutas';
    END IF;
    IF to_regprocedure('rutasvzla.fn_ruta_visible(varchar, varchar, varchar, varchar, varchar, varchar)') IS NULL THEN
        RAISE EXCEPTION 'Falta fn_ruta_visible';
    END IF;
    FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                 'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
        IF has_function_privilege(v_rol, 'rutasvzla.fn_ruta_visible(varchar, varchar, varchar, varchar, varchar, varchar)',
                                  'EXECUTE') THEN
            RAISE EXCEPTION '% puede ejecutar fn_ruta_visible', v_rol;
        END IF;
    END LOOP;
    IF (SELECT count(*) FROM pg_proc p WHERE p.pronamespace = 'rutasvzla'::regnamespace
          AND p.proname IN ('fn_servicios_en_ruta', 'fn_paradas_transbordo', 'fn_tiempos_ruta', 'fn_desvios_ruta')
          AND p.prosrc LIKE '%fn_ruta_visible(%') <> 4 THEN
        RAISE EXCEPTION 'Alguna consulta no usa fn_ruta_visible';
    END IF;
END
$$;

-- ------------------------------------------
-- Ejecutar los casos como la aplicación.
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_ruta_fija(), pg_temp.test_modificar_ruta_fija(),
                           pg_temp.test_eliminar_ruta_fija() TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_rutas_dinamicas(), pg_temp.test_listar_rutas(),
                           pg_temp.test_detalle_ruta() TO rol_visitante;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL pg_temp.test_registrar_ruta_fija();
CALL pg_temp.test_modificar_ruta_fija();

RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visit_id', true) \gset
CALL pg_temp.test_rutas_dinamicas();
CALL pg_temp.test_listar_rutas();
CALL pg_temp.test_detalle_ruta();

RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL pg_temp.test_eliminar_ruta_fija();

-- Con el rol de visitante, la cuenta de un administrador no es un visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    PERFORM * FROM fn_consultar_mis_rutas();
    RAISE EXCEPTION 'Una cuenta de administrador consultó rutas de visitante';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;
-- El rol de actor no lee las tablas directamente.
DO $$
BEGIN
    PERFORM 1 FROM ruta_turistica LIMIT 1;
    RAISE EXCEPTION 'El rol de visitante leyó ruta_turistica directamente';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

-- Al confirmar, las reglas diferidas siguen cumpliéndose.
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: rutas-gestion (rutinas de HU-03, HU-17, HU-25 y el detalle de V04)'
