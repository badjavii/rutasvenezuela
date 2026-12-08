-- ============================================================
/**
 * @file database/tests/patrimonio-hitos.sql
 *
 * @author Javier Otero
 *
 * @brief Verifica dominios, claves, participaciones y coherencia
 * territorial de los hitos.
 *
 * @spec SDD-TP-06
 *
 * @test Verifica dominios, claves, participaciones y coherencia
 * territorial de los hitos.
 *
 * @scenario Primera transacción: identidad, estados, coordenadas,
 * categorías, horario y referencias. Segunda transacción: categoría y
 * ubicación obligatorias, acceso libre, solapamiento de horarios y
 * correspondencia municipal del tramo.
 *
 * @expected Se aceptan los valores límite y franjas contiguas, se
 * rechazan infracciones de dominios o asociaciones y se verifica la
 * propagación de modificaciones de claves territoriales.
 *
 * @restriction RR-1, RR-74, RR-78, RR-76, RR-13, RR-14, RR-75, RR-77,
 * RR-79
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
 * @note La primera transacción aísla restricciones inmediatas y se
 * revierte sin confirmar todas las participaciones. La segunda
 * comprueba expresamente las restricciones diferidas antes de ROLLBACK;
 * no se modifica el alcance de las pruebas originales.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/patrimonio-hitos/spec.md
 *
 * @see database/03_reglas/patrimonio-hitos.sql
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

    /**
     * @brief Caso negativo: Se aceptó hito duplicado.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Duplicado', true, 'disponible', NULL);
        RAISE EXCEPTION 'Se aceptó hito duplicado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó estado operativo fuera de RR-74.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Otro', 'Inválido', true, 'desconocido', NULL);
        RAISE EXCEPTION 'Se aceptó estado operativo fuera de RR-74';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó parroquia inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO hito VALUES ('Patrimonio A', 'Municipio A', 'Inexistente', 'Otro', 'Inválido', true, 'disponible', NULL);
        RAISE EXCEPTION 'Se aceptó parroquia inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó latitud fuera de RR-78.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ubicacion_geografica VALUES (90.000001, 0, 0);
        RAISE EXCEPTION 'Se aceptó latitud fuera de RR-78';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó longitud fuera de RR-78.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ubicacion_geografica VALUES (0, -180.000001, 0);
        RAISE EXCEPTION 'Se aceptó longitud fuera de RR-78';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    INSERT INTO ubicacion_geografica VALUES (90, 180, 0), (-90, -180, 0);

    /**
     * @brief Caso negativo: Se aceptó segunda ubicación para el hito.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO registra VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 90, 180, 0);
        RAISE EXCEPTION 'Se aceptó segunda ubicación para el hito';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó día fuera de RR-76.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO horario VALUES ('feriado', '08:00', '12:00');
        RAISE EXCEPTION 'Se aceptó día fuera de RR-76';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó cierre igual a apertura.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO horario VALUES ('lunes', '12:00', '12:00');
        RAISE EXCEPTION 'Se aceptó cierre igual a apertura';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó categoría inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO clasifica VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Inexistente');
        RAISE EXCEPTION 'Se aceptó categoría inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó tramo inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO se_ubica_en VALUES ('Patrimonio A', 'Municipio A', 'Parroquia A', 'Museo', 'Patrimonio A', 'Municipio A', 'Inexistente', 1);
        RAISE EXCEPTION 'Se aceptó tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    UPDATE parroquia SET nombre_parroquia = 'Parroquia B' WHERE nombre_estado = 'Patrimonio A';
    IF NOT EXISTS (SELECT 1 FROM registra WHERE nombre_estado = 'Patrimonio A' AND nombre_parroquia = 'Parroquia B' AND nombre_hito = 'Museo') THEN
        RAISE EXCEPTION 'No se propagó el cambio de parroquia';
    END IF;

    /**
     * @brief Caso negativo: Se eliminó parroquia con hitos.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM parroquia WHERE nombre_estado = 'Patrimonio A';
        RAISE EXCEPTION 'Se eliminó parroquia con hitos';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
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
\echo 'OK: patrimonio-hitos (estructuras)'

/**
 * @brief Reglas interrelacionales: los datos se cargan juntos y se
 * valida al confirmar.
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

    /**
     * @brief RR-13: no se permite crear un hito sin categoría.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-13:%.
     */
    BEGIN
        INSERT INTO hito VALUES ('Reglas H', 'A', 'P', 'Sin cat', 'Prueba', true, 'disponible', NULL);
        INSERT INTO registra VALUES ('Reglas H', 'A', 'P', 'Sin cat', 10, -66, 100);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-13 no impidió hito sin categoría';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-13: quitar todas las categorías se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-13:%.
     */
    BEGIN
        DELETE FROM clasifica WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-13 no impidió quitar todas las categorías';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-13:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-14: quitar la ubicación obligatoria se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-14:%.
     */
    BEGIN
        DELETE FROM registra WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-14 no impidió quitar ubicación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-14:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-75: hito no libre sin horarios.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-75:%.
     */
    BEGIN
        DELETE FROM abre WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-75 aceptó hito restringido sin horario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-75:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-75: hito libre no debe conservar horarios.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-75:%.
     */
    BEGIN
        UPDATE hito SET libre_acceso = true WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-75 aceptó hito libre con horario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-75:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-77: intervalos contiguos válidos, intervalos cruzados
     * no.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-77:%.
     */
    BEGIN
        INSERT INTO abre VALUES ('Reglas H', 'A', 'P', 'Museo', 'lunes', '11:00', '13:00');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-77 aceptó solapamiento';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-77:%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-79: no puede ubicarse en un tramo de otro municipio.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-79:%.
     */
    BEGIN
        UPDATE se_ubica_en SET municipio_tramo = 'B', nombre_via = 'Via B'
            WHERE estado_hito = 'Reglas H' AND nombre_hito = 'Museo';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-79 aceptó municipio distinto';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-79:%' THEN RAISE; END IF;
    END;

    /**
     * @brief La cascada cambia hito y tramo por caminos diferentes; el
     * resultado final es válido.
     */
    UPDATE municipio SET nombre_municipio = 'A renombrado' WHERE nombre_estado = 'Reglas H' AND nombre_municipio = 'A';
    SET CONSTRAINTS ALL IMMEDIATE;
    IF NOT EXISTS (SELECT 1 FROM se_ubica_en WHERE estado_hito = 'Reglas H'
                   AND municipio_hito = 'A renombrado' AND municipio_tramo = 'A renombrado') THEN
        RAISE EXCEPTION 'No se propagó municipio a ambos lados de SE_UBICA_EN';
    END IF;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Hito libre sin horario y sin tramo, con categoría y
     * ubicación, válido.
     */
    UPDATE hito SET libre_acceso = true WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
    DELETE FROM abre WHERE nombre_estado = 'Reglas H' AND nombre_hito = 'Museo';
    DELETE FROM se_ubica_en WHERE estado_hito = 'Reglas H' AND nombre_hito = 'Museo';
    DELETE FROM clasifica WHERE nombre_estado = 'Reglas H' AND denominacion = 'Cat 2';
    SET CONSTRAINTS ALL IMMEDIATE;
END
$$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: patrimonio-hitos (reglas interrelacionales)'