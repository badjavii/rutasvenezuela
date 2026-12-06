-- ============================================================
/**
 * @file database/tests/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Integridad de hitos, categorías, ubicaciones y horarios.
 * @spec SDD-TP-06
 * @test Integridad de hitos, categorías, ubicaciones y horarios.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Se aceptan los casos válidos y se rechazan las infracciones comprobadas.
 * @restriction RR-1, RR-74, RR-78, RR-76, RR-13, RR-14, RR-75, RR-77, RR-79
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Patrimonio: pruebas estructurales RR-1, 2, 74, 76, 78.
-- Las reglas de participación total, solapamiento y competencia territorial
-- se añaden en una iteración posterior con triggers y pruebas propias.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    INSERT INTO estado VALUES ('Patrimonio A');
    INSERT INTO municipio VALUES ('Patrimonio A', 'Municipio A');
    INSERT INTO parroquia VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A');
    INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Museo de prueba', true, 'disponible', NULL);
    INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Plaza', 'Plaza de prueba', true, 'en restauración', NULL);
    INSERT INTO categoria VALUES ('Museos'), ('Historia');
    INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Museos');
    INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Historia');
    INSERT INTO ubicacion_geografica VALUES (10.5, -66.9, 900);
    INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 10.5, -66.9, 900);
    INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Plaza', 10.5, -66.9, 900);
    INSERT INTO horario VALUES ('miércoles', '08:00', '12:00'), ('miércoles', '12:00', '16:00');
    UPDATE hito SET libre_acceso = false WHERE nombre_hito = 'Museo' AND nombre_estado = 'Patrimonio A';
    INSERT INTO abre VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'miércoles', '08:00', '12:00');
    INSERT INTO abre VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'miércoles', '12:00', '16:00');

    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Duplicado', true, 'disponible', NULL);
        RAISE EXCEPTION 'Se aceptó hito duplicado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Otro', 'Inválido', true, 'desconocido', NULL);
        RAISE EXCEPTION 'Se aceptó estado operativo fuera de RR-74';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Inexistente', 'Otro', 'Inválido', true, 'disponible', NULL);
        RAISE EXCEPTION 'Se aceptó parroquia inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO ubicacion_geografica VALUES (90.000001, 0, 0);
        RAISE EXCEPTION 'Se aceptó latitud fuera de RR-78';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO ubicacion_geografica VALUES (0, -180.000001, 0);
        RAISE EXCEPTION 'Se aceptó longitud fuera de RR-78';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO ubicacion_geografica VALUES (90, 180, 0), (-90, -180, 0);
    BEGIN
        INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 90, 180, 0);
        RAISE EXCEPTION 'Se aceptó segunda ubicación para el hito';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO horario VALUES ('feriado', '08:00', '12:00');
        RAISE EXCEPTION 'Se aceptó día fuera de RR-76';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO horario VALUES ('lunes', '12:00', '12:00');
        RAISE EXCEPTION 'Se aceptó cierre igual a apertura';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Inexistente');
        RAISE EXCEPTION 'Se aceptó categoría inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO se_ubica_en VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Patrimonio A', 'Municipio A', 'Inexistente', 1);
        RAISE EXCEPTION 'Se aceptó tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    UPDATE parroquia SET nombre_parroquia = 'Parroquia B' WHERE nombre_estado = 'Patrimonio A';
    IF NOT EXISTS (SELECT 1 FROM registra WHERE nombre_estado = 'Patrimonio A' AND nombre_parroquia = 'Parroquia B' AND nombre_hito = 'Museo') THEN
        RAISE EXCEPTION 'No se propagó el cambio de parroquia';
    END IF;
    BEGIN
        DELETE FROM parroquia WHERE nombre_estado = 'Patrimonio A';
        RAISE EXCEPTION 'Se eliminó parroquia con hitos';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
END
$$;
ROLLBACK;
\echo 'OK: patrimonio-hitos (estructuras)'

-- Reglas interrelacionales: los datos se cargan juntos y se valida al confirmar.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    INSERT INTO estado VALUES ('Reglas H');
    INSERT INTO municipio VALUES ('Reglas H', 'A'), ('Reglas H', 'B');
    INSERT INTO parroquia VALUES ('Reglas H', 'A', 'P');
    INSERT INTO categoria VALUES ('Cat 1'), ('Cat 2');
    INSERT INTO ubicacion_geografica VALUES (10, -66, 100);
    INSERT INTO horario VALUES ('lunes', '08:00', '12:00'), ('lunes', '12:00', '16:00'), ('lunes', '11:00', '13:00');
    INSERT INTO via VALUES ('Reglas H', 'A', 'Via A', 'calle', 'asfalto', 'habilitada'),
                           ('Reglas H', 'B', 'Via B', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Reglas H', 'A', 'Via A', 'a pie'), ('Reglas H', 'B', 'Via B', 'a pie');
    INSERT INTO tramo VALUES ('Reglas H', 'A', 'Via A', 1, false, false),
                             ('Reglas H', 'B', 'Via B', 1, false, false);

    INSERT INTO hito VALUES ('Reglas H', 'A', 'P', 'Museo', 'Prueba', false, 'disponible', NULL);
    INSERT INTO clasifica VALUES ('Reglas H', 'A', 'P', 'Museo', 'Cat 1'), ('Reglas H', 'A', 'P', 'Museo', 'Cat 2');
    INSERT INTO registra VALUES ('Reglas H', 'A', 'P', 'Museo', 10, -66, 100);
    INSERT INTO abre VALUES ('Reglas H', 'A', 'P', 'Museo', 'lunes', '08:00', '12:00'),
                            ('Reglas H', 'A', 'P', 'Museo', 'lunes', '12:00', '16:00');
    INSERT INTO se_ubica_en VALUES ('Reglas H', 'A', 'P', 'Museo', 'Reglas H', 'A', 'Via A', 1);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-13: no se permite crear un hito sin categoría.
    BEGIN
        INSERT INTO hito VALUES ('Reglas H', 'A', 'P', 'Sin cat', 'Prueba', true, 'disponible', NULL);
        INSERT INTO registra VALUES ('Reglas H', 'A', 'P', 'Sin cat', 10, -66, 100);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-13 no impidió hito sin categoría';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;
    -- RR-13: quitar todas las categorías se rechaza.
    BEGIN
        DELETE FROM clasifica WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-13 no impidió quitar todas las categorías';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;
    -- RR-14: quitar la ubicación obligatoria se rechaza.
    BEGIN
        DELETE FROM registra WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-14 no impidió quitar ubicación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-14:%' THEN RAISE; END IF;
    END;
    -- RR-75: hito no libre sin horarios.
    BEGIN
        DELETE FROM abre WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-75 aceptó hito restringido sin horario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-75:%' THEN RAISE; END IF;
    END;
    -- RR-75: hito libre no debe conservar horarios.
    BEGIN
        UPDATE hito SET libre_acceso = true WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-75 aceptó hito libre con horario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-75:%' THEN RAISE; END IF;
    END;
    -- RR-77: intervalos contiguos válidos, intervalos cruzados no.
    BEGIN
        INSERT INTO abre VALUES ('Reglas H', 'A', 'P', 'Museo', 'lunes', '11:00', '13:00');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-77 aceptó solapamiento';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-77:%' THEN RAISE; END IF;
    END;
    -- RR-79: no puede ubicarse en un tramo de otro municipio.
    BEGIN
        UPDATE se_ubica_en SET municipio_tramo = 'B', nombre_via = 'Via B'
            WHERE estado_hito = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-79 aceptó municipio distinto';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-79:%' THEN RAISE; END IF;
    END;
    -- La cascada cambia hito y tramo por caminos diferentes; el resultado final es válido.
    UPDATE municipio SET nombre_municipio = 'A renombrado' WHERE nombre_estado = 'Reglas H' AND nombre_municipio = 'A';
    SET CONSTRAINTS ALL IMMEDIATE;
    IF NOT EXISTS (SELECT 1 FROM se_ubica_en WHERE estado_hito = 'Reglas H'
                   AND municipio_hito = 'A renombrado' AND municipio_tramo = 'A renombrado') THEN
        RAISE EXCEPTION 'No se propagó municipio a ambos lados de SE_UBICA_EN';
    END IF;
    SET CONSTRAINTS ALL DEFERRED;
    -- Hito libre sin horario y sin tramo, con categoría y ubicación, válido.
    UPDATE hito SET libre_acceso = true WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
    DELETE FROM abre WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
    DELETE FROM se_ubica_en WHERE estado_hito = 'Reglas H' AND nombre_hito = 'Museo';
    DELETE FROM clasifica WHERE nombre_estado = 'Reglas H' AND denominacion = 'Cat 2';
    SET CONSTRAINTS ALL IMMEDIATE;
END
$$;
ROLLBACK;
\echo 'OK: patrimonio-hitos (reglas interrelacionales)'
