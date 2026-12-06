-- ============================================================
/**
 * @file database/tests/rutas-recorridos.sql
 * @brief Integridad relacional y temporal de recorridos.
 * @spec SDD-MR-05
 * @test Integridad relacional y temporal de recorridos.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Los casos de participación, pasos, estados y permisos satisfacen las
 * comprobaciones.
 * @fixture fixtures/visitantes-prueba.sql, fixtures/hitos-prueba.sql
 * @restriction RR-113, RR-27, RR-28, RR-44, RR-45, RR-112, RR-115, RR-114
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Pruebas de rutas-recorridos.
-- Primera transacción: tablas, claves, CHECK de RR-113, NOT NULL de RR-27 y RR-28,
-- y acciones referenciales.
-- Segunda transacción: RR-44, RR-45, RR-112 y RR-115 (al confirmar) y RR-114 (al
-- escribir el paso o terminar). Según la sección 8 de la spec, se verifican cuando
-- se escribe el recorrido (iniciarlo, registrar un paso, terminarlo), no cuando la
-- ruta cambia después ni cuando un renombre llega por ON UPDATE CASCADE.
-- realiza → visitante (actores-identidades) se prueba con los visitantes de
-- tests/fixtures/visitantes-prueba.sql, y transita → hito (patrimonio-hitos), con los
-- de tests/fixtures/hitos-prueba.sql. La clave desde respaldada_por se prueba en
-- su capacidad.

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
\ir fixtures/visitantes-prueba.sql
\ir fixtures/hitos-prueba.sql

DO $$
DECLARE
    v_id integer;
    v_otro integer;
BEGIN
    INSERT INTO estado VALUES ('Test RC');
    INSERT INTO municipio VALUES ('Test RC', 'Municipio A');
    PERFORM pg_temp.crear_hitos('Test RC', 'Municipio A', 'Parroquia A', 'Hito 1', 'Hito 2');
    INSERT INTO ruta_turistica VALUES ('Test RC', 'Municipio A', 'Ruta', 60, '08:00', 'baja');
    INSERT INTO ruta_fija VALUES ('Test RC', 'Municipio A', 'Ruta');
    INSERT INTO conforma VALUES ('Test RC', 'Municipio A', 'Ruta', 'Test RC', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                ('Test RC', 'Municipio A', 'Ruta', 'Test RC', 'Municipio A', 'Parroquia A', 'Hito 2', 2);

    -- HU-21, criterio 1: el recorrido nuevo recibe su identificador del gestor.
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_id;
    INSERT INTO realiza VALUES (v_id, 'V-1');
    INSERT INTO sobre VALUES (v_id, 'Test RC', 'Municipio A', 'Ruta');
    BEGIN
        INSERT INTO recorrido (id_recorrido, fecha_hora_inicio) VALUES (999999, '2026-11-28 08:00');
        RAISE EXCEPTION 'Se aceptó un identificador de recorrido escrito a mano';
    EXCEPTION WHEN generated_always THEN NULL;
    END;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio) VALUES (NULL);
        RAISE EXCEPTION 'Se aceptó un recorrido sin inicio';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    -- HU-21, criterio 5: repetir la ruta crea otro recorrido.
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-29 08:00') RETURNING id_recorrido INTO v_otro;
    INSERT INTO realiza VALUES (v_otro, 'V-1');
    INSERT INTO sobre VALUES (v_otro, 'Test RC', 'Municipio A', 'Ruta');

    -- RR-113 (HU-21, criterio 4): terminado tiene fin posterior al inicio y estado.
    UPDATE recorrido SET fecha_hora_fin = '2026-11-28 10:00', estado_recorrido = 'completado'
        WHERE id_recorrido = v_id;
    UPDATE recorrido SET fecha_hora_fin = '2026-11-29 09:00', estado_recorrido = 'abandonado'
        WHERE id_recorrido = v_otro;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin) VALUES ('2026-11-28 08:00', '2026-11-28 09:00');
        RAISE EXCEPTION 'Se aceptó un recorrido con fin y sin estado (RR-113)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio, estado_recorrido) VALUES ('2026-11-28 08:00', 'abandonado');
        RAISE EXCEPTION 'Se aceptó un recorrido con estado y sin fin (RR-113)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES ('2026-11-28 08:00', '2026-11-28 09:00', 'pausado');
        RAISE EXCEPTION 'Se aceptó un estado de recorrido fuera de RR-113';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES ('2026-11-28 08:00', '2026-11-28 08:00', 'completado');
        RAISE EXCEPTION 'Se aceptó un fin igual al inicio (RR-113)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    -- RR-27 y RR-28: el visitante y la ruta del recorrido no faltan, y son uno.
    BEGIN
        INSERT INTO realiza VALUES (v_id, NULL);
        RAISE EXCEPTION 'Se aceptó un recorrido sin visitante (RR-27)';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO realiza VALUES (v_id, 'V-2');
        RAISE EXCEPTION 'Se aceptó un segundo visitante para el mismo recorrido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO sobre VALUES (v_id, 'Test RC', 'Municipio A', NULL);
        RAISE EXCEPTION 'Se aceptó un recorrido sin ruta (RR-28)';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO sobre VALUES (v_id, 'Test RC', 'Municipio A', 'Ruta');
        RAISE EXCEPTION 'Se aceptó una segunda ruta para el mismo recorrido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-30 08:00') RETURNING id_recorrido INTO v_otro;
        INSERT INTO sobre VALUES (v_otro, 'Test RC', 'Municipio A', 'No existe');
        RAISE EXCEPTION 'Se aceptó un recorrido sobre una ruta inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO realiza VALUES (999999, 'V-1');
        RAISE EXCEPTION 'Se aceptó el visitante de un recorrido inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    -- El recorrido lo hace un visitante registrado.
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-30 08:00') RETURNING id_recorrido INTO v_otro;
        INSERT INTO realiza VALUES (v_otro, 'V-9');
        RAISE EXCEPTION 'Se aceptó un recorrido de un visitante no registrado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    -- Eliminar visitante, criterio 2: un visitante con recorridos no se elimina.
    -- Antes se quita su cuenta, como lo hará la rutina de eliminar.
    BEGIN
        DELETE FROM cuenta_visitante WHERE cedula_pasaporte = 'V-1';
        DELETE FROM visitante WHERE cedula_pasaporte = 'V-1';
        RAISE EXCEPTION 'Se eliminó un visitante con recorridos';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    -- Cambiar la cédula del visitante llega a sus recorridos.
    UPDATE visitante SET cedula_pasaporte = 'V-1B' WHERE cedula_pasaporte = 'V-1';
    IF (SELECT count(*) FROM realiza WHERE cedula_pasaporte = 'V-1B') <> 2 THEN
        RAISE EXCEPTION 'El cambio de cédula no llegó a los recorridos del visitante';
    END IF;
    UPDATE visitante SET cedula_pasaporte = 'V-1' WHERE cedula_pasaporte = 'V-1B';

    -- HU-21, criterio 3: los pasos por los hitos, cada uno con su fecha y hora.
    INSERT INTO transita VALUES (v_id, 'Test RC', 'Municipio A', 'Parroquia A', 'Hito 1', '2026-11-28 08:30');
    -- El paso es por un hito registrado.
    BEGIN
        INSERT INTO transita VALUES (v_id, 'Test RC', 'Municipio A', 'Parroquia A', 'No existe', '2026-11-28 08:35');
        RAISE EXCEPTION 'Se aceptó un paso por un hito inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    -- Modificar hito (HU-10.3): renombrar el hito llega a sus pasos (y a la ruta).
    UPDATE hito SET nombre_hito = 'Hito 1 corregido' WHERE nombre_estado = 'Test RC' AND nombre_hito = 'Hito 1';
    IF NOT EXISTS (SELECT 1 FROM transita WHERE id_recorrido = v_id AND nombre_hito = 'Hito 1 corregido') THEN
        RAISE EXCEPTION 'El cambio de nombre del hito no llegó a los pasos del recorrido';
    END IF;
    UPDATE hito SET nombre_hito = 'Hito 1' WHERE nombre_estado = 'Test RC' AND nombre_hito = 'Hito 1 corregido';
    -- Eliminar hito, criterio 1: un hito que ya no está en ninguna ruta se elimina
    -- aunque tenga pasos registrados (la HU no lista los recorridos entre lo que lo
    -- impide), y sus pasos se eliminan con él. Antes se quitan su categoría y su
    -- ubicación, como lo hará la rutina de eliminar.
    PERFORM pg_temp.crear_hitos('Test RC', 'Municipio A', 'Parroquia A', 'Hito retirado');
    INSERT INTO conforma VALUES ('Test RC', 'Municipio A', 'Ruta', 'Test RC', 'Municipio A', 'Parroquia A', 'Hito retirado', 3);
    INSERT INTO transita VALUES (v_id, 'Test RC', 'Municipio A', 'Parroquia A', 'Hito retirado', '2026-11-28 08:32');
    DELETE FROM conforma WHERE estado_hito = 'Test RC' AND nombre_hito = 'Hito retirado';
    DELETE FROM clasifica WHERE nombre_estado = 'Test RC' AND nombre_hito = 'Hito retirado';
    DELETE FROM registra WHERE nombre_estado = 'Test RC' AND nombre_hito = 'Hito retirado';
    DELETE FROM hito WHERE nombre_estado = 'Test RC' AND nombre_hito = 'Hito retirado';
    IF EXISTS (SELECT 1 FROM transita WHERE nombre_hito = 'Hito retirado') THEN
        RAISE EXCEPTION 'Eliminar un hito no eliminó sus pasos';
    END IF;
    BEGIN
        INSERT INTO transita VALUES (v_id, 'Test RC', 'Municipio A', 'Parroquia A', 'Hito 1', '2026-11-28 08:40');
        RAISE EXCEPTION 'Se aceptó el mismo hito dos veces en un recorrido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO transita VALUES (v_id, 'Test RC', 'Municipio A', 'Parroquia A', 'Hito 2', NULL);
        RAISE EXCEPTION 'Se aceptó un paso sin fecha y hora';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    -- HU-17.4, criterio 2: una ruta con recorridos no se elimina (historial).
    -- PostgreSQL 18 lo reporta como restrict_violation; las versiones anteriores, como foreign_key_violation.
    BEGIN
        DELETE FROM ruta_turistica WHERE nombre_estado = 'Test RC' AND nombre_ruta = 'Ruta';
        RAISE EXCEPTION 'Se eliminó una ruta con recorridos';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    -- HU-21, criterio 6: el recorrido tampoco se elimina mientras tenga sus datos.
    BEGIN
        DELETE FROM recorrido WHERE id_recorrido = v_id;
        RAISE EXCEPTION 'Se eliminó un recorrido del historial';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    -- Renombrar la ruta llega a sus recorridos (ON UPDATE CASCADE).
    UPDATE ruta_turistica SET nombre_ruta = 'Ruta corregida' WHERE nombre_estado = 'Test RC';
    IF (SELECT count(*) FROM sobre WHERE nombre_ruta = 'Ruta corregida') <> 2 THEN
        RAISE EXCEPTION 'El cambio de nombre de la ruta no llegó a sus recorridos';
    END IF;
END
$$;

ROLLBACK;
\echo 'OK: rutas-recorridos (estructuras y claves)'

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
\ir fixtures/visitantes-prueba.sql
\ir fixtures/hitos-prueba.sql

DO $$
DECLARE
    v_fija integer;
    v_publica integer;
    v_propia integer;
    v_ajena integer;
BEGIN
    INSERT INTO estado VALUES ('Test RD');
    INSERT INTO municipio VALUES ('Test RD', 'Municipio A');
    PERFORM pg_temp.crear_hitos('Test RD', 'Municipio A', 'Parroquia A', 'Hito 1', 'Hito 2', 'Hito 5', 'Hito 9');
    INSERT INTO ruta_turistica VALUES ('Test RD', 'Municipio A', 'Fija', 60, '08:00', 'baja'),
                                      ('Test RD', 'Municipio A', 'Privada', NULL, NULL, NULL),
                                      ('Test RD', 'Municipio A', 'Pública', NULL, NULL, NULL);
    INSERT INTO ruta_fija VALUES ('Test RD', 'Municipio A', 'Fija');
    INSERT INTO ruta_dinamica VALUES ('Test RD', 'Municipio A', 'Privada', 'privada', 'a pie'),
                                     ('Test RD', 'Municipio A', 'Pública', 'pública', 'a pie');
    INSERT INTO crea VALUES ('Test RD', 'Municipio A', 'Privada', 'V-1'),
                            ('Test RD', 'Municipio A', 'Pública', 'V-1');
    INSERT INTO conforma
        SELECT 'Test RD', 'Municipio A', r, 'Test RD', 'Municipio A', 'Parroquia A', h, o
        FROM unnest(ARRAY['Fija', 'Privada', 'Pública']) AS r,
             (VALUES ('Hito 1', 1), ('Hito 2', 2)) AS s(h, o);

    -- HU-21, criterios 1 y 2: rutas fijas, dinámicas públicas y las propias del visitante.
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_fija;
    INSERT INTO realiza VALUES (v_fija, 'V-2');
    INSERT INTO sobre VALUES (v_fija, 'Test RD', 'Municipio A', 'Fija');
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_publica;
    INSERT INTO sobre VALUES (v_publica, 'Test RD', 'Municipio A', 'Pública');
    INSERT INTO realiza VALUES (v_publica, 'V-2');
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_propia;
    INSERT INTO realiza VALUES (v_propia, 'V-1');
    INSERT INTO sobre VALUES (v_propia, 'Test RD', 'Municipio A', 'Privada');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-112: la ruta dinámica privada de otro visitante no se recorre.
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_ajena;
        INSERT INTO realiza VALUES (v_ajena, 'V-2');
        INSERT INTO sobre VALUES (v_ajena, 'Test RD', 'Municipio A', 'Privada');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó recorrer la ruta privada de otro visitante (RR-112)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-112%' THEN RAISE; END IF;
    END;

    -- RR-112: reemplazar el visitante o la ruta (eliminar e insertar) es volver a
    -- escribir el recorrido, y también se revisa.
    BEGIN
        DELETE FROM realiza WHERE id_recorrido = v_propia;
        INSERT INTO realiza VALUES (v_propia, 'V-2');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó dar a otro visitante un recorrido de ruta privada (RR-112)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-112%' THEN RAISE; END IF;
    END;
    BEGIN
        DELETE FROM sobre WHERE id_recorrido = v_fija;
        INSERT INTO sobre VALUES (v_fija, 'Test RD', 'Municipio A', 'Privada');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó pasar un recorrido a la ruta privada de otro (RR-112)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-112%' THEN RAISE; END IF;
    END;

    -- RR-44 y RR-45: el recorrido tiene su visitante y su ruta.
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_ajena;
        INSERT INTO sobre VALUES (v_ajena, 'Test RD', 'Municipio A', 'Fija');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó un recorrido sin visitante (RR-44)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-44%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_ajena;
        INSERT INTO realiza VALUES (v_ajena, 'V-2');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó un recorrido sin ruta (RR-45)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-45%' THEN RAISE; END IF;
    END;
    BEGIN
        DELETE FROM realiza WHERE id_recorrido = v_fija;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitó el visitante de un recorrido (RR-44)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-44%' THEN RAISE; END IF;
    END;
    BEGIN
        DELETE FROM sobre WHERE id_recorrido = v_fija;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitó la ruta de un recorrido (RR-45)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-45%' THEN RAISE; END IF;
    END;

    -- RR-114: el hito transitado es de la ruta y el paso ocurre después del inicio.
    INSERT INTO transita VALUES (v_fija, 'Test RD', 'Municipio A', 'Parroquia A', 'Hito 1', '2026-11-28 08:30');
    BEGIN
        INSERT INTO transita VALUES (v_fija, 'Test RD', 'Municipio A', 'Parroquia A', 'Hito 9', '2026-11-28 08:40');
        RAISE EXCEPTION 'Se aceptó un paso por un hito que no es de la ruta (RR-114)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-114%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO transita VALUES (v_fija, 'Test RD', 'Municipio A', 'Parroquia A', 'Hito 2', '2026-11-28 07:59');
        RAISE EXCEPTION 'Se aceptó un paso antes del inicio (RR-114)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-114%' THEN RAISE; END IF;
    END;

    -- RR-115: no se completa un recorrido al que le falta un hito de su ruta...
    BEGIN
        UPDATE recorrido SET fecha_hora_fin = '2026-11-28 09:00', estado_recorrido = 'completado'
            WHERE id_recorrido = v_fija;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se completó un recorrido sin pasar por todos los hitos (RR-115)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-115%' THEN RAISE; END IF;
    END;
    -- ...pero sí se abandona.
    UPDATE recorrido SET fecha_hora_fin = '2026-11-28 09:00', estado_recorrido = 'abandonado'
        WHERE id_recorrido = v_publica;

    -- RR-114: el fin no puede quedar antes de un paso ya registrado.
    BEGIN
        UPDATE recorrido SET fecha_hora_fin = '2026-11-28 08:15', estado_recorrido = 'abandonado'
            WHERE id_recorrido = v_fija;
        RAISE EXCEPTION 'Se aceptó un fin anterior a un paso registrado (RR-114)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-114%' THEN RAISE; END IF;
    END;

    -- Con todos los hitos transitados, el recorrido se completa.
    INSERT INTO transita VALUES (v_fija, 'Test RD', 'Municipio A', 'Parroquia A', 'Hito 2', '2026-11-28 08:50');
    UPDATE recorrido SET fecha_hora_fin = '2026-11-28 09:00', estado_recorrido = 'completado'
        WHERE id_recorrido = v_fija;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- RR-114: un paso después del fin tampoco se acepta.
    BEGIN
        INSERT INTO transita VALUES (v_publica, 'Test RD', 'Municipio A', 'Parroquia A', 'Hito 1', '2026-11-28 09:30');
        RAISE EXCEPTION 'Se aceptó un paso después del fin (RR-114)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-114%' THEN RAISE; END IF;
    END;

    -- Sección 8: cambiar la ruta después no invalida el historial. Agregar un hito a la
    -- ruta fija y hacer privada la ruta pública no afecta a los recorridos ya escritos.
    UPDATE conforma SET orden = 3 WHERE nombre_ruta = 'Fija' AND orden = 2;
    INSERT INTO conforma VALUES ('Test RD', 'Municipio A', 'Fija', 'Test RD', 'Municipio A', 'Parroquia A', 'Hito 5', 2);
    UPDATE ruta_dinamica SET visibilidad = 'privada' WHERE nombre_ruta = 'Pública';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- HU-10.3: renombrar un hito llega por ON UPDATE CASCADE a transita y a conforma,
    -- en pasos distintos. No es un paso nuevo: RR-114 no lo revisa, y RR-115 lo ve
    -- consistente al confirmar.
    UPDATE hito SET nombre_hito = 'Hito 1 renombrado' WHERE nombre_estado = 'Test RD' AND nombre_hito = 'Hito 1';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- HU-17.3 y HU-25.3: renombrar una ruta llega a sobre por ON UPDATE CASCADE. No
    -- es iniciar un recorrido: la ruta fija ya tiene un hito que el recorrido
    -- completado no transitó, y la ruta que era pública ya es privada, y se aceptan.
    UPDATE ruta_turistica SET nombre_ruta = 'Fija renombrada' WHERE nombre_estado = 'Test RD' AND nombre_ruta = 'Fija';
    UPDATE ruta_turistica SET nombre_ruta = 'Ya no pública' WHERE nombre_estado = 'Test RD' AND nombre_ruta = 'Pública';
    SET CONSTRAINTS ALL IMMEDIATE;
END
$$;

ROLLBACK;
\echo 'OK: rutas-recorridos (RR-44, RR-45, RR-112, RR-114 y RR-115)'
