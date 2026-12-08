-- ============================================================
/**
 * @file database/tests/territorio-patrimonio-regresiones.sql
 *
 * @brief Comprueba regresiones de incidencias y evaluaciones vinculadas
 * con movilidad.
 *
 * @spec SDD-TP-07, SDD-TP-06, SDD-TP-04, SDD-TP-05
 *
 * @test Comprueba regresiones de incidencias y evaluaciones vinculadas
 * con movilidad.
 *
 * @scenario Prepara identidades completas, dos hitos, una vía con dos
 * tramos conectados, dos rutas y tres recorridos de distinto estado.
 * Contrasta una incidencia preliminar y las evaluaciones respaldadas
 * por los recorridos.
 *
 * @expected Se rechazan cambios que invaliden conexiones,
 * verificaciones, prórrogas, cierres, objetivos, fechas, marcas de
 * verificación o unicidad de reseñas, incluidos cambios posteriores en
 * las relaciones de respaldo.
 *
 * @restriction RR-85, RR-87, RR-88, RR-92, RR-89, RR-96, RR-97, RR-98,
 * RR-99, RR-100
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
 * @note Los manejadores verifican los prefijos concretos de regla; el
 * caso final admite los prefijos que enumera el código. No se ensayan
 * sesiones de la aplicación.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see specs/territory-heritage/evaluaciones-publicacion/spec.md
 *
 * @see database/03_reglas/evaluaciones-publicacion.sql
 *
 * @see specs/mobility-routes/rutas-recorridos/spec.md
 *
 * @see database/03_reglas/rutas-recorridos.sql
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
    v_id INTEGER;
    v_cuenta INTEGER;
    v_ente INTEGER;
    v_func INTEGER;
    v_completo INTEGER;
    v_abandonado INTEGER;
    v_curso INTEGER;
BEGIN
    INSERT INTO estado VALUES ('Test integracion J');
    INSERT INTO municipio VALUES ('Test integracion J', 'A');
    INSERT INTO parroquia VALUES ('Test integracion J', 'A', 'P');
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO visitante VALUES ('TEST-J-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES ('TEST-J-V',v_cuenta);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_ente;
    INSERT INTO ente_publico VALUES ('TEST-J-E','Ente integración J','municipal','Enlace','Decreto');
    INSERT INTO competencia VALUES ('TEST-J-E','Test integracion J','A');
    INSERT INTO cuenta_ente_publico VALUES ('TEST-J-E',v_ente);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_func;
    INSERT INTO funcionario VALUES ('TEST-J-F','Funcionario','Cargo');
    INSERT INTO cuenta_funcionario VALUES ('TEST-J-F',v_func);
    INSERT INTO pertenece_a VALUES ('TEST-J-F','TEST-J-E');
    INSERT INTO hito VALUES ('Test integracion J', 'A', 'P', 'H1', 'Prueba', true, 'disponible', NULL),
                            ('Test integracion J', 'A', 'P', 'H2', 'Prueba', true, 'disponible', NULL);
    INSERT INTO categoria VALUES ('Cat integracion J');
    INSERT INTO clasifica VALUES ('Test integracion J', 'A', 'P', 'H1', 'Cat integracion J'),
                                 ('Test integracion J', 'A', 'P', 'H2', 'Cat integracion J');
    INSERT INTO ubicacion_geografica VALUES (10, -66, 100);
    INSERT INTO registra VALUES ('Test integracion J', 'A', 'P', 'H1', 10, -66, 100),
                                ('Test integracion J', 'A', 'P', 'H2', 10, -66, 100);
    INSERT INTO via VALUES ('Test integracion J', 'A', 'Via', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test integracion J', 'A', 'Via', 'a pie');
    INSERT INTO tramo VALUES ('Test integracion J', 'A', 'Via', 1, false, false),
                             ('Test integracion J', 'A', 'Via', 2, false, false);
    INSERT INTO conecta VALUES ('Test integracion J', 'A', 'Via', 1, 'Test integracion J', 'A', 'Via', 2);
    INSERT INTO ruta_turistica VALUES ('Test integracion J', 'A', 'R1', 60, '08:00', 'baja'),
                                     ('Test integracion J', 'A', 'R2', 60, '08:00', 'baja');
    INSERT INTO ruta_fija VALUES ('Test integracion J', 'A', 'R1'), ('Test integracion J', 'A', 'R2');
    INSERT INTO conforma
        SELECT 'Test integracion J', 'A', r, 'Test integracion J', 'A', 'P', h, o
        FROM unnest(ARRAY['R1', 'R2']) AS r,
             (VALUES ('H1', 1), ('H2', 2)) AS s(h,o);
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_completo;
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_abandonado;
    INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-11-28 08:00') RETURNING id_recorrido INTO v_curso;
    INSERT INTO realiza VALUES (v_completo, 'TEST-J-V'), (v_abandonado, 'TEST-J-V'), (v_curso, 'TEST-J-V');
    INSERT INTO sobre VALUES (v_completo, 'Test integracion J', 'A', 'R1'),
                             (v_abandonado, 'Test integracion J', 'A', 'R1'),
                             (v_curso, 'Test integracion J', 'A', 'R1');
    INSERT INTO transita VALUES (v_completo, 'Test integracion J', 'A', 'P', 'H1', '2026-11-28 08:15'),
                                (v_completo, 'Test integracion J', 'A', 'P', 'H2', '2026-11-28 08:30'),
                                (v_abandonado, 'Test integracion J', 'A', 'P', 'H1', '2026-11-28 08:15'),
                                (v_curso, 'Test integracion J', 'A', 'P', 'H1', '2026-11-28 08:15');
    UPDATE recorrido SET fecha_hora_fin = '2026-11-28 09:00', estado_recorrido = 'completado' WHERE id_recorrido = v_completo;
    UPDATE recorrido SET fecha_hora_fin = '2026-11-28 09:00', estado_recorrido = 'abandonado' WHERE id_recorrido = v_abandonado;

    /**
     * @brief Incidencia preliminar de fixture: solo se comprueba la
     * estructura y RR no dependientes de actores.
     */
    INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
        VALUES ('2026-11-28 08:00', 'medio', 'Prueba', 'preliminar', '2026-12-01')
        RETURNING numero_reporte INTO v_id;
    INSERT INTO genera VALUES (v_id, v_cuenta);
    INSERT INTO afecta_tramo VALUES (v_id, 'Test integracion J', 'A', 'Via', 1),
                                    (v_id, 'Test integracion J', 'A', 'Via', 2);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-85 debe sobrevivir a una modificación en CONECTA, no
     * solo en AFECTA_TRAMO.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-85:%.
     */
    BEGIN
        DELETE FROM conecta WHERE estado_origen = 'Test integracion J';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-85 permitió quitar la conexión que respalda la incidencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-85:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-87: una preliminar no puede tener fila en VERIFICA.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-87:%.
     */
    BEGIN
        INSERT INTO verifica VALUES (v_id, 'TEST-J-F');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-87 permitió verificar una preliminar sin cambiar su estado';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-87:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-88 permitió descartar sin verificación. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-88:%.
     */
    BEGIN
        UPDATE incidencia SET estado_operativo = 'descartada' WHERE numero_reporte = v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-88 permitió descartar sin verificación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-88:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-92: no prorrogar preliminares.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-92:%.
     */
    BEGIN
        INSERT INTO prorroga VALUES (v_id, '2026-12-03', 'Prueba');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-92 permitió prorrogar una preliminar';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-92:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-89: una resuelta necesita fila de cierre.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-89:%.
     */
    BEGIN
        UPDATE incidencia SET estado_operativo = 'resuelta', fecha_cierre = '2026-11-30' WHERE numero_reporte = v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-89 permitió resolver sin cierre';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-89:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Evaluaciones válidas: una ruta completada, dos hitos
     * distintos del mismo recorrido y un hito de un recorrido
     * abandonado.
     */
    INSERT INTO evaluacion_experiencia VALUES
        ('TEST-J-R', 4, 4, 'Prueba', '2026-11-28', true),
        ('TEST-J-H1', 4, 4, 'Prueba', '2026-11-28', true),
        ('TEST-J-H2', 4, 4, 'Prueba', '2026-11-28', true),
        ('TEST-J-HA', 4, 4, 'Prueba', '2026-11-28', false);
    INSERT INTO respaldada_por VALUES ('TEST-J-R',v_completo), ('TEST-J-H1',v_completo),
                                     ('TEST-J-H2',v_completo), ('TEST-J-HA',v_abandonado);
    INSERT INTO evalua_ruta VALUES ('TEST-J-R','Test integracion J','A','R1');
    INSERT INTO evalua_hito VALUES ('TEST-J-H1','Test integracion J','A','P','H1'),
                                  ('TEST-J-H2','Test integracion J','A','P','H2'),
                                  ('TEST-J-HA','Test integracion J','A','P','H1');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-96 permitió evaluar una ruta diferente. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-96:%.
     */
    BEGIN
        UPDATE evalua_ruta SET nombre_ruta = 'R2' WHERE codigo_resena = 'TEST-J-R';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-96 permitió evaluar una ruta diferente';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-96:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-97 permitió evaluar un recorrido en curso. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-97:%.
     */
    BEGIN
        UPDATE respaldada_por SET id_recorrido = v_curso WHERE codigo_resena = 'TEST-J-H1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-97 permitió evaluar un recorrido en curso';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-97:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-98 permitió emitir antes del fin. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-98:%.
     */
    BEGIN
        UPDATE evaluacion_experiencia SET fecha_emision = '2026-11-27' WHERE codigo_resena = 'TEST-J-H1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-98 permitió emitir antes del fin';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-98:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-99 permitió marca incorrecta. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-99:%.
     */
    BEGIN
        UPDATE evaluacion_experiencia SET recorrido_verificado = false WHERE codigo_resena = 'TEST-J-H1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-99 permitió marca incorrecta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-99:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-100 permitió dos evaluaciones del mismo hito y
     * recorrido. El subbloque revierte sus cambios al capturar la
     * excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-100:%.
     */
    BEGIN
        UPDATE evalua_hito SET nombre_hito = 'H1' WHERE codigo_resena = 'TEST-J-H2';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-100 permitió dos evaluaciones del mismo hito y recorrido';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-100:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Una modificación posterior de las relaciones de respaldo
     * no puede invalidar evaluaciones ya publicadas.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-97:%.
     */
    BEGIN
        DELETE FROM transita WHERE id_recorrido = v_abandonado AND nombre_hito = 'H1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-97 permitió eliminar el paso que respalda una evaluación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-97:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: RR-96/99 permitió invalidar evaluaciones existentes.
     * El subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-96:%.
     */
    BEGIN
        UPDATE recorrido SET estado_recorrido = 'abandonado' WHERE id_recorrido = v_completo;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-96/99 permitió invalidar evaluaciones existentes';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-96:%' AND SQLERRM NOT LIKE 'RR-99:%' THEN RAISE; END IF;
    END;
END;
$$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: regresiones de incidencias y evaluaciones'