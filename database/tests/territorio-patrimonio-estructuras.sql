-- ============================================================
/**
 * @file database/tests/territorio-patrimonio-estructuras.sql
 * @brief Estructuras relacionales de territorio y patrimonio.
 * @spec SDD-TP-07, SDD-TP-06, SDD-TP-04, SDD-TP-05
 * @test Estructuras relacionales de territorio y patrimonio.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las tablas, atributos y restricciones comprobados coinciden con el contrato.
 * @restriction RR-81, RR-12, RR-82, RR-83, RR-93, RR-94, RR-78, RR-80, RR-15, RR-16, RR-17,
 * RR-84, RR-18, RR-95, RR-19
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Primera iteración: las 18 relaciones restantes del capítulo 6.1.
-- Verificación del catálogo, claves, tipos y restricciones simples.
-- Los casos de participación mínima y reglas interrelacionales son separados.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_tabla TEXT;
    v_faltan TEXT;
BEGIN
    FOREACH v_tabla IN ARRAY ARRAY[
        'punto_geoespacial','punto_hipervinculo','recurso_3d','proyecta',
        'ente_publico','cuenta_ente_publico','competencia',
        'incidencia','genera','afecta_hito','afecta_tramo','verifica','prorroga','cierra',
        'evaluacion_experiencia','respaldada_por','evalua_hito','evalua_ruta'
    ] LOOP
        IF to_regclass('rutasvzla.' || v_tabla) IS NULL THEN
            RAISE EXCEPTION 'Falta relación estructural: %', v_tabla;
        END IF;
        IF NOT EXISTS (SELECT 1 FROM pg_constraint
                       WHERE conrelid = to_regclass('rutasvzla.' || v_tabla)
                         AND contype = 'p') THEN
            RAISE EXCEPTION 'Falta clave primaria: %', v_tabla;
        END IF;
    END LOOP;

    -- Deben existir todas las FK cuyos destinos ya existen en el repositorio.
    SELECT string_agg(t.nombre, ', ') INTO v_faltan
    FROM (VALUES
        ('fk_punto_geoespacial_hito'), ('fk_punto_hipervinculo_punto_geoespacial'),
        ('fk_proyecta_punto_geoespacial'), ('fk_proyecta_recurso_3d'),
        ('fk_cuenta_ente_publico_cuenta'), ('fk_genera_cuenta'), ('fk_verifica_funcionario'), ('fk_cierra_funcionario'),
        ('fk_cuenta_ente_publico_ente_publico'), ('fk_competencia_ente_publico'),
        ('fk_competencia_municipio'), ('fk_genera_incidencia'),
        ('fk_afecta_hito_incidencia'), ('fk_afecta_hito_hito'),
        ('fk_afecta_tramo_incidencia'), ('fk_afecta_tramo_tramo'),
        ('fk_verifica_incidencia'), ('fk_prorroga_incidencia'), ('fk_cierra_incidencia'),
        ('fk_respaldada_por_evaluacion_experiencia'), ('fk_respaldada_por_recorrido'),
        ('fk_evalua_hito_evaluacion_experiencia'), ('fk_evalua_hito_hito'),
        ('fk_evalua_ruta_evaluacion_experiencia'), ('fk_evalua_ruta_ruta_turistica')
    ) t(nombre)
    WHERE NOT EXISTS (SELECT 1 FROM pg_constraint c
        JOIN pg_namespace n ON n.oid = c.connamespace
        WHERE c.conname = t.nombre AND n.nspname = 'rutasvzla'
          AND c.contype = 'f' AND c.confupdtype = 'c');
    IF v_faltan IS NOT NULL THEN
        RAISE EXCEPTION 'Faltan claves o cascadas: %', v_faltan;
    END IF;

    -- RR-81: tamaño de recurso.
    BEGIN
        INSERT INTO recurso_3d VALUES (901, 'glb', '1', 0, '/prueba.glb', 'prueba');
        RAISE EXCEPTION 'RR-81 aceptó tamaño no positivo';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO recurso_3d VALUES (901, 'glb', '1', 2, '/prueba.glb', 'prueba');
    BEGIN
        INSERT INTO recurso_3d VALUES (901, 'glb', '2', 3, '/otro.glb', 'prueba');
        RAISE EXCEPTION 'Se aceptó un identificador repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    UPDATE recurso_3d SET id_recurso = 902 WHERE id_recurso = 901;
    IF NOT EXISTS (SELECT 1 FROM recurso_3d WHERE id_recurso = 902) THEN
        RAISE EXCEPTION 'No se pudo modificar identificador de recurso';
    END IF;

    -- RR-12 y RR-82.
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-X', 'Prueba', 'otro', 'Enlace', 'Decreto');
        RAISE EXCEPTION 'RR-82 aceptó nivel territorial inválido';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO ente_publico VALUES ('TEST-A', 'Ente prueba', 'municipal', 'Enlace', 'Decreto');
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-B', 'Ente prueba', 'nacional', 'Enlace', 'Decreto');
        RAISE EXCEPTION 'RR-12 aceptó denominación repetida';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- RR-83, RR-93.
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento,
            estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-20 10:00', 'extremo', 'Prueba', 'preliminar', '2026-11-21');
        RAISE EXCEPTION 'RR-83 aceptó severidad inválida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento,
            estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-20 10:00', 'medio', 'Prueba', 'preliminar', '2026-11-19');
        RAISE EXCEPTION 'RR-93 aceptó fecha anterior a detección';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- RR-94.
    BEGIN
        INSERT INTO evaluacion_experiencia VALUES ('TEST-E', 6, 3, 'Prueba', '2026-11-30', true);
        RAISE EXCEPTION 'RR-94 aceptó calificación fuera de rango';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END $$;
ROLLBACK;
\echo 'OK: estructuras restantes de Javier'

-- Reglas de participación, independencia y cardinalidad.
-- Se prueban las participaciones estructurales independientemente de los actores.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_id integer;
BEGIN
    INSERT INTO estado VALUES ('Test relaciones J');
    INSERT INTO municipio VALUES ('Test relaciones J', 'A'), ('Test relaciones J', 'B');
    INSERT INTO parroquia VALUES ('Test relaciones J', 'A', 'P');
    INSERT INTO hito VALUES ('Test relaciones J', 'A', 'P', 'H', 'Prueba', true, 'disponible', NULL);
    INSERT INTO categoria VALUES ('Cat relaciones J');
    INSERT INTO clasifica VALUES ('Test relaciones J', 'A', 'P', 'H', 'Cat relaciones J');
    INSERT INTO ubicacion_geografica VALUES (10, -66, 100);
    INSERT INTO registra VALUES ('Test relaciones J', 'A', 'P', 'H', 10, -66, 100);
    INSERT INTO recurso_3d VALUES (903, 'glb', '1', 2, '/prueba.glb', 'Prueba');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-78 y RR-80: probar cada límite por separado, sin llegar a RR-15.
    DECLARE
        v_datos RECORD;
    BEGIN
        FOR v_datos IN SELECT * FROM (VALUES
            (90.000001, -66, 1, 0, 0, 0, 20, 1),
            (10, -180.000001, 1, 0, 0, 0, 20, 1),
            (10, -66, -1, 0, 0, 0, 20, 1),
            (10, -66, 1, -0.01, 0, 0, 20, 1),
            (10, -66, 1, 360, 0, 0, 20, 1),
            (10, -66, 1, 0, -90.01, 0, 20, 1),
            (10, -66, 1, 0, 90.01, 0, 20, 1),
            (10, -66, 1, 0, 0, -0.01, 20, 1),
            (10, -66, 1, 0, 0, 360, 20, 1),
            (10, -66, 1, 0, 0, 0, 0, 1),
            (10, -66, 1, 0, 0, 0, 20, 0)
        ) AS datos(latitud, longitud, altitud, azimut, inclinacion, rotacion, radio, escala)
        LOOP
            BEGIN
                INSERT INTO punto_geoespacial VALUES ('Test relaciones J', 'A', 'P', 'H',
                    v_datos.latitud, v_datos.longitud, v_datos.altitud, v_datos.azimut,
                    v_datos.inclinacion, v_datos.rotacion, v_datos.radio, v_datos.escala);
                RAISE EXCEPTION 'RR-78/80 permitió parámetro inválido: %', v_datos;
            EXCEPTION WHEN check_violation THEN NULL;
            END;
        END LOOP;
    END;
    INSERT INTO punto_geoespacial VALUES ('Test relaciones J', 'A', 'P', 'H', -90, 180, 0, 359.99, -90, 359.99, 0.01, 0.01);
    INSERT INTO proyecta VALUES ('Test relaciones J', 'A', 'P', 'H', -90, 180, 0, 903);
    INSERT INTO punto_geoespacial VALUES ('Test relaciones J', 'A', 'P', 'H', 90, -180, 0, 0, 90, 0, 1, 1);
    INSERT INTO proyecta VALUES ('Test relaciones J', 'A', 'P', 'H', 90, -180, 0, 903);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    DELETE FROM proyecta WHERE nombre_estado = 'Test relaciones J';
    DELETE FROM punto_geoespacial WHERE nombre_estado = 'Test relaciones J';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-15: punto y recurso se registran juntos.
    BEGIN
        INSERT INTO punto_geoespacial VALUES ('Test relaciones J', 'A', 'P', 'H', 10, -66, 1, 0, 0, 0, 20, 1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-15 no rechazó un punto sin recurso';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-15:%' THEN RAISE; END IF;
    END;
    INSERT INTO punto_geoespacial VALUES ('Test relaciones J', 'A', 'P', 'H', 10, -66, 1, 0, 0, 0, 20, 1);
    INSERT INTO proyecta VALUES ('Test relaciones J', 'A', 'P', 'H', 10, -66, 1, 903);
    INSERT INTO punto_hipervinculo VALUES ('Test relaciones J', 'A', 'P', 'H', 10, -66, 1, 'https://example.org/');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        DELETE FROM proyecta WHERE id_recurso = 903;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-15 no rechazó quitar el recurso obligatorio';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-15:%' THEN RAISE; END IF;
    END;
    UPDATE recurso_3d SET id_recurso = 904 WHERE id_recurso = 903;
    IF NOT EXISTS (SELECT 1 FROM proyecta WHERE id_recurso = 904) THEN
        RAISE EXCEPTION 'No se propagó cambio de identificador a PROYECTA';
    END IF;
    BEGIN
        DELETE FROM recurso_3d WHERE id_recurso = 904;
        RAISE EXCEPTION 'Se eliminó un recurso utilizado';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    DELETE FROM proyecta WHERE id_recurso = 904;
    DELETE FROM punto_geoespacial WHERE nombre_estado = 'Test relaciones J';
    SET CONSTRAINTS ALL IMMEDIATE;
    IF EXISTS (SELECT 1 FROM punto_hipervinculo WHERE nombre_estado = 'Test relaciones J')
       OR NOT EXISTS (SELECT 1 FROM recurso_3d WHERE id_recurso = 904) THEN
        RAISE EXCEPTION 'Eliminar el punto no conservó la independencia del recurso';
    END IF;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-16, RR-17, RR-82. Los casos negativos no crean cuentas.
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-RR16', 'Ente RR16', 'nacional', 'Enlace', 'Decreto');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-16 no rechazó ente sin competencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-16:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-RR82', 'Ente RR82', 'municipal', 'Enlace', 'Decreto');
        INSERT INTO competencia VALUES ('TEST-RR82', 'Test relaciones J', 'A'), ('TEST-RR82', 'Test relaciones J', 'B');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-82 no rechazó ente municipal con dos municipios';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-82:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-RR17', 'Ente RR17', 'municipal', 'Enlace', 'Decreto');
        INSERT INTO competencia VALUES ('TEST-RR17', 'Test relaciones J', 'A');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-17 no rechazó ente sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-17:%' THEN RAISE; END IF;
    END;

    -- RR-84: falta objetivo. RR-18: objetivo válido sin generador.
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-30 08:00', 'medio', 'Prueba', 'preliminar', '2026-12-01')
        RETURNING numero_reporte INTO v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-84 no rechazó incidencia sin objetivo';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-84:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-30 08:00', 'medio', 'Prueba', 'preliminar', '2026-12-01')
        RETURNING numero_reporte INTO v_id;
        INSERT INTO afecta_hito VALUES (v_id, 'Test relaciones J', 'A', 'P', 'H');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-18 no rechazó incidencia sin generador';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-18:%' THEN RAISE; END IF;
    END;

    -- RR-95: falta objetivo. RR-19: evaluación con objetivo sin recorrido.
    BEGIN
        INSERT INTO evaluacion_experiencia VALUES ('TEST-RR95', 4, 4, 'Prueba', '2026-11-30', true);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-95 no rechazó evaluación sin objetivo';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-95:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO evaluacion_experiencia VALUES ('TEST-RR19', 4, 4, 'Prueba', '2026-11-30', true);
        INSERT INTO evalua_hito VALUES ('TEST-RR19', 'Test relaciones J', 'A', 'P', 'H');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-19 no rechazó evaluación sin respaldo';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-19:%' THEN RAISE; END IF;
    END;
END $$;
ROLLBACK;
\echo 'OK: participación mínima y objetivos de patrimonio, instituciones, incidencias y evaluaciones'
