-- ============================================================
/**
 * @file database/tests/movilidad-vias-y-tramos-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Verifica el contrato administrativo de vías y tramos (HU-15.1
 * a HU-15.4 y HU-35.1 a HU-35.4).
 *
 * @spec SDD-MR-03
 *
 * @test Verifica el contrato administrativo de vías y tramos (HU-15.1 a
 * HU-15.4 y HU-35.1 a HU-35.4).
 *
 * @scenario Prepara dos municipios y una vía con un hito en su primer
 * tramo. Ejecuta cuatro procedimientos de ensayo para alta, consulta,
 * modificación, conexión y eliminación. Comprueba permisos de diez
 * rutinas y rechazos por referencias a hitos.
 *
 * @expected Las vías y tramos se consultan con sus atributos y
 * conexiones; los cambios válidos preservan sus relaciones. Los casos
 * inválidos producen las excepciones previstas y los bloqueos por hitos
 * se identifican mediante diagnóstico de restricción y mensaje.
 *
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 *
 * @restriction RR-29, RR-30, RR-102, RR-103
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe tener autorización para
 * adoptar los logins técnicos y roles indicados.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security La preparación directa se realiza bajo rv_owner; las
 * operaciones protegidas se ejecutan con los roles de aplicación y el
 * contexto app.id_cuenta. Los cambios de SESSION AUTHORIZATION simulan
 * identidades SQL, no conexiones independientes.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note Los bloqueos por paradas se prueban en
 * movilidad-paradas-rutinas.sql. La inspección de prosrc solo verifica
 * una cadena de texto, no demuestra que todas las rutas de ejecución
 * validen identidad.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/movilidad-vias-y-tramos/spec.md
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
 *
 * @see docs/development/security.md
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

/**
 * @brief Fixture: cuentas, territorio y una vía cuyo tramo 1 tiene un
 * hito.
 */
\ir fixtures/cuentas-rutinas.sql

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
INSERT INTO estado VALUES ('Test RT');
INSERT INTO municipio VALUES ('Test RT', 'Municipio A'), ('Test RT', 'Municipio B');
INSERT INTO via VALUES ('Test RT', 'Municipio A', 'Calle Hito', 'calle', 'asfalto', 'habilitada');
INSERT INTO via_modo VALUES ('Test RT', 'Municipio A', 'Calle Hito', 'a pie');
INSERT INTO tramo VALUES ('Test RT', 'Municipio A', 'Calle Hito', 1, false, false),
                         ('Test RT', 'Municipio A', 'Calle Hito', 2, false, false);
DO $$ BEGIN PERFORM pg_temp.crear_hitos('Test RT', 'Municipio A', 'Parroquia A', 'Plaza RT'); END $$;
INSERT INTO se_ubica_en VALUES ('Test RT', 'Municipio A', 'Parroquia A', 'Plaza RT',
                                'Test RT', 'Municipio A', 'Calle Hito', 1);

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;

/**
 * @brief Comprobar el alta de vías y tramos (HU-15.1).
 *
 * @scenario Registra Avenida Uno con dos modos y tres tramos y verifica
 * el listado V16, la numeración y los atributos de escalinata y
 * desnivel. Prueba homonimia territorial, dominios, arreglos y
 * participaciones obligatorias.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected La vía válida se consulta con sus atributos; las
 * solicitudes inválidas son rechazadas.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
 */
CREATE PROCEDURE pg_temp.test_registrar_via()
LANGUAGE plpgsql AS $$
DECLARE
    v_via record;
