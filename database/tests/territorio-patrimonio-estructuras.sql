-- Primera iteración: las 18 relaciones restantes del capítulo 6.1.
-- Verificación del catálogo, claves, tipos y restricciones simples.
-- Los casos de participación mínima y reglas interrelacionales son separados.
BEGIN;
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
