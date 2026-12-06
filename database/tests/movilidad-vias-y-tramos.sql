-- ============================================================
/**
 * @file database/tests/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Integridad relacional de vías, modos, tramos y conexiones.
 * @spec SDD-MR-03
 * @test Integridad relacional de vías, modos, tramos y conexiones.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las relaciones válidas se aceptan y las infracciones previstas se rechazan.
 * @fixture fixtures/hitos-prueba.sql
 * @restriction RR-102, RR-103, RR-29, RR-30, RR-5, RR-84
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Pruebas estructurales de movilidad-vias-y-tramos.
-- HU-15.1/3/4 y HU-35.1/3/4: tablas, claves, CHECK de RR-102 y RR-103, y acciones
-- referenciales (sección 8 de la spec). RR-29 y RR-30 («al menos un tramo» y
-- «al menos un modo») se prueban con sus triggers diferidos en 03_reglas.
-- HU-15.4 y HU-35.4: las paradas que bloquean se prueban en movilidad-paradas.sql;
-- las incidencias y los hitos (afecta_tramo y se_ubica_en, Javier), al final de este
-- archivo.

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
DECLARE
    v_valor text;
BEGIN
    INSERT INTO estado VALUES ('Test VT');
    INSERT INTO municipio VALUES ('Test VT', 'Municipio A'), ('Test VT', 'Municipio B');

    -- HU-15.1, criterios 1, 2 y 4: una vía con nombre, tipo, terreno y estado.
    INSERT INTO via (nombre_estado, nombre_municipio, nombre_via, tipo_via, condicion_terreno, estado_via)
        VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 'avenida', 'asfalto', 'habilitada');

    -- HU-15.1, criterio 3: mismo nombre en el mismo municipio y estado se rechaza.
    BEGIN
        INSERT INTO via VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 'calle', 'tierra', 'habilitada');
        RAISE EXCEPTION 'Se aceptó una vía repetida en el mismo municipio';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    -- El mismo nombre sí se acepta en otro municipio.
    INSERT INTO via VALUES ('Test VT', 'Municipio B', 'Avenida Uno', 'avenida', 'asfalto', 'habilitada');

    -- HU-15.1, criterio 2: la vía se ubica en un municipio que existe.
    BEGIN
        INSERT INTO via VALUES ('Test VT', 'Inexistente', 'Calle Sola', 'calle', 'asfalto', 'habilitada');
        RAISE EXCEPTION 'Se aceptó una vía en un municipio inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    -- HU-15.1, criterio 1: tipo y condiciones del terreno son obligatorios.
    BEGIN
        INSERT INTO via VALUES ('Test VT', 'Municipio A', 'Sin Tipo', NULL, 'asfalto', 'habilitada');
        RAISE EXCEPTION 'Se aceptó una vía sin tipo';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO via VALUES ('Test VT', 'Municipio A', 'Sin Terreno', 'calle', NULL, 'habilitada');
        RAISE EXCEPTION 'Se aceptó una vía sin condiciones del terreno';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    -- RR-102: los siete tipos y los dos estados permitidos se aceptan, con sus tildes.
    FOREACH v_valor IN ARRAY ARRAY['calle', 'avenida', 'bulevar', 'caminería', 'sendero', 'puente', 'otro'] LOOP
        INSERT INTO via VALUES ('Test VT', 'Municipio B', 'Tipo ' || v_valor, v_valor, 'asfalto', 'habilitada');
    END LOOP;
    INSERT INTO via VALUES ('Test VT', 'Municipio B', 'Vía cerrada', 'calle', 'asfalto',
                            'cierre total por mantenimiento');

    -- RR-102: otro tipo u otro estado se rechazan.
    BEGIN
        INSERT INTO via VALUES ('Test VT', 'Municipio A', 'Autopista', 'autopista', 'asfalto', 'habilitada');
        RAISE EXCEPTION 'Se aceptó un tipo de vía fuera de RR-102';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO via VALUES ('Test VT', 'Municipio A', 'Cerrada', 'calle', 'asfalto', 'cerrada');
        RAISE EXCEPTION 'Se aceptó un estado de vía fuera de RR-102';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- RR-102: los cuatro modos permitidos se aceptan.
    FOREACH v_valor IN ARRAY ARRAY['a pie', 'bicicleta', 'transporte público', 'vehículo adaptado'] LOOP
        INSERT INTO via_modo VALUES ('Test VT', 'Municipio A', 'Avenida Uno', v_valor);
    END LOOP;

    BEGIN
        INSERT INTO via_modo VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 'a pie');
        RAISE EXCEPTION 'Se aceptó un modo repetido en la misma vía';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO via_modo VALUES ('Test VT', 'Municipio B', 'Avenida Uno', 'helicóptero');
        RAISE EXCEPTION 'Se aceptó un modo fuera de RR-102';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO via_modo VALUES ('Test VT', 'Municipio A', 'No existe', 'a pie');
        RAISE EXCEPTION 'Se aceptó un modo de una vía inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    -- HU-35.1, criterios 1 y 2: tramos numerados de una vía, con desnivel y escalinata.
    INSERT INTO tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo, tiene_escalinata, tiene_desnivel)
        VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 1, false, false),
               ('Test VT', 'Municipio A', 'Avenida Uno', 2, true, false),
               ('Test VT', 'Municipio B', 'Avenida Uno', 1, false, true);

    BEGIN
        INSERT INTO tramo VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 1, false, false);
        RAISE EXCEPTION 'Se aceptó un número de tramo repetido en la misma vía';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO tramo VALUES ('Test VT', 'Municipio A', 'No existe', 1, false, false);
        RAISE EXCEPTION 'Se aceptó un tramo de una vía inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO tramo VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 3, NULL, false);
        RAISE EXCEPTION 'Se aceptó un tramo sin indicar si tiene escalinata';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    -- HU-35.1, criterio 3: conexiones entre tramos, también de vías distintas.
    INSERT INTO conecta (estado_origen, municipio_origen, via_origen, tramo_origen,
                         estado_destino, municipio_destino, via_destino, tramo_destino)
        VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 1, 'Test VT', 'Municipio A', 'Avenida Uno', 2),
               ('Test VT', 'Municipio A', 'Avenida Uno', 2, 'Test VT', 'Municipio B', 'Avenida Uno', 1);

    -- RR-103 (HU-35.1, criterio 4): un tramo no se conecta consigo mismo.
    BEGIN
        INSERT INTO conecta VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 1,
                                    'Test VT', 'Municipio A', 'Avenida Uno', 1);
        RAISE EXCEPTION 'Se aceptó un tramo conectado consigo mismo (RR-103)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO conecta VALUES ('Test VT', 'Municipio A', 'Avenida Uno', 1,
                                    'Test VT', 'Municipio A', 'Avenida Uno', 9);
        RAISE EXCEPTION 'Se aceptó una conexión con un tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    -- ON UPDATE CASCADE: renombrar la vía llega a sus tramos, modos y conexiones.
    UPDATE via SET nombre_via = 'Avenida Uno corregida'
        WHERE nombre_estado = 'Test VT' AND nombre_municipio = 'Municipio A' AND nombre_via = 'Avenida Uno';
    IF (SELECT count(*) FROM tramo WHERE nombre_via = 'Avenida Uno corregida') <> 2
       OR (SELECT count(*) FROM via_modo WHERE nombre_via = 'Avenida Uno corregida') <> 4
       OR NOT EXISTS (SELECT 1 FROM conecta WHERE via_origen = 'Avenida Uno corregida'
                                             AND via_destino = 'Avenida Uno corregida') THEN
        RAISE EXCEPTION 'El cambio de nombre de la vía no se propagó a tramos, modos o conexiones';
    END IF;

    -- HU-35.4, criterio 1: eliminar un tramo elimina sus conexiones.
    DELETE FROM tramo WHERE nombre_municipio = 'Municipio B' AND nombre_via = 'Avenida Uno' AND numero_tramo = 1;
    IF EXISTS (SELECT 1 FROM conecta WHERE municipio_destino = 'Municipio B') THEN
        RAISE EXCEPTION 'Eliminar un tramo no eliminó sus conexiones';
    END IF;

    -- HU-15.4, criterio 1: eliminar una vía elimina sus tramos, modos y conexiones.
    DELETE FROM via WHERE nombre_municipio = 'Municipio A' AND nombre_via = 'Avenida Uno corregida';
    IF EXISTS (SELECT 1 FROM tramo WHERE nombre_via = 'Avenida Uno corregida')
       OR EXISTS (SELECT 1 FROM via_modo WHERE nombre_via = 'Avenida Uno corregida')
       OR EXISTS (SELECT 1 FROM conecta WHERE via_origen = 'Avenida Uno corregida') THEN
        RAISE EXCEPTION 'Eliminar una vía no eliminó sus tramos, modos o conexiones';
    END IF;

    -- Un municipio con vías no se elimina (ON DELETE RESTRICT).
    -- PostgreSQL 18 lo reporta como restrict_violation; las versiones anteriores, como foreign_key_violation.
    BEGIN
        DELETE FROM municipio WHERE nombre_estado = 'Test VT' AND nombre_municipio = 'Municipio B';
        RAISE EXCEPTION 'Se eliminó un municipio con vías';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
END
$$;

ROLLBACK;
\echo 'OK: movilidad-vias-y-tramos (estructuras y claves)'

-- RR-29 y RR-30 (sección 8 de la spec): se verifican al confirmar la transacción.
-- La prueba termina en ROLLBACK, así que adelanta esa verificación con
-- SET CONSTRAINTS ALL IMMEDIATE, que ejecuta los triggers diferidos pendientes.
-- Cada rechazo se comprueba por su SQLSTATE (check_violation) y por la RR del mensaje.

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    INSERT INTO estado VALUES ('Test RR');
    INSERT INTO municipio VALUES ('Test RR', 'Municipio A'), ('Test RR', 'Municipio B');

    -- HU-15.1: la vía, sus modos y sus tramos se registran en la misma transacción.
    -- La vía se inserta antes que sus tramos y modos, y no hay error hasta confirmar.
    INSERT INTO via VALUES ('Test RR', 'Municipio A', 'Calle Uno', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test RR', 'Municipio A', 'Calle Uno', 'a pie');
    INSERT INTO tramo VALUES ('Test RR', 'Municipio A', 'Calle Uno', 1, false, false),
                             ('Test RR', 'Municipio A', 'Calle Uno', 2, false, true);
    INSERT INTO via VALUES ('Test RR', 'Municipio A', 'Calle Dos', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test RR', 'Municipio A', 'Calle Dos', 'a pie'),
                                ('Test RR', 'Municipio A', 'Calle Dos', 'bicicleta');
    INSERT INTO tramo VALUES ('Test RR', 'Municipio A', 'Calle Dos', 1, false, false);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-29: una vía sin tramos se rechaza.
    BEGIN
        INSERT INTO via VALUES ('Test RR', 'Municipio A', 'Sin Tramo', 'calle', 'asfalto', 'habilitada');
        INSERT INTO via_modo VALUES ('Test RR', 'Municipio A', 'Sin Tramo', 'a pie');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una vía sin tramos (RR-29)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-29%' THEN RAISE; END IF;
    END;

    -- RR-29: no se elimina el último tramo de una vía.
    BEGIN
        DELETE FROM tramo WHERE nombre_via = 'Calle Dos' AND numero_tramo = 1;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se eliminó el último tramo de una vía (RR-29)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-29%' THEN RAISE; END IF;
    END;

    -- RR-29: pasar el único tramo a otra vía deja la primera sin tramos.
    BEGIN
        UPDATE tramo SET nombre_via = 'Calle Uno', numero_tramo = 3
            WHERE nombre_via = 'Calle Dos' AND numero_tramo = 1;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se dejó una vía sin tramos al mover su tramo (RR-29)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-29%' THEN RAISE; END IF;
    END;

    -- Eliminar un tramo cuando quedan otros sí se acepta.
    DELETE FROM tramo WHERE nombre_via = 'Calle Uno' AND numero_tramo = 2;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-30: una vía sin modos se rechaza.
    BEGIN
        INSERT INTO via VALUES ('Test RR', 'Municipio A', 'Sin Modo', 'calle', 'asfalto', 'habilitada');
        INSERT INTO tramo VALUES ('Test RR', 'Municipio A', 'Sin Modo', 1, false, false);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una vía sin modos (RR-30)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-30%' THEN RAISE; END IF;
    END;

    -- RR-30: no se quita el último modo de una vía.
    BEGIN
        DELETE FROM via_modo WHERE nombre_via = 'Calle Uno';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitó el último modo de una vía (RR-30)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-30%' THEN RAISE; END IF;
    END;

    -- RR-30: pasar el único modo a otra vía deja la primera sin modos.
    BEGIN
        UPDATE via_modo SET nombre_via = 'Calle Dos', modo = 'vehículo adaptado'
            WHERE nombre_via = 'Calle Uno';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se dejó una vía sin modos al mover su modo (RR-30)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-30%' THEN RAISE; END IF;
    END;

    -- Quitar un modo cuando quedan otros, o cambiar el único por otro, sí se acepta.
    DELETE FROM via_modo WHERE nombre_via = 'Calle Dos' AND modo = 'bicicleta';
    UPDATE via_modo SET modo = 'bicicleta' WHERE nombre_via = 'Calle Uno';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- Renombrar la vía o cambiarla de municipio lleva consigo sus tramos y modos
    -- (ON UPDATE CASCADE), así que se acepta.
    UPDATE via SET nombre_via = 'Calle Uno corregida' WHERE nombre_via = 'Calle Uno';
    UPDATE via SET nombre_municipio = 'Municipio B' WHERE nombre_via = 'Calle Uno corregida';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- HU-15.4, criterio 1: eliminar la vía elimina sus tramos y modos, y se acepta.
    DELETE FROM via WHERE nombre_via = 'Calle Dos';
    SET CONSTRAINTS ALL IMMEDIATE;
END
$$;

ROLLBACK;
\echo 'OK: movilidad-vias-y-tramos (RR-29 y RR-30)'


-- HU-35.4, criterio 2, y HU-15.4, criterio 1: un tramo con incidencias o hitos no se
-- elimina, ni la vía que lo contiene. Lo cumplen fk_afecta_tramo_tramo y
-- fk_se_ubica_en_tramo con ON DELETE RESTRICT (sección 8 de la spec); la prueba
-- comprueba que el rechazo viene de esa clave y no de otra. Las reglas diferidas de la
-- incidencia (quién la generó, RR-5; secuencia de tramos, RR-84) son de Javier y no se
-- verifican aquí: la transacción termina en ROLLBACK sin adelantarlas, así la prueba no
-- depende de las cuentas de los actores.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

\ir fixtures/hitos-prueba.sql

DO $$
DECLARE
    v_reporte integer;
    v_clave text;
BEGIN
    INSERT INTO estado VALUES ('Test VB');
    INSERT INTO municipio VALUES ('Test VB', 'Municipio A');
    -- Dos tramos por vía: así ninguna eliminación deja una vía sin tramos (RR-29).
    INSERT INTO via VALUES ('Test VB', 'Municipio A', 'Calle Incidencia', 'calle', 'asfalto', 'habilitada'),
                           ('Test VB', 'Municipio A', 'Calle Hito', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test VB', 'Municipio A', 'Calle Incidencia', 'a pie'),
                                ('Test VB', 'Municipio A', 'Calle Hito', 'a pie');
    INSERT INTO tramo VALUES ('Test VB', 'Municipio A', 'Calle Incidencia', 1, false, false),
                             ('Test VB', 'Municipio A', 'Calle Incidencia', 2, false, false),
                             ('Test VB', 'Municipio A', 'Calle Hito', 1, false, false),
                             ('Test VB', 'Municipio A', 'Calle Hito', 2, false, false);

    -- Una incidencia sobre el tramo 1 de Calle Incidencia.
    INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-20 09:00', 'medio', 'Hundimiento de la calzada', 'activa', '2026-12-20')
        RETURNING numero_reporte INTO v_reporte;
    INSERT INTO afecta_tramo VALUES (v_reporte, 'Test VB', 'Municipio A', 'Calle Incidencia', 1);

    -- Un hito ubicado sobre el tramo 1 de Calle Hito.
    PERFORM pg_temp.crear_hitos('Test VB', 'Municipio A', 'Parroquia A', 'Plaza VB');
    INSERT INTO se_ubica_en VALUES ('Test VB', 'Municipio A', 'Parroquia A', 'Plaza VB',
                                    'Test VB', 'Municipio A', 'Calle Hito', 1);

    -- HU-35.4, criterio 2: el tramo con una incidencia no se elimina.
    -- PostgreSQL 18 lo reporta como restrict_violation; las versiones anteriores, como foreign_key_violation.
    BEGIN
        DELETE FROM tramo WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Incidencia' AND numero_tramo = 1;
        RAISE EXCEPTION 'Se eliminó un tramo con incidencias (HU-35.4)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        IF v_clave <> 'fk_afecta_tramo_tramo' THEN
            RAISE EXCEPTION 'El tramo con incidencias se rechazó por % y no por fk_afecta_tramo_tramo', v_clave;
        END IF;
    END;

    -- HU-35.4, criterio 2: el tramo con un hito no se elimina.
    BEGIN
        DELETE FROM tramo WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Hito' AND numero_tramo = 1;
        RAISE EXCEPTION 'Se eliminó un tramo con hitos (HU-35.4)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        IF v_clave <> 'fk_se_ubica_en_tramo' THEN
            RAISE EXCEPTION 'El tramo con hitos se rechazó por % y no por fk_se_ubica_en_tramo', v_clave;
        END IF;
    END;

    -- HU-15.4, criterio 1: la vía no se elimina si alguno de sus tramos tiene incidencias.
    BEGIN
        DELETE FROM via WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Incidencia';
        RAISE EXCEPTION 'Se eliminó una vía con un tramo con incidencias (HU-15.4)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        IF v_clave <> 'fk_afecta_tramo_tramo' THEN
            RAISE EXCEPTION 'La vía con incidencias se rechazó por % y no por fk_afecta_tramo_tramo', v_clave;
        END IF;
    END;

    -- HU-15.4, criterio 1: la vía no se elimina si alguno de sus tramos tiene hitos.
    BEGIN
        DELETE FROM via WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Hito';
        RAISE EXCEPTION 'Se eliminó una vía con un tramo con hitos (HU-15.4)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        IF v_clave <> 'fk_se_ubica_en_tramo' THEN
            RAISE EXCEPTION 'La vía con hitos se rechazó por % y no por fk_se_ubica_en_tramo', v_clave;
        END IF;
    END;

    -- Los rechazos no borraron nada: los cuatro tramos siguen.
    IF (SELECT count(*) FROM tramo WHERE nombre_estado = 'Test VB') <> 4 THEN
        RAISE EXCEPTION 'Un rechazo de eliminación dejó tramos borrados';
    END IF;

    -- HU-35.4, criterio 1: el otro tramo de la misma vía, sin incidencias ni hitos, sí se elimina.
    DELETE FROM tramo WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Incidencia' AND numero_tramo = 2;
    IF EXISTS (SELECT 1 FROM tramo WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Incidencia' AND numero_tramo = 2) THEN
        RAISE EXCEPTION 'No se eliminó un tramo sin incidencias, paradas ni hitos';
    END IF;

    -- HU-15.4, criterio 1: sin el hito en su tramo, la vía se elimina con sus tramos.
    DELETE FROM se_ubica_en WHERE estado_hito = 'Test VB' AND nombre_hito = 'Plaza VB';
    DELETE FROM via WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Hito';
    IF EXISTS (SELECT 1 FROM tramo WHERE nombre_estado = 'Test VB' AND nombre_via = 'Calle Hito') THEN
        RAISE EXCEPTION 'Quitar el hito no permitió eliminar la vía con sus tramos';
    END IF;
END
$$;

ROLLBACK;
\echo 'OK: movilidad-vias-y-tramos (incidencias e hitos bloquean, HU-15.4 y HU-35.4)'