BEGIN

    /**
     * @brief Criterios 1, 2 y 4: nombre, tipo, modos, terreno,
     * municipio y estado; los tramos se registran con la vía y se
     * numeran desde 1.
     */
    CALL sp_registrar_via('Test RT', 'Municipio A', 'Avenida Uno', 'avenida', 'asfalto', 'habilitada',
                          ARRAY['bicicleta', 'a pie'], ARRAY[false, true, false], ARRAY[false, false, true]);
    SELECT * INTO v_via FROM fn_consultar_vias('Test RT', 'Municipio A') WHERE nombre_via = 'Avenida Uno';
    IF v_via IS NULL OR v_via.tipo_via <> 'avenida' OR v_via.condicion_terreno <> 'asfalto'
       OR v_via.estado_via <> 'habilitada' OR v_via.modos <> ARRAY['a pie', 'bicicleta']::VARCHAR[]
       OR v_via.tramos <> 3 THEN
        RAISE EXCEPTION 'La vía registrada no se consulta con sus datos: %', v_via;
    END IF;

    /**
     * @brief V16 lista todas las vías con su municipio, su estado y sus
     * paradas: sin estado ni municipio, la consulta no filtra.
     */
    IF v_via.nombre_estado <> 'Test RT' OR v_via.nombre_municipio <> 'Municipio A' OR v_via.paradas <> 0
       OR NOT EXISTS (SELECT 1 FROM fn_consultar_vias(NULL, NULL)
                      WHERE nombre_estado = 'Test RT' AND nombre_municipio = 'Municipio A' AND nombre_via = 'Avenida Uno') THEN
        RAISE EXCEPTION 'V16 no lista las vías de todos los municipios: %', v_via;
    END IF;
    IF (SELECT array_agg(numero_tramo ORDER BY numero_tramo) FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno')) <> ARRAY[1, 2, 3]
       OR NOT (SELECT tiene_escalinata FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 2)
       OR NOT (SELECT tiene_desnivel FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 3) THEN
        RAISE EXCEPTION 'Los tramos de la vía no se registraron en orden con sus datos';
    END IF;

    /**
     * @brief Criterio 3: mismo nombre en el mismo municipio y estado.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Avenida Uno', 'calle', 'tierra', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se registró una vía repetida (HU-15.1, criterio 3)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief El mismo nombre en otro municipio sí se acepta.
     */
    CALL sp_registrar_via('Test RT', 'Municipio B', 'Avenida Uno', 'avenida', 'asfalto', 'habilitada',
                          ARRAY['a pie'], ARRAY[false], ARRAY[false]);

    /**
     * @brief Criterio 2: el municipio debe existir.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Inexistente', 'Calle Sola', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se registró una vía en un municipio inexistente (HU-15.1, criterio 2)';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief RR-102: tipo, estado y modo de la lista.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Autopista', 'autopista', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se aceptó un tipo de vía fuera de la lista (RR-102)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un modo fuera de la lista
     * (RR-102).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Avión', 'calle', 'asfalto', 'habilitada',
                              ARRAY['avión'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'Se aceptó un modo fuera de la lista (RR-102)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Cada tramo indica si tiene escalinata y si tiene desnivel.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Coja', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false, false], ARRAY[false]);
        RAISE EXCEPTION 'Se aceptaron tramos con datos incompletos';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief RR-29 y RR-30: sin tramos o sin modos, la vía no se
     * confirma.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Vacía', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[]::BOOLEAN[], ARRAY[]::BOOLEAN[]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin tramos (RR-29)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Caso negativo: Se confirmó una vía sin modos (RR-30).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Sin Modo', 'calle', 'asfalto', 'habilitada',
                              ARRAY[]::VARCHAR[], ARRAY[false], ARRAY[false]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin modos (RR-30)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

/**
 * @brief Comprobar consulta y modificación de vías (HU-15.2 y HU-15.3).
 *
 * @scenario Registra Calle Dos, comprueba el listado por municipio y
 * modifica sus datos e identidad hasta Calle Dos Bis. Contrasta
 * colisión de nombre, dominios y eliminación de todos los modos.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected La consulta refleja la nueva clave y los atributos; se
 * rechazan las modificaciones incompatibles.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
 */
CREATE PROCEDURE pg_temp.test_modificar_via()
LANGUAGE plpgsql AS $$
DECLARE
    v_via record;
BEGIN
    CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Dos', 'calle', 'asfalto', 'habilitada',
                          ARRAY['a pie'], ARRAY[false], ARRAY[false]);

    /**
     * @brief HU-15.2, criterio 1: las vías del municipio con su estado.
     */
    IF (SELECT array_agg(nombre_via ORDER BY nombre_via) FROM fn_consultar_vias('Test RT', 'Municipio A'))
       <> ARRAY['Avenida Uno', 'Calle Dos', 'Calle Hito']::VARCHAR[] THEN
        RAISE EXCEPTION 'La consulta no devuelve las vías del municipio';
    END IF;

    /**
     * @brief HU-15.3, criterio 1: datos, estado y modos; el nombre y el
     * municipio también.
     */
    CALL sp_modificar_via('Test RT', 'Municipio A', 'Calle Dos',
                          'Test RT', 'Municipio B', 'Calle Dos Bis', 'bulevar', 'adoquín',
                          'cierre total por mantenimiento', ARRAY['transporte público', 'a pie']);
    SELECT * INTO v_via FROM fn_consultar_vias('Test RT', 'Municipio B') WHERE nombre_via = 'Calle Dos Bis';
    IF v_via IS NULL OR v_via.tipo_via <> 'bulevar' OR v_via.condicion_terreno <> 'adoquín'
       OR v_via.estado_via <> 'cierre total por mantenimiento'
       OR v_via.modos <> ARRAY['a pie', 'transporte público']::VARCHAR[] OR v_via.tramos <> 1 THEN
        RAISE EXCEPTION 'La vía no quedó con los datos modificados: %', v_via;
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_vias('Test RT', 'Municipio A') WHERE nombre_via = 'Calle Dos') THEN
        RAISE EXCEPTION 'La vía sigue en su municipio anterior';
    END IF;

    /**
     * @brief HU-15.3, criterio 2: queda con el nombre de otra del mismo
     * municipio y estado.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio B', 'Calle Dos Bis',
                              'Test RT', 'Municipio B', 'Avenida Uno', 'bulevar', 'adoquín',
                              'habilitada', ARRAY['a pie']);
        RAISE EXCEPTION 'Una vía quedó con el nombre de otra (HU-15.3, criterio 2)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief HU-15.3, criterio 3: tipo y modos siguen en la lista.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio B', 'Calle Dos Bis',
                              'Test RT', 'Municipio B', 'Calle Dos Bis', 'bulevar', 'adoquín',
                              'habilitada', ARRAY['patineta']);
        RAISE EXCEPTION 'Se aceptó un modo fuera de la lista (HU-15.3, criterio 3)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-30: quitarle todos los modos no se confirma.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio B', 'Calle Dos Bis',
                              'Test RT', 'Municipio B', 'Calle Dos Bis', 'bulevar', 'adoquín',
                              'habilitada', ARRAY[]::VARCHAR[]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin modos (RR-30)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Caso negativo: Se modificó una vía inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_modificar_via('Test RT', 'Municipio A', 'No existe',
                              'Test RT', 'Municipio A', 'No existe', 'calle', 'asfalto',
                              'habilitada', ARRAY['a pie']);
        RAISE EXCEPTION 'Se modificó una vía inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar la administración de tramos y conexiones (HU-35.1 a
 * HU-35.3).
 *
 * @scenario Añade el tramo 4, cambia sus atributos y establece
 * conexiones intra e intermunicipales. Comprueba la lectura desde ambos
 * extremos, la ausencia de duplicación inversa y la desconexión en
 * sentido inverso.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected Se obtiene el número 4; los cambios de atributos y
 * conexiones son observables y las conexiones inválidas se rechazan.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
 */
CREATE PROCEDURE pg_temp.test_tramos()
LANGUAGE plpgsql AS $$
DECLARE
    v_numero INTEGER;
    v_tramo record;
BEGIN

    /**
     * @brief HU-35.1, criterios 1 y 2: el tramo pertenece a la vía y
     * toma el siguiente número.
     */
    CALL sp_registrar_tramo('Test RT', 'Municipio A', 'Avenida Uno', true, false, v_numero);
    IF v_numero IS DISTINCT FROM 4 THEN
        RAISE EXCEPTION 'El tramo nuevo debía ser el 4 y fue %', v_numero;
    END IF;

    /**
     * @brief Caso negativo: Se registró un tramo en una vía
     * inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_registrar_tramo('Test RT', 'Municipio A', 'No existe', false, false, v_numero);
        RAISE EXCEPTION 'Se registró un tramo en una vía inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief HU-35.3, criterio 1: si tiene desniveles o escalinatas.
     */
    CALL sp_modificar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 4, false, true);
    SELECT * INTO v_tramo FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 4;
    IF v_tramo.tiene_escalinata OR NOT v_tramo.tiene_desnivel THEN
        RAISE EXCEPTION 'El tramo no quedó con los datos modificados';
    END IF;

    /**
     * @brief Caso negativo: Se modificó un tramo inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_modificar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 99, false, true);
        RAISE EXCEPTION 'Se modificó un tramo inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief HU-35.1, criterio 3: conexión con un tramo de otra vía, en
     * otro municipio.
     */
    CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 4,
                            'Test RT', 'Municipio B', 'Calle Dos Bis', 1);

    /**
     * @brief Cada conexión se guarda una vez: la inversa no la repite.
     */
    CALL sp_conectar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis', 1,
                            'Test RT', 'Municipio A', 'Avenida Uno', 4);
    CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 1,
                            'Test RT', 'Municipio A', 'Avenida Uno', 2);

    /**
     * @brief HU-35.2, criterio 1: la conexión se ve desde los dos
     * tramos.
     */
    IF (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 4)
       <> '[{"estado": "Test RT", "municipio": "Municipio B", "via": "Calle Dos Bis", "tramo": 1}]'::jsonb
       OR (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis') WHERE numero_tramo = 1)
       <> '[{"estado": "Test RT", "municipio": "Municipio A", "via": "Avenida Uno", "tramo": 4}]'::jsonb
       OR (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 3)
       <> '[]'::jsonb THEN
        RAISE EXCEPTION 'Las conexiones no se leen en los dos sentidos';
    END IF;

    /**
     * @brief HU-35.1, criterio 4, y HU-35.3, criterio 3 (RR-103): no
     * consigo mismo.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 2,
                                'Test RT', 'Municipio A', 'Avenida Uno', 2);
        RAISE EXCEPTION 'Un tramo se conectó consigo mismo (RR-103)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se conectó un tramo inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        CALL sp_conectar_tramos('Test RT', 'Municipio A', 'Avenida Uno', 2,
                                'Test RT', 'Municipio A', 'Avenida Uno', 99);
        RAISE EXCEPTION 'Se conectó un tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief HU-35.3, criterio 2: quitar una conexión, nombrada en
     * cualquier sentido.
     */
    CALL sp_desconectar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis', 1,
                               'Test RT', 'Municipio A', 'Avenida Uno', 4);
    IF (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 4) <> '[]'::jsonb THEN
        RAISE EXCEPTION 'La conexión no se quitó';
    END IF;

    /**
     * @brief Caso negativo: Se quitó una conexión inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_desconectar_tramos('Test RT', 'Municipio B', 'Calle Dos Bis', 1,
                                   'Test RT', 'Municipio A', 'Avenida Uno', 4);
        RAISE EXCEPTION 'Se quitó una conexión inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar la eliminación de tramos y vías (HU-35.4 y HU-15.4).
 *
 * @scenario Elimina un tramo libre y sus conexiones, impide eliminar el
 * último tramo de otra vía y comprueba los bloqueos de Calle Hito
 * mediante fk_se_ubica_en_tramo y mensaje de hitos. Elimina Avenida Uno
 * cuando ya no tiene dependencias impeditivas.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected Los objetos libres desaparecen; los bloqueos y las
 * referencias inexistentes se rechazan.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
 */
CREATE PROCEDURE pg_temp.test_eliminar()
LANGUAGE plpgsql AS $$
DECLARE
    v_clave TEXT;
    v_mensaje TEXT;
BEGIN

    /**
     * @brief HU-35.4, criterio 1: sin incidencias, paradas ni hitos, el
     * tramo se elimina con sus conexiones.
     */
    CALL sp_eliminar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 1);
    IF EXISTS (SELECT 1 FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 1)
       OR (SELECT conexiones FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno') WHERE numero_tramo = 2) <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El tramo o su conexión no se eliminaron';
    END IF;

    /**
     * @brief Caso negativo: Se eliminó un tramo inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_eliminar_tramo('Test RT', 'Municipio A', 'Avenida Uno', 1);
        RAISE EXCEPTION 'Se eliminó un tramo inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief RR-29: el último tramo de una vía no se elimina.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_eliminar_tramo('Test RT', 'Municipio B', 'Avenida Uno', 1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una vía sin tramos (RR-29)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief HU-35.4, criterio 2: el tramo con un hito no se elimina, y
     * el mensaje lo dice.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation OR restrict_violation. El
     * manejador también comprueba los diagnósticos de la excepción
     * según las condiciones siguientes.
     */
    BEGIN
        CALL sp_eliminar_tramo('Test RT', 'Municipio A', 'Calle Hito', 1);
        RAISE EXCEPTION 'Se eliminó un tramo con hitos (HU-35.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_se_ubica_en_tramo' OR v_mensaje NOT LIKE '%hitos%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    /**
     * @brief HU-15.4, criterio 1: tampoco la vía; el mensaje dice por
     * qué.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation OR restrict_violation. El
     * manejador también comprueba los diagnósticos de la excepción
     * según las condiciones siguientes.
     */
    BEGIN
        CALL sp_eliminar_via('Test RT', 'Municipio A', 'Calle Hito');
        RAISE EXCEPTION 'Se eliminó una vía con un tramo con hitos (HU-15.4, criterio 1)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_se_ubica_en_tramo' OR v_mensaje NOT LIKE '%hitos%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    /**
     * @brief HU-15.4, criterio 1: sin bloqueos, la vía se elimina con
     * sus tramos y modos.
     */
    CALL sp_eliminar_via('Test RT', 'Municipio A', 'Avenida Uno');
    IF EXISTS (SELECT 1 FROM fn_consultar_vias('Test RT', 'Municipio A') WHERE nombre_via = 'Avenida Uno')
       OR EXISTS (SELECT 1 FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Avenida Uno')) THEN
        RAISE EXCEPTION 'La vía o sus tramos no se eliminaron';
    END IF;

    /**
     * @brief Caso negativo: Se eliminó una vía inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_eliminar_via('Test RT', 'Municipio A', 'Avenida Uno');
        RAISE EXCEPTION 'Se eliminó una vía inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

/**
 * @brief Caso: privilegios efectivos (contrato de seguridad, sección
 * 5). Solo rol_administrador ejecuta cada rutina, y cada una comprueba
 * la cuenta con fn_administrador_actual(): así un GRANT de más o una
 * rutina sin esa comprobación no pasan inadvertidos.
 */
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina IN SELECT p.oid::regprocedure FROM pg_proc p
                    WHERE p.pronamespace = 'rutasvzla'::regnamespace
                      AND p.proname = ANY (ARRAY['sp_registrar_via',
                                         'fn_consultar_vias',
                                         'sp_modificar_via',
                                         'sp_eliminar_via',
                                         'sp_registrar_tramo',
                                         'fn_consultar_tramos',
                                         'sp_modificar_tramo',
                                         'sp_conectar_tramos',
                                         'sp_desconectar_tramos',
                                         'sp_eliminar_tramo']) LOOP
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
    IF v_total <> 10 THEN
        RAISE EXCEPTION 'Se esperaban 10 rutinas y hay %', v_total;
    END IF;
END
$$;

/**
 * @brief Ejecutar los casos como la aplicación: app_rv_admin con el rol
 * y la cuenta del administrador. rv_owner no da EXECUTE a PUBLIC por
 * defecto (00_esquema.sql): los casos se conceden al rol que los
 * ejecuta.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_via() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_modificar_via() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_tramos() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_eliminar() TO rol_administrador;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL pg_temp.test_registrar_via();
CALL pg_temp.test_modificar_via();
CALL pg_temp.test_tramos();
CALL pg_temp.test_eliminar();

/**
 * @brief Caso: solo el administrador (rol y cuenta) ejecuta las
 * rutinas.
 */
DO $$
BEGIN

    /**
     * @brief El rol de actor no lee las tablas directamente.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM 1 FROM via LIMIT 1;
        RAISE EXCEPTION 'El rol de administrador leyó la tabla via directamente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

/**
 * @brief Con el rol de administrador pero la cuenta de un visitante,
 * fn_administrador_actual rechaza.
 */
SELECT set_config('app.id_cuenta', :'visit_id', true) \gset
DO $$
BEGIN

    /**
     * @brief Caso negativo: Una cuenta de visitante consultó las vías
     * como administrador.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM * FROM fn_consultar_vias('Test RT', 'Municipio A');
        RAISE EXCEPTION 'Una cuenta de visitante consultó las vías como administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

/**
 * @brief Otro rol de actor no tiene EXECUTE sobre las rutinas.
 */
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN

    /**
     * @brief Caso negativo: El rol de visitante registró una vía.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_registrar_via('Test RT', 'Municipio A', 'Calle Intrusa', 'calle', 'asfalto', 'habilitada',
                              ARRAY['a pie'], ARRAY[false], ARRAY[false]);
        RAISE EXCEPTION 'El rol de visitante registró una vía';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo: El rol de visitante consultó los tramos.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM * FROM fn_consultar_tramos('Test RT', 'Municipio A', 'Calle Hito');
        RAISE EXCEPTION 'El rol de visitante consultó los tramos';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: movilidad-vias-y-tramos (rutinas de HU-15 y HU-35)'