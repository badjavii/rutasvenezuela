-- ============================================================
/**
 * @file database/tests/movilidad-paradas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Verifica dominios, claves y participaciones obligatorias de
 * las paradas de transporte.
 *
 * @spec SDD-MR-02
 *
 * @test Verifica dominios, claves y participaciones obligatorias de las
 * paradas de transporte.
 *
 * @scenario Primera transacción: atributos, equipamiento, ubicación,
 * horarios, hitos cercanos y acciones referenciales. Segunda
 * transacción: restricciones diferidas de participación, coherencia de
 * horarios y estado de la vía.
 *
 * @expected Los valores permitidos y relaciones válidas se aceptan; se
 * rechazan duplicados, dominios inválidos, referencias inexistentes y
 * pérdida de asociaciones requeridas.
 *
 * @fixture fixtures/hitos-prueba.sql
 *
 * @restriction RR-104, RR-105, RR-20, RR-21, RR-31, RR-32, RR-33,
 * RR-101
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
 * @note La primera transacción comprueba restricciones inmediatas con
 * registros auxiliares incompletos y termina en ROLLBACK. La segunda
 * adelanta las verificaciones diferidas en los puntos expresos. El
 * bloqueo por rutas se cubre en movilidad-paradas-rutinas.sql y
 * rutas-gestion.sql.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/movilidad-paradas/spec.md
 *
 * @see database/03_reglas/movilidad-paradas.sql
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
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
DO $$
DECLARE
    v_valor text;
    v_codigo integer := 0;
BEGIN
    INSERT INTO estado VALUES ('Test PT');
    INSERT INTO municipio VALUES ('Test PT', 'Municipio A');
    PERFORM pg_temp.crear_hitos('Test PT', 'Municipio A', 'Parroquia A', 'Hito A');
    INSERT INTO ubicacion_geografica VALUES (10.491016, -66.902061, 900.50), (10.5, -66.9, 900);
    INSERT INTO horario VALUES ('lunes', '06:00', '12:00'), ('lunes', '14:00', '22:00');
    INSERT INTO via VALUES ('Test PT', 'Municipio A', 'Calle P', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test PT', 'Municipio A', 'Calle P', 'transporte público');
    INSERT INTO tramo VALUES ('Test PT', 'Municipio A', 'Calle P', 1, false, false),
                             ('Test PT', 'Municipio A', 'Calle P', 2, false, false);

    /**
     * @brief HU-16.1, criterios 2 y 3: una parada con todos sus datos.
     */
    INSERT INTO parada_transporte (codigo_terminal, nombre_parada, modalidad, tarifa_basica,
                                   nivel_adecuacion, estado_parada, frecuencia_paso, aforo_maximo)
        VALUES ('PT-001', 'Parada Uno', 'autobús', 10.50, 'alta', 'activa', 15, 40);

    /**
     * @brief HU-16.1, criterio 1: un código de terminal repetido se
     * rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-001', 'Otra', 'metro', 1, 'alta', 'activa', 5, 10);
        RAISE EXCEPTION 'Se aceptó un código de terminal repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief HU-16.1, criterio 2: los datos de la parada son
     * obligatorios.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', NULL, 'metro', 1, 'alta', 'activa', 5, 10);
        RAISE EXCEPTION 'Se aceptó una parada sin nombre';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una parada sin nivel de
     * adecuación.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'Sin nivel', 'metro', 1, NULL, 'activa', 5, 10);
        RAISE EXCEPTION 'Se aceptó una parada sin nivel de adecuación';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief RR-104: los tres estados y las cuatro modalidades se
     * aceptan, con sus tildes.
     */
    FOREACH v_valor IN ARRAY ARRAY['activa', 'en mantenimiento', 'fuera de servicio'] LOOP
        v_codigo := v_codigo + 1;
        INSERT INTO parada_transporte VALUES ('PT-E' || v_codigo, 'Estado', 'metro', 0, 'alta', v_valor, 5, 10);
    END LOOP;
    FOREACH v_valor IN ARRAY ARRAY['metro', 'autobús', 'embarcadero', 'transporte por cable'] LOOP
        v_codigo := v_codigo + 1;
        INSERT INTO parada_transporte VALUES ('PT-M' || v_codigo, 'Modalidad', v_valor, 0, 'alta', 'activa', 5, 10);
    END LOOP;

    /**
     * @brief Nivel de adecuación: baja, media o alta (acuerdo del
     * 02/12/2026, sección 8 de la spec).
     */
    FOREACH v_valor IN ARRAY ARRAY['baja', 'media', 'alta'] LOOP
        v_codigo := v_codigo + 1;
        INSERT INTO parada_transporte VALUES ('PT-N' || v_codigo, 'Nivel', 'metro', 0, v_valor, 'activa', 5, 10);
    END LOOP;

    /**
     * @brief Caso negativo: Se aceptó un nivel de adecuación fuera de
     * la lista.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'X', 'metro', 1, 'total', 'activa', 5, 10);
        RAISE EXCEPTION 'Se aceptó un nivel de adecuación fuera de la lista';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-104: otro estado, otra modalidad, tarifa negativa,
     * frecuencia o aforo no positivos.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'X', 'metro', 1, 'alta', 'cerrada', 5, 10);
        RAISE EXCEPTION 'Se aceptó un estado de parada fuera de RR-104';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una modalidad fuera de RR-104.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'X', 'tren', 1, 'alta', 'activa', 5, 10);
        RAISE EXCEPTION 'Se aceptó una modalidad fuera de RR-104';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una tarifa negativa (RR-104).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'X', 'metro', -0.01, 'alta', 'activa', 5, 10);
        RAISE EXCEPTION 'Se aceptó una tarifa negativa (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una frecuencia de paso no
     * positiva (RR-104).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'X', 'metro', 1, 'alta', 'activa', 0, 10);
        RAISE EXCEPTION 'Se aceptó una frecuencia de paso no positiva (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un aforo no positivo (RR-104).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PT-X', 'X', 'metro', 1, 'alta', 'activa', 5, 0);
        RAISE EXCEPTION 'Se aceptó un aforo no positivo (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-105 (HU-16.1, criterio 4): los seis equipamientos se
     * aceptan, una vez cada uno.
     */
    FOREACH v_valor IN ARRAY ARRAY['techo o marquesina', 'iluminación nocturna', 'taquilla', 'vigilancia',
                                   'estacionamiento de transferencia', 'resguardo de bicicletas'] LOOP
        INSERT INTO equipamiento_urbano VALUES ('PT-001', v_valor);
    END LOOP;

    /**
     * @brief Caso negativo: Se aceptó un equipamiento repetido en la
     * misma parada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO equipamiento_urbano VALUES ('PT-001', 'taquilla');
        RAISE EXCEPTION 'Se aceptó un equipamiento repetido en la misma parada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un equipamiento fuera de RR-105.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO equipamiento_urbano VALUES ('PT-001', 'ascensor');
        RAISE EXCEPTION 'Se aceptó un equipamiento fuera de RR-105';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un equipamiento de una parada
     * inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO equipamiento_urbano VALUES ('No existe', 'taquilla');
        RAISE EXCEPTION 'Se aceptó un equipamiento de una parada inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief HU-16.1, criterio 5: una ubicación por parada, con sus
     * tres valores (RR-20).
     */
    INSERT INTO se_localiza VALUES ('PT-001', 10.491016, -66.902061, 900.50);

    /**
     * @brief Caso negativo: Se aceptó una segunda ubicación para la
     * misma parada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO se_localiza VALUES ('PT-001', 10.5, -66.9, 900);
        RAISE EXCEPTION 'Se aceptó una segunda ubicación para la misma parada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una ubicación sin elevación
     * (RR-20).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO se_localiza VALUES ('PT-E1', 10.5, -66.9, NULL);
        RAISE EXCEPTION 'Se aceptó una ubicación sin elevación (RR-20)';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó la ubicación de una parada
     * inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO se_localiza VALUES ('No existe', 10.5, -66.9, 900);
        RAISE EXCEPTION 'Se aceptó la ubicación de una parada inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief HU-16.1, criterio 6: la parada está en un tramo que
     * existe, uno solo (RR-21).
     */
    INSERT INTO esta_en VALUES ('PT-001', 'Test PT', 'Municipio A', 'Calle P', 1);

    /**
     * @brief Caso negativo: Se aceptó un segundo tramo para la misma
     * parada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO esta_en VALUES ('PT-001', 'Test PT', 'Municipio A', 'Calle P', 2);
        RAISE EXCEPTION 'Se aceptó un segundo tramo para la misma parada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una parada sin número de tramo
     * (RR-21).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO esta_en VALUES ('PT-E1', 'Test PT', 'Municipio A', 'Calle P', NULL);
        RAISE EXCEPTION 'Se aceptó una parada sin número de tramo (RR-21)';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una parada en un tramo
     * inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO esta_en VALUES ('PT-E1', 'Test PT', 'Municipio A', 'Calle P', 9);
        RAISE EXCEPTION 'Se aceptó una parada en un tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief HU-16.1, criterio 2: horarios de la parada, y criterio 7:
     * hitos cercanos.
     */
    INSERT INTO funciona VALUES ('PT-001', 'lunes', '06:00', '12:00'),
                                ('PT-001', 'lunes', '14:00', '22:00');

    /**
     * @brief Caso negativo: Se aceptó un horario repetido en la misma
     * parada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO funciona VALUES ('PT-001', 'lunes', '06:00', '12:00');
        RAISE EXCEPTION 'Se aceptó un horario repetido en la misma parada';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    INSERT INTO cercana VALUES ('PT-001', 'Test PT', 'Municipio A', 'Parroquia A', 'Hito A');

    /**
     * @brief Caso negativo: Se aceptó un hito cercano repetido.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO cercana VALUES ('PT-001', 'Test PT', 'Municipio A', 'Parroquia A', 'Hito A');
        RAISE EXCEPTION 'Se aceptó un hito cercano repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief La ubicación, los horarios y los hitos cercanos son los
     * registrados en patrimonio-hitos (HU-16.1, criterios 2, 5 y 7).
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO se_localiza VALUES ('PT-E1', 1, 1, 1);
        RAISE EXCEPTION 'Se aceptó una ubicación no registrada';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un horario no registrado.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO funciona VALUES ('PT-001', 'martes', '06:00', '07:00');
        RAISE EXCEPTION 'Se aceptó un horario no registrado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un hito cercano inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO cercana VALUES ('PT-001', 'Test PT', 'Municipio A', 'Parroquia A', 'No existe');
        RAISE EXCEPTION 'Se aceptó un hito cercano inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Una ubicación o un horario que usa una parada no se
     * eliminan. PostgreSQL 18 lo reporta como restrict_violation; las
     * versiones anteriores, como foreign_key_violation.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM ubicacion_geografica WHERE latitud = 10.491016;
        RAISE EXCEPTION 'Se eliminó la ubicación de una parada';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se eliminó el horario de una parada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM horario WHERE dia_semana = 'lunes' AND hora_apertura = '06:00';
        RAISE EXCEPTION 'Se eliminó el horario de una parada';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Modificar hito (HU-10.3): renombrar el hito llega a las
     * paradas cercanas.
     */
    UPDATE hito SET nombre_hito = 'Hito A corregido' WHERE nombre_estado = 'Test PT' AND nombre_hito = 'Hito A';
    IF NOT EXISTS (SELECT 1 FROM cercana WHERE codigo_terminal = 'PT-001' AND nombre_hito = 'Hito A corregido') THEN
        RAISE EXCEPTION 'El cambio de nombre del hito no llegó a las paradas cercanas';
    END IF;

    /**
     * @brief HU-16.3, criterio 2: cambiar el código de terminal llega a
     * todos sus datos.
     */
    UPDATE parada_transporte SET codigo_terminal = 'PT-001A' WHERE codigo_terminal = 'PT-001';
    IF (SELECT count(*) FROM equipamiento_urbano WHERE codigo_terminal = 'PT-001A') <> 6
       OR NOT EXISTS (SELECT 1 FROM se_localiza WHERE codigo_terminal = 'PT-001A')
       OR NOT EXISTS (SELECT 1 FROM esta_en WHERE codigo_terminal = 'PT-001A')
       OR (SELECT count(*) FROM funciona WHERE codigo_terminal = 'PT-001A') <> 2
       OR NOT EXISTS (SELECT 1 FROM cercana WHERE codigo_terminal = 'PT-001A') THEN
        RAISE EXCEPTION 'El cambio de código de terminal no se propagó a los datos de la parada';
    END IF;

    /**
     * @brief Renombrar la vía llega al tramo de la parada (ON UPDATE
     * CASCADE en cadena).
     */
    UPDATE via SET nombre_via = 'Calle P corregida' WHERE nombre_via = 'Calle P';
    IF NOT EXISTS (SELECT 1 FROM esta_en WHERE codigo_terminal = 'PT-001A' AND nombre_via = 'Calle P corregida') THEN
        RAISE EXCEPTION 'El cambio de nombre de la vía no llegó a esta_en';
    END IF;

    /**
     * @brief HU-35.4 y HU-15.4, criterio 2: un tramo o una vía con
     * paradas no se eliminan. PostgreSQL 18 lo reporta como
     * restrict_violation; las versiones anteriores, como
     * foreign_key_violation.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM tramo WHERE nombre_via = 'Calle P corregida' AND numero_tramo = 1;
        RAISE EXCEPTION 'Se eliminó un tramo con paradas';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se eliminó una vía con paradas.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM via WHERE nombre_via = 'Calle P corregida';
        RAISE EXCEPTION 'Se eliminó una vía con paradas';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Eliminar hito, criterio 1: un hito que no está en rutas se
     * elimina aunque tenga paradas cercanas, y deja de ser cercano.
     * Antes se quitan su categoría y su ubicación, como lo hará la
     * rutina de eliminar (spec de patrimonio-hitos).
     */
    PERFORM pg_temp.crear_hitos('Test PT', 'Municipio A', 'Parroquia A', 'Hito B');
    INSERT INTO cercana VALUES ('PT-001A', 'Test PT', 'Municipio A', 'Parroquia A', 'Hito B');
    DELETE FROM clasifica WHERE nombre_estado = 'Test PT' AND nombre_hito = 'Hito B';
    DELETE FROM registra WHERE nombre_estado = 'Test PT' AND nombre_hito = 'Hito B';
    DELETE FROM hito WHERE nombre_estado = 'Test PT' AND nombre_hito = 'Hito B';
    IF EXISTS (SELECT 1 FROM cercana WHERE nombre_hito = 'Hito B') THEN
        RAISE EXCEPTION 'Eliminar un hito no lo quitó de las paradas cercanas';
    END IF;

    /**
     * @brief HU-16.4, criterio 1: eliminar la parada elimina sus datos.
     */
    DELETE FROM parada_transporte WHERE codigo_terminal = 'PT-001A';
    IF EXISTS (SELECT 1 FROM equipamiento_urbano WHERE codigo_terminal = 'PT-001A')
       OR EXISTS (SELECT 1 FROM se_localiza WHERE codigo_terminal = 'PT-001A')
       OR EXISTS (SELECT 1 FROM esta_en WHERE codigo_terminal = 'PT-001A')
       OR EXISTS (SELECT 1 FROM funciona WHERE codigo_terminal = 'PT-001A')
       OR EXISTS (SELECT 1 FROM cercana WHERE codigo_terminal = 'PT-001A') THEN
        RAISE EXCEPTION 'Eliminar una parada no eliminó sus datos';
    END IF;
