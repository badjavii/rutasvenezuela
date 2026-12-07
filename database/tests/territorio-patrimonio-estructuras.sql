-- ============================================================
/**
 * @file database/tests/territorio-patrimonio-estructuras.sql
 *
 * @brief Comprueba estructuras y restricciones de las relaciones de
 * patrimonio, instituciones, incidencias y evaluaciones.
 *
 * @spec SDD-TP-07, SDD-TP-06, SDD-TP-04, SDD-TP-05
 *
 * @test Comprueba estructuras y restricciones de las relaciones de
 * patrimonio, instituciones, incidencias y evaluaciones.
 *
 * @scenario Primera transacción: existencia de 18 relaciones y PK,
 * referencias enumeradas con actualización en cascada y dominios
 * simples. Segunda: anclajes, participación de recursos, competencias y
 * objetivos o respaldos obligatorios.
 *
 * @expected Los dominios inválidos y las ausencias de vínculos generan
 * los errores previstos; los cambios de recurso se propagan y la
 * eliminación del punto conserva el recurso.
 *
 * @restriction RR-81, RR-12, RR-82, RR-83, RR-93, RR-94, RR-78, RR-80,
 * RR-15, RR-16, RR-17, RR-84, RR-18, RR-95, RR-19
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security El ensayo estructural se ejecuta bajo rv_owner y no
 * pretende comprobar la autorización de las rutinas de aplicación.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note La inspección de claves por nombre no reconstruye por sí sola
 * todas sus columnas ni sus acciones de borrado. Algunos registros de
 * la primera transacción no completan sus participaciones y no se
 * confirman.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/patrimonio-anclajes-3d/spec.md
 *
 * @see database/03_reglas/patrimonio-anclajes-3d.sql
 *
 * @see specs/territory-heritage/instituciones-entes/spec.md
 *
 * @see database/03_reglas/instituciones-entes.sql
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see specs/territory-heritage/evaluaciones-publicacion/spec.md
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar una transacción de ensayo.
 *
 * @details Delimita los datos y ajustes de la prueba para revertirlos
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_tabla TEXT;
    v_faltan TEXT;
BEGIN

    /**
     * @brief Inspeccionar las 18 relaciones restantes y sus claves
     * primarias.
     *
     * @expected to_regclass resuelve cada relación y pg_constraint
     * contiene una PK.
     */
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

    /**
     * @brief Verificar las referencias integradas.
     *
     * @details Se buscan los nombres de FK en rutasvzla, con contype f
     * y confupdtype c.
     *
     * @expected No queda ningún nombre en v_faltan.
     */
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

    /**
     * @brief RR-81: tamaño de recurso.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO recurso_3d VALUES (901, 'glb', '1', 0, '/prueba.glb', 'prueba');
        RAISE EXCEPTION 'RR-81 aceptó tamaño no positivo';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO recurso_3d VALUES (901, 'glb', '1', 2, '/prueba.glb', 'prueba');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un identificador repetido. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO recurso_3d VALUES (901, 'glb', '2', 3, '/otro.glb', 'prueba');
        RAISE EXCEPTION 'Se aceptó un identificador repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    UPDATE recurso_3d SET id_recurso = 902 WHERE id_recurso = 901;
    IF NOT EXISTS (SELECT 1 FROM recurso_3d WHERE id_recurso = 902) THEN
        RAISE EXCEPTION 'No se pudo modificar identificador de recurso';
    END IF;

    /**
     * @brief RR-12 y RR-82.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-X', 'Prueba', 'otro', 'Enlace', 'Decreto');
        RAISE EXCEPTION 'RR-82 aceptó nivel territorial inválido';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO ente_publico VALUES ('TEST-A', 'Ente prueba', 'municipal', 'Enlace', 'Decreto');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-12 aceptó denominación repetida. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-B', 'Ente prueba', 'nacional', 'Enlace', 'Decreto');
        RAISE EXCEPTION 'RR-12 aceptó denominación repetida';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief RR-83, RR-93.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento,
            estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-20 10:00', 'extremo', 'Prueba', 'preliminar', '2026-11-21');
        RAISE EXCEPTION 'RR-83 aceptó severidad inválida';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-93 aceptó fecha anterior a detección. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento,
            estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-20 10:00', 'medio', 'Prueba', 'preliminar', '2026-11-19');
        RAISE EXCEPTION 'RR-93 aceptó fecha anterior a detección';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-94.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO evaluacion_experiencia VALUES ('TEST-E', 6, 3, 'Prueba', '2026-11-30', true);
        RAISE EXCEPTION 'RR-94 aceptó calificación fuera de rango';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
END $$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: estructuras restantes de Javier'

/**
 * @brief Reglas de participación, independencia y cardinalidad. Se
 * prueban las participaciones estructurales independientemente de los
 * actores.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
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

    /**
     * @brief RR-78 y RR-80: probar cada límite por separado, sin llegar
     * a RR-15.
     */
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

            /**
             * @brief Comprobar el rechazo del caso negativo.
             *
             * @details Si se admite la operación, el ensayo falla con
             * el diagnóstico: RR-78/80 permitió parámetro inválido: %.
             * El subbloque revierte sus cambios al capturar la
             * excepción.
             *
             * @expected check_violation.
             */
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

    /**
     * @brief RR-15: punto y recurso se registran juntos.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-15:%.
     */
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

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-15 no rechazó quitar el recurso obligatorio. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-15:%.
     */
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

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se eliminó un recurso utilizado. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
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

    /**
     * @brief RR-16, RR-17, RR-82. Los casos negativos no crean cuentas.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-16:%.
     */
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-RR16', 'Ente RR16', 'nacional', 'Enlace', 'Decreto');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-16 no rechazó ente sin competencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-16:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-82 no rechazó ente municipal con dos municipios.
     * El subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-82:%.
     */
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-RR82', 'Ente RR82', 'municipal', 'Enlace', 'Decreto');
        INSERT INTO competencia VALUES ('TEST-RR82', 'Test relaciones J', 'A'), ('TEST-RR82', 'Test relaciones J', 'B');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-82 no rechazó ente municipal con dos municipios';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-82:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-17 no rechazó ente sin cuenta. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-17:%.
     */
    BEGIN
        INSERT INTO ente_publico VALUES ('TEST-RR17', 'Ente RR17', 'municipal', 'Enlace', 'Decreto');
        INSERT INTO competencia VALUES ('TEST-RR17', 'Test relaciones J', 'A');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-17 no rechazó ente sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-17:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-84: falta objetivo. RR-18: objetivo válido sin
     * generador.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-84:%.
     */
    BEGIN
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-30 08:00', 'medio', 'Prueba', 'preliminar', '2026-12-01')
        RETURNING numero_reporte INTO v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-84 no rechazó incidencia sin objetivo';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-84:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-18 no rechazó incidencia sin generador. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-18:%.
     */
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

    /**
     * @brief RR-95: falta objetivo. RR-19: evaluación con objetivo sin
     * recorrido.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-95:%.
     */
    BEGIN
        INSERT INTO evaluacion_experiencia VALUES ('TEST-RR95', 4, 4, 'Prueba', '2026-11-30', true);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-95 no rechazó evaluación sin objetivo';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-95:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-19 no rechazó evaluación sin respaldo. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-19:%.
     */
    BEGIN
        INSERT INTO evaluacion_experiencia VALUES ('TEST-RR19', 4, 4, 'Prueba', '2026-11-30', true);
        INSERT INTO evalua_hito VALUES ('TEST-RR19', 'Test relaciones J', 'A', 'P', 'H');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-19 no rechazó evaluación sin respaldo';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-19:%' THEN RAISE; END IF;
    END;
END $$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: participación mínima y objetivos de patrimonio, instituciones, incidencias y evaluaciones'