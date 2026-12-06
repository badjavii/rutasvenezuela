-- ============================================================
/**
 * @file database/tests/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Integridad de los eventos vinculados con hitos.
 * @spec SDD-TP-05
 * @test Integridad de los eventos vinculados con hitos.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las asociaciones y operaciones válidas cumplen las restricciones declaradas.
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- HU de eventos: identidad compuesta, dependencia del hito y eliminación independiente.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    INSERT INTO estado VALUES ('Eventos');
    INSERT INTO municipio VALUES ('Eventos', 'A');
    INSERT INTO parroquia VALUES ('Eventos', 'A', 'P');
    INSERT INTO hito VALUES ('Eventos', 'A', 'P', 'Museo', 'Prueba', true, 'disponible', NULL),
                            ('Eventos', 'A', 'P', 'Plaza', 'Prueba', true, 'disponible', NULL);
    INSERT INTO categoria VALUES ('Eventos prueba');
    INSERT INTO clasifica VALUES ('Eventos', 'A', 'P', 'Museo', 'Eventos prueba'),
                                 ('Eventos', 'A', 'P', 'Plaza', 'Eventos prueba');
    INSERT INTO ubicacion_geografica VALUES (10, -66, 100);
    INSERT INTO registra VALUES ('Eventos', 'A', 'P', 'Museo', 10, -66, 100),
                                ('Eventos', 'A', 'P', 'Plaza', 10, -66, 100);
    INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Museo', 'Festival', DATE '2026-12-01'),
                              ('Eventos', 'A', 'P', 'Museo', 'Festival', DATE '2026-12-02'),
                              ('Eventos', 'A', 'P', 'Plaza', 'Festival', DATE '2026-12-01');
    BEGIN
        INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Museo', 'Festival', DATE '2026-12-01');
        RAISE EXCEPTION 'Se aceptó evento repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Otro', 'Festival', DATE '2026-12-01');
        RAISE EXCEPTION 'Se aceptó evento sin hito existente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Museo', 'Otro', NULL);
        RAISE EXCEPTION 'Se aceptó evento sin fecha';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
    BEGIN
        UPDATE evento SET fecha_inicio = DATE '2026-12-02' WHERE nombre_estado = 'Eventos'
          AND nombre_hito = 'Museo' AND fecha_inicio = DATE '2026-12-01';
        RAISE EXCEPTION 'Se aceptó colisión al modificar evento';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    UPDATE evento SET nombre_evento = 'Feria', fecha_inicio = DATE '2026-12-03'
        WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo' AND fecha_inicio = DATE '2026-12-01';
    UPDATE hito SET nombre_hito = 'Museo nuevo' WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo';
    IF NOT EXISTS (SELECT 1 FROM evento WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo'
                   AND nombre_evento = 'Feria' AND fecha_inicio = DATE '2026-12-03') THEN
        RAISE EXCEPTION 'No se propagó la modificación del hito';
    END IF;
    BEGIN
        DELETE FROM hito WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo';
        RAISE EXCEPTION 'Se eliminó un hito con dependientes';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    DELETE FROM evento WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo';
    IF NOT EXISTS (SELECT 1 FROM hito WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo') THEN
        RAISE EXCEPTION 'Eliminar evento alteró el hito';
    END IF;
    SET CONSTRAINTS ALL IMMEDIATE;
END
$$;
ROLLBACK;
\echo 'OK: patrimonio-eventos (estructuras)'