END
$$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: movilidad-paradas (estructuras y claves)'

/**
 * @brief RR-31, RR-32 y RR-33 se verifican al confirmar la transacción
 * (sección 8 de la spec); la prueba lo adelanta con SET CONSTRAINTS ALL
 * IMMEDIATE, como en movilidad-vias-y-tramos. RR-101 y la vía
 * habilitada se verifican al escribir.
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
    INSERT INTO estado VALUES ('Test PR');
    INSERT INTO municipio VALUES ('Test PR', 'Municipio A');
    INSERT INTO ubicacion_geografica VALUES (10.5, -66.9, 900);
    INSERT INTO horario VALUES ('lunes', '08:00', '12:00'), ('martes', '08:00', '12:00'),
                               ('lunes', '11:00', '14:00'), ('lunes', '09:00', '10:00'),
                               ('lunes', '12:00', '14:00'), ('martes', '11:00', '14:00'),
                               ('lunes', '07:00', '14:00');
    INSERT INTO via VALUES ('Test PR', 'Municipio A', 'Abierta', 'calle', 'asfalto', 'habilitada'),
                           ('Test PR', 'Municipio A', 'Cerrada', 'calle', 'asfalto', 'cierre total por mantenimiento');
    INSERT INTO via_modo VALUES ('Test PR', 'Municipio A', 'Abierta', 'a pie'),
                                ('Test PR', 'Municipio A', 'Cerrada', 'a pie');
    INSERT INTO tramo VALUES ('Test PR', 'Municipio A', 'Abierta', 1, false, false),
                             ('Test PR', 'Municipio A', 'Abierta', 2, false, false),
                             ('Test PR', 'Municipio A', 'Cerrada', 1, false, false);

    /**
     * @brief HU-16.1: la parada, su ubicación, su tramo y sus horarios
     * van en la misma transacción.
     */
    INSERT INTO parada_transporte VALUES ('PR-1', 'Completa', 'metro', 1, 'alta', 'activa', 5, 10);
    INSERT INTO se_localiza VALUES ('PR-1', 10.5, -66.9, 900);
    INSERT INTO esta_en VALUES ('PR-1', 'Test PR', 'Municipio A', 'Abierta', 1);
    INSERT INTO funciona VALUES ('PR-1', 'lunes', '08:00', '12:00'),
                                ('PR-1', 'martes', '08:00', '12:00');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-31: una parada sin ubicación se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-31%.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PR-2', 'Sin ubicación', 'metro', 1, 'alta', 'activa', 5, 10);
        INSERT INTO esta_en VALUES ('PR-2', 'Test PR', 'Municipio A', 'Abierta', 1);
        INSERT INTO funciona VALUES ('PR-2', 'lunes', '08:00', '12:00');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una parada sin ubicación (RR-31)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-31%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-32: una parada sin tramo se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-32%.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PR-2', 'Sin tramo', 'metro', 1, 'alta', 'activa', 5, 10);
        INSERT INTO se_localiza VALUES ('PR-2', 10.5, -66.9, 900);
        INSERT INTO funciona VALUES ('PR-2', 'lunes', '08:00', '12:00');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una parada sin tramo (RR-32)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-32%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-33: una parada sin horarios se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-33%.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PR-2', 'Sin horario', 'metro', 1, 'alta', 'activa', 5, 10);
        INSERT INTO se_localiza VALUES ('PR-2', 10.5, -66.9, 900);
        INSERT INTO esta_en VALUES ('PR-2', 'Test PR', 'Municipio A', 'Abierta', 1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una parada sin horarios (RR-33)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-33%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-31, RR-32 y RR-33: quitar la ubicación, el tramo o el
     * último horario se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-31%.
     */
    BEGIN
        DELETE FROM se_localiza WHERE codigo_terminal = 'PR-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitó la ubicación de una parada (RR-31)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-31%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Se quitó el tramo de una parada (RR-32).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-32%.
     */
    BEGIN
        DELETE FROM esta_en WHERE codigo_terminal = 'PR-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitó el tramo de una parada (RR-32)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-32%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Se quitaron todos los horarios de una
     * parada (RR-33).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-33%.
     */
    BEGIN
        DELETE FROM funciona WHERE codigo_terminal = 'PR-1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitaron todos los horarios de una parada (RR-33)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-33%' THEN RAISE; END IF;
    END;

    /**
     * @brief Quitar un horario cuando quedan otros sí se acepta.
     */
    DELETE FROM funciona WHERE codigo_terminal = 'PR-1' AND dia_semana = 'martes';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-101: dos horarios del mismo día que se cruzan se
     * rechazan.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-101%.
     */
    BEGIN
        INSERT INTO funciona VALUES ('PR-1', 'lunes', '11:00', '14:00');
        RAISE EXCEPTION 'Se aceptaron dos horarios que se cruzan (RR-101)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-101%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Se aceptó un horario dentro de otro
     * (RR-101).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-101%.
     */
    BEGIN
        INSERT INTO funciona VALUES ('PR-1', 'lunes', '09:00', '10:00');
        RAISE EXCEPTION 'Se aceptó un horario dentro de otro (RR-101)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-101%' THEN RAISE; END IF;
    END;

    /**
     * @brief Que uno empiece cuando el otro cierra no es cruzarse (≤ en
     * la RR), y otro día tampoco.
     */
    INSERT INTO funciona VALUES ('PR-1', 'lunes', '12:00', '14:00'),
                                ('PR-1', 'martes', '11:00', '14:00');

    /**
     * @brief Modificar un horario para que se cruce también se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-101%.
     */
    BEGIN
        UPDATE funciona SET hora_apertura = '07:00'
            WHERE codigo_terminal = 'PR-1' AND dia_semana = 'lunes' AND hora_apertura = '12:00';
        RAISE EXCEPTION 'Se aceptó modificar un horario para que se cruce (RR-101)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-101%' THEN RAISE; END IF;
    END;

    /**
     * @brief HU-16.1, criterio 6, y HU-16.3, criterio 3: la parada está
     * en una vía habilitada.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón %habilitada%.
     */
    BEGIN
        INSERT INTO parada_transporte VALUES ('PR-3', 'En vía cerrada', 'metro', 1, 'alta', 'activa', 5, 10);
        INSERT INTO esta_en VALUES ('PR-3', 'Test PR', 'Municipio A', 'Cerrada', 1);
        RAISE EXCEPTION 'Se aceptó una parada en una vía cerrada';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%habilitada%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Se aceptó mover una parada a una vía
     * cerrada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón %habilitada%.
     */
    BEGIN
        UPDATE esta_en SET nombre_via = 'Cerrada' WHERE codigo_terminal = 'PR-1';
        RAISE EXCEPTION 'Se aceptó mover una parada a una vía cerrada';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE '%habilitada%' THEN RAISE; END IF;
    END;

    /**
     * @brief Cambiar de tramo dentro de una vía habilitada se acepta.
     */
    UPDATE esta_en SET numero_tramo = 2 WHERE codigo_terminal = 'PR-1';

    /**
     * @brief Si la vía se cierra después, la parada se conserva
     * (sección 8 de la spec).
     */
    UPDATE via SET estado_via = 'cierre total por mantenimiento' WHERE nombre_via = 'Abierta';

    /**
     * @brief Y la vía cerrada se puede renombrar: el cambio llega a
     * esta_en por ON UPDATE CASCADE y no es un cambio de tramo de la
     * parada (HU-15.3).
     */
    UPDATE via SET nombre_via = 'Abierta renombrada' WHERE nombre_via = 'Abierta';
    IF NOT EXISTS (SELECT 1 FROM esta_en WHERE codigo_terminal = 'PR-1' AND nombre_via = 'Abierta renombrada') THEN
        RAISE EXCEPTION 'Renombrar una vía cerrada no llegó a sus paradas';
    END IF;

    /**
     * @brief HU-16.4, criterio 1: eliminar la parada con todos sus
     * datos se acepta.
     */
    DELETE FROM parada_transporte WHERE codigo_terminal = 'PR-1';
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
\echo 'OK: movilidad-paradas (RR-31, RR-32, RR-33, RR-101 y vía habilitada)'