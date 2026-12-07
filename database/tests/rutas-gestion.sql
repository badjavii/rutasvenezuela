-- ============================================================
/**
 * @file database/tests/rutas-gestion.sql
 *
 * @brief Comprueba la integridad de las especializaciones y secuencias
 * de rutas.
 *
 * @spec SDD-MR-04
 *
 * @test Comprueba la integridad de las especializaciones y secuencias
 * de rutas.
 *
 * @scenario Primera transacción: dominios, claves, autoría, referencias
 * y propagación de cambios. Segunda transacción: rutas completas y
 * ensayos de restricciones diferidas de especialización, participación
 * y orden.
 *
 * @expected Se aceptan las relaciones válidas y se rechazan los casos
 * incompatibles con las reglas comprobadas; las modificaciones de clave
 * conservan las referencias.
 *
 * @fixture fixtures/visitantes-prueba.sql, fixtures/hitos-prueba.sql
 *
 * @restriction RR-106, RR-108, RR-22, RR-34, RR-35, RR-36, RR-109,
 * RR-110, RR-111, RR-107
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
 * @note La primera transacción contiene registros deliberadamente
 * incompletos para probar restricciones inmediatas; se revierte sin
 * confirmar todas las participaciones. Las referencias entrantes de
 * otras capacidades se prueban en sus propios archivos.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/rutas-gestion/spec.md
 *
 * @see database/03_reglas/rutas-gestion.sql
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
 * @brief Incluir fixtures/visitantes-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/visitantes-prueba.sql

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
BEGIN
    INSERT INTO estado VALUES ('Test RG');
    INSERT INTO municipio VALUES ('Test RG', 'Municipio A'), ('Test RG', 'Municipio B');
    PERFORM pg_temp.crear_hitos('Test RG', 'Municipio A', 'Parroquia A', 'Hito 1');
    PERFORM pg_temp.crear_hitos('Test RG', 'Municipio B', 'Parroquia B', 'Hito 3');
    INSERT INTO parada_transporte VALUES ('RG-P1', 'Parada', 'metro', 1, 'alta', 'activa', 5, 10);

    /**
     * @brief HU-17.1, criterio 4: una ruta con duración, mejor horario
     * de inicio y dificultad.
     */
    INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta,
                                duracion_estimada, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Test RG', 'Municipio A', 'Ruta Uno', 120, '08:00', 'media');
    INSERT INTO ruta_fija VALUES ('Test RG', 'Municipio A', 'Ruta Uno');

    /**
     * @brief HU-17.1, criterio 5, y HU-25.1, criterio 4: mismo nombre
     * en el mismo municipio se rechaza...
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio A', 'Ruta Uno', 60, '09:00', 'baja');
        RAISE EXCEPTION 'Se aceptó una ruta repetida en el mismo municipio';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief ...y en otro municipio se acepta.
     */
    INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio B', 'Ruta Uno', 60, '09:00', 'baja');

    /**
     * @brief Caso negativo: Se aceptó una ruta en un municipio
     * inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RG', 'Inexistente', 'Ruta Sola', 60, '09:00', 'baja');
        RAISE EXCEPTION 'Se aceptó una ruta en un municipio inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief HU-25.1, criterio 5: la dinámica puede dejar en blanco
     * duración, horario y dificultad.
     */
    INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio A', 'Mi ruta', NULL, NULL, NULL);
    INSERT INTO ruta_dinamica VALUES ('Test RG', 'Municipio A', 'Mi ruta', 'privada', 'a pie');

    /**
     * @brief Nivel de dificultad: baja, media o alta (acuerdo del
     * 02/12/2026, sección 8 de la spec); la ruta dinámica puede dejarlo
     * en blanco (arriba).
     */
    INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio B', 'Ruta Alta', 60, '09:00', 'alta');
    INSERT INTO ruta_fija VALUES ('Test RG', 'Municipio B', 'Ruta Alta');

    /**
     * @brief Caso negativo: Se aceptó un nivel de dificultad fuera de
     * la lista.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio A', 'Ruta Extrema', 60, '09:00', 'extrema');
        RAISE EXCEPTION 'Se aceptó un nivel de dificultad fuera de la lista';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-106: la duración, si la hay, es positiva.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio A', 'Duración cero', 0, '09:00', 'baja');
        RAISE EXCEPTION 'Se aceptó una duración estimada no positiva (RR-106)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-106 (HU-25.1, criterios 1 y 3): visibilidad y
     * preferencia de transporte.
     */
    FOREACH v_valor IN ARRAY ARRAY['privada', 'pública'] LOOP
        INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio B', 'Visible ' || v_valor, NULL, NULL, NULL);
        INSERT INTO ruta_dinamica VALUES ('Test RG', 'Municipio B', 'Visible ' || v_valor, v_valor, 'a pie');
    END LOOP;
    FOREACH v_valor IN ARRAY ARRAY['a pie', 'bicicleta', 'transporte público', 'vehículo adaptado'] LOOP
        INSERT INTO ruta_turistica VALUES ('Test RG', 'Municipio B', 'Prefiere ' || v_valor, NULL, NULL, NULL);
        INSERT INTO ruta_dinamica VALUES ('Test RG', 'Municipio B', 'Prefiere ' || v_valor, 'pública', v_valor);
    END LOOP;

    /**
     * @brief Caso negativo: Se aceptó una visibilidad fuera de RR-106.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ruta_dinamica VALUES ('Test RG', 'Municipio B', 'Ruta Uno', 'oculta', 'a pie');
        RAISE EXCEPTION 'Se aceptó una visibilidad fuera de RR-106';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una preferencia de transporte
     * fuera de RR-106.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO ruta_dinamica VALUES ('Test RG', 'Municipio B', 'Ruta Uno', 'pública', 'avión');
        RAISE EXCEPTION 'Se aceptó una preferencia de transporte fuera de RR-106';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-22: la ruta dinámica la crea un visitante, que no puede
     * faltar.
     */
    INSERT INTO crea VALUES ('Test RG', 'Municipio A', 'Mi ruta', 'V-1');

    /**
     * @brief Caso negativo: Se aceptó una ruta dinámica sin creador
     * (RR-22).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO crea VALUES ('Test RG', 'Municipio B', 'Visible privada', NULL);
        RAISE EXCEPTION 'Se aceptó una ruta dinámica sin creador (RR-22)';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un segundo creador para la misma
     * ruta.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO crea VALUES ('Test RG', 'Municipio A', 'Mi ruta', 'V-2');
        RAISE EXCEPTION 'Se aceptó un segundo creador para la misma ruta';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó el creador de una ruta que no es
     * dinámica.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO crea VALUES ('Test RG', 'Municipio A', 'Ruta Uno', 'V-1');
        RAISE EXCEPTION 'Se aceptó el creador de una ruta que no es dinámica';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief El creador es un visitante registrado.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO crea VALUES ('Test RG', 'Municipio B', 'Visible privada', 'V-9');
        RAISE EXCEPTION 'Se aceptó un creador que no es un visitante registrado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Eliminar visitante, criterio 2: un visitante con rutas
     * propias no se elimina. Antes se quita su cuenta, como lo hará la
     * rutina de eliminar. PostgreSQL 18 lo reporta como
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
        DELETE FROM cuenta_visitante WHERE cedula_pasaporte = 'V-1';
        DELETE FROM visitante WHERE cedula_pasaporte = 'V-1';
        RAISE EXCEPTION 'Se eliminó un visitante con rutas propias';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Cambiar la cédula del visitante llega al creador de sus
     * rutas.
     */
    UPDATE visitante SET cedula_pasaporte = 'V-1B' WHERE cedula_pasaporte = 'V-1';
    IF NOT EXISTS (SELECT 1 FROM crea WHERE nombre_ruta = 'Mi ruta' AND cedula_pasaporte = 'V-1B') THEN
        RAISE EXCEPTION 'El cambio de cédula no llegó al creador de la ruta';
    END IF;
    UPDATE visitante SET cedula_pasaporte = 'V-1' WHERE cedula_pasaporte = 'V-1B';

    /**
     * @brief HU-17.1, criterio 1: secuencia de hitos (conforma) y
     * paradas (usa) con su orden.
     */
    INSERT INTO conforma (estado_ruta, municipio_ruta, nombre_ruta,
                          estado_hito, municipio_hito, parroquia_hito, nombre_hito, orden)
        VALUES ('Test RG', 'Municipio A', 'Ruta Uno', 'Test RG', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
               ('Test RG', 'Municipio A', 'Ruta Uno', 'Test RG', 'Municipio B', 'Parroquia B', 'Hito 3', 3);
    INSERT INTO usa (codigo_terminal, nombre_estado, nombre_municipio, nombre_ruta, orden)
        VALUES ('RG-P1', 'Test RG', 'Municipio A', 'Ruta Uno', 2);

    /**
     * @brief RR-108: todo orden es positivo.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO conforma VALUES ('Test RG', 'Municipio A', 'Ruta Uno',
                                     'Test RG', 'Municipio A', 'Parroquia A', 'Hito 0', 0);
        RAISE EXCEPTION 'Se aceptó un hito con orden 0 (RR-108)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una parada con orden 0 (RR-108).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        INSERT INTO usa VALUES ('RG-P1', 'Test RG', 'Municipio B', 'Ruta Uno', 0);
        RAISE EXCEPTION 'Se aceptó una parada con orden 0 (RR-108)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una parada inexistente en una
     * ruta.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO usa VALUES ('No existe', 'Test RG', 'Municipio A', 'Ruta Uno', 4);
        RAISE EXCEPTION 'Se aceptó una parada inexistente en una ruta';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un hito en una ruta inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO conforma VALUES ('Test RG', 'Municipio A', 'No existe',
                                     'Test RG', 'Municipio A', 'Parroquia A', 'Hito 1', 1);
        RAISE EXCEPTION 'Se aceptó un hito en una ruta inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un hito inexistente en una ruta.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO conforma VALUES ('Test RG', 'Municipio A', 'Ruta Uno',
                                     'Test RG', 'Municipio A', 'Parroquia A', 'No existe', 5);
        RAISE EXCEPTION 'Se aceptó un hito inexistente en una ruta';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Eliminar hito, criterio 2: un hito que forma parte de una
     * ruta no se elimina. Antes se quitan su categoría y su ubicación,
     * como lo hará la rutina de eliminar.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM clasifica WHERE nombre_estado = 'Test RG' AND nombre_hito = 'Hito 1';
        DELETE FROM registra WHERE nombre_estado = 'Test RG' AND nombre_hito = 'Hito 1';
        DELETE FROM hito WHERE nombre_estado = 'Test RG' AND nombre_hito = 'Hito 1';
        RAISE EXCEPTION 'Se eliminó un hito que forma parte de una ruta';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Modificar hito (HU-10.3): renombrar el hito llega a las
     * rutas que lo incluyen.
     */
    UPDATE hito SET nombre_hito = 'Hito 1 corregido' WHERE nombre_estado = 'Test RG' AND nombre_hito = 'Hito 1';
    IF NOT EXISTS (SELECT 1 FROM conforma WHERE nombre_ruta = 'Ruta Uno' AND nombre_hito = 'Hito 1 corregido') THEN
        RAISE EXCEPTION 'El cambio de nombre del hito no llegó a la ruta';
    END IF;

    /**
     * @brief HU-16.4, criterio 2: una parada que forma parte de una
     * ruta no se elimina. PostgreSQL 18 lo reporta como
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
        DELETE FROM parada_transporte WHERE codigo_terminal = 'RG-P1';
        RAISE EXCEPTION 'Se eliminó una parada que forma parte de una ruta';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Un municipio con rutas no se elimina (ON DELETE RESTRICT).
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM municipio WHERE nombre_estado = 'Test RG' AND nombre_municipio = 'Municipio B';
        RAISE EXCEPTION 'Se eliminó un municipio con rutas';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief HU-17.3, criterio 1: renombrar la ruta llega a su tipo y
     * su secuencia.
     */
    UPDATE ruta_turistica SET nombre_ruta = 'Ruta Uno corregida'
        WHERE nombre_municipio = 'Municipio A' AND nombre_ruta = 'Ruta Uno';
    IF NOT EXISTS (SELECT 1 FROM ruta_fija WHERE nombre_ruta = 'Ruta Uno corregida')
       OR (SELECT count(*) FROM conforma WHERE nombre_ruta = 'Ruta Uno corregida') <> 2
       OR NOT EXISTS (SELECT 1 FROM usa WHERE nombre_ruta = 'Ruta Uno corregida') THEN
        RAISE EXCEPTION 'El cambio de nombre de la ruta no se propagó';
    END IF;

    /**
     * @brief HU-17.4, criterio 1, y HU-25.4, criterio 2: eliminar la
     * ruta elimina sus datos.
     */
    DELETE FROM ruta_turistica WHERE nombre_municipio = 'Municipio A';
    IF EXISTS (SELECT 1 FROM ruta_fija WHERE nombre_municipio = 'Municipio A')
       OR EXISTS (SELECT 1 FROM ruta_dinamica WHERE nombre_municipio = 'Municipio A')
       OR EXISTS (SELECT 1 FROM conforma WHERE municipio_ruta = 'Municipio A')
       OR EXISTS (SELECT 1 FROM usa WHERE nombre_municipio = 'Municipio A')
       OR EXISTS (SELECT 1 FROM crea WHERE nombre_municipio = 'Municipio A') THEN
        RAISE EXCEPTION 'Eliminar una ruta no eliminó sus datos';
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
\echo 'OK: rutas-gestion (estructuras y claves)'

/**
 * @brief Reglas que se verifican al confirmar (sección 8 de la spec).
 * La prueba lo adelanta con SET CONSTRAINTS ALL IMMEDIATE, como en
 * movilidad-vias-y-tramos.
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
 * @brief Incluir fixtures/visitantes-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/visitantes-prueba.sql

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
DO $$
BEGIN
    INSERT INTO estado VALUES ('Test RS');
    INSERT INTO municipio VALUES ('Test RS', 'Municipio A'), ('Test RS', 'Municipio B');
    PERFORM pg_temp.crear_hitos('Test RS', 'Municipio A', 'Parroquia A',
                                'Hito 1', 'Hito 2', 'Hito 3', 'Hito 4', 'Hito 5', 'Hito 9');
    PERFORM pg_temp.crear_hitos('Test RS', 'Municipio B', 'Parroquia B', 'Hito 2');

    /**
     * @brief Catálogos compartidos: pueden venir ya de los datos de
     * demostración (05_datos).
     */
    INSERT INTO ubicacion_geografica VALUES (10.5, -66.9, 900), (10.6, -66.8, 900) ON CONFLICT DO NOTHING;
    INSERT INTO horario VALUES ('lunes', '06:00', '22:00') ON CONFLICT DO NOTHING;
    INSERT INTO via VALUES ('Test RS', 'Municipio A', 'Calle R', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test RS', 'Municipio A', 'Calle R', 'a pie');
    INSERT INTO tramo VALUES ('Test RS', 'Municipio A', 'Calle R', 1, false, false);
    INSERT INTO parada_transporte VALUES ('RS-P1', 'Parada 1', 'metro', 1, 'alta', 'activa', 5, 10),
                                         ('RS-P2', 'Parada 2', 'metro', 1, 'alta', 'activa', 5, 10);
    INSERT INTO se_localiza VALUES ('RS-P1', 10.5, -66.9, 900), ('RS-P2', 10.6, -66.8, 900);
    INSERT INTO esta_en VALUES ('RS-P1', 'Test RS', 'Municipio A', 'Calle R', 1),
                               ('RS-P2', 'Test RS', 'Municipio A', 'Calle R', 1);
    INSERT INTO funciona VALUES ('RS-P1', 'lunes', '06:00', '22:00'), ('RS-P2', 'lunes', '06:00', '22:00');

    /**
     * @brief HU-17.1: una ruta fija completa: hito 1, parada 2, hito 3,
     * parada 4, hito 5.
     */
    INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Fija', 90, '08:00', 'baja');
    INSERT INTO ruta_fija VALUES ('Test RS', 'Municipio A', 'Fija');
    INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Fija', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                ('Test RS', 'Municipio A', 'Fija', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 3', 3),
                                ('Test RS', 'Municipio A', 'Fija', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 5', 5);
    INSERT INTO usa VALUES ('RS-P1', 'Test RS', 'Municipio A', 'Fija', 2),
                           ('RS-P2', 'Test RS', 'Municipio A', 'Fija', 4);

    /**
     * @brief HU-25.1: una ruta dinámica completa, con su creador y sin
     * duración ni dificultad.
     */
    INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Dinámica', NULL, NULL, NULL);
    INSERT INTO ruta_dinamica VALUES ('Test RS', 'Municipio A', 'Dinámica', 'pública', 'a pie');
    INSERT INTO crea VALUES ('Test RS', 'Municipio A', 'Dinámica', 'V-1');
    INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Dinámica', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                ('Test RS', 'Municipio A', 'Dinámica', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief HU-17.3, criterio 1: cambiar la secuencia renumerando
     * dentro de la transacción. Hito 5 → 6 y parada 4 → 5 deja un hueco
     * en 4 hasta insertar el nuevo hito.
     */
    UPDATE conforma SET orden = 6 WHERE nombre_ruta = 'Fija' AND orden = 5;
    UPDATE usa SET orden = 5 WHERE nombre_ruta = 'Fija' AND orden = 4;
    INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Fija', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 4', 4);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief RR-35: una ruta que no es ni fija ni dinámica se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-35%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Sin tipo', 60, '08:00', 'baja');
        INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Sin tipo', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                    ('Test RS', 'Municipio A', 'Sin tipo', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una ruta que no es fija ni dinámica (RR-35)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-35%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-35: ni las dos a la vez.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-35%.
     */
    BEGIN
        INSERT INTO ruta_dinamica VALUES ('Test RS', 'Municipio A', 'Fija', 'pública', 'a pie');
        INSERT INTO crea VALUES ('Test RS', 'Municipio A', 'Fija', 'V-1');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una ruta fija y dinámica a la vez (RR-35)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-35%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-35: quitarle el tipo a una ruta también se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-35%.
     */
    BEGIN
        DELETE FROM ruta_fija WHERE nombre_ruta = 'Fija';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se dejó una ruta sin tipo (RR-35)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-35%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-36: una ruta dinámica sin creador se rechaza.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-36%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Huérfana', NULL, NULL, NULL);
        INSERT INTO ruta_dinamica VALUES ('Test RS', 'Municipio A', 'Huérfana', 'privada', 'a pie');
        INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Huérfana', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                    ('Test RS', 'Municipio A', 'Huérfana', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una ruta dinámica sin creador (RR-36)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-36%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Se quitó el creador de una ruta dinámica
     * (RR-36).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-36%.
     */
    BEGIN
        DELETE FROM crea WHERE nombre_ruta = 'Dinámica';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se quitó el creador de una ruta dinámica (RR-36)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-36%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-107 (HU-17.1 y HU-17.3, criterio 4): la ruta fija tiene
     * duración, horario y dificultad.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-107%.
     */
    BEGIN
        UPDATE ruta_turistica SET mejor_horario_inicio = NULL WHERE nombre_ruta = 'Fija';
        RAISE EXCEPTION 'Se aceptó una ruta fija sin mejor horario de inicio (RR-107)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-107%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Se aceptó una ruta fija sin duración
     * (RR-107).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-107%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Fija incompleta', NULL, '08:00', 'baja');
        INSERT INTO ruta_fija VALUES ('Test RS', 'Municipio A', 'Fija incompleta');
        RAISE EXCEPTION 'Se aceptó una ruta fija sin duración (RR-107)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-107%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-34 (HU-17.1, criterio 2): una ruta sin hitos se
     * rechaza...
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-34%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Sin hitos', 60, '08:00', 'baja');
        INSERT INTO ruta_fija VALUES ('Test RS', 'Municipio A', 'Sin hitos');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una ruta sin hitos (RR-34)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-34%' THEN RAISE; END IF;
    END;

    /**
     * @brief ...una con un solo hito también...
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-34%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Un hito', 60, '08:00', 'baja');
        INSERT INTO ruta_fija VALUES ('Test RS', 'Municipio A', 'Un hito');
        INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Un hito', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 1);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una ruta con un solo hito (RR-34)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-34%' THEN RAISE; END IF;
    END;

    /**
     * @brief ...y también quitarle hitos hasta dejarle uno (HU-25.3,
     * criterio 4).
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-34%.
     */
    BEGIN
        DELETE FROM conforma WHERE nombre_ruta = 'Dinámica' AND orden = 2;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se dejó una ruta con un solo hito (RR-34)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-34%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-108 (HU-17.1, criterio 3): dos hitos con el mismo orden
     * se rechazan...
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Dinámica', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 9', 2);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptaron dos hitos con el mismo orden (RR-108)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief ...dos paradas con el mismo orden...
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        UPDATE usa SET orden = 2 WHERE nombre_ruta = 'Fija' AND codigo_terminal = 'RS-P2';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptaron dos paradas con el mismo orden (RR-108)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief ...y un hito y una parada con el mismo orden.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-108%.
     */
    BEGIN
        UPDATE usa SET orden = 3 WHERE nombre_ruta = 'Fija' AND codigo_terminal = 'RS-P1';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptaron un hito y una parada con el mismo orden (RR-108)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-108%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-109: la secuencia empieza en 1 con un hito...
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-109%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio A', 'Empieza en parada', 60, '08:00', 'baja');
        INSERT INTO ruta_fija VALUES ('Test RS', 'Municipio A', 'Empieza en parada');
        INSERT INTO usa VALUES ('RS-P1', 'Test RS', 'Municipio A', 'Empieza en parada', 1);
        INSERT INTO conforma VALUES ('Test RS', 'Municipio A', 'Empieza en parada', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 2),
                                    ('Test RS', 'Municipio A', 'Empieza en parada', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 2', 3);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una secuencia que empieza con una parada (RR-109)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-109%' THEN RAISE; END IF;
    END;

    /**
     * @brief ...y no deja huecos.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-109%.
     */
    BEGIN
        UPDATE conforma SET orden = 7 WHERE nombre_ruta = 'Fija' AND orden = 6;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una secuencia con un hueco (RR-109)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-109%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-110 (HU-17.1, criterio 1): una parada no puede ser el
     * destino.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-110%.
     */
    BEGIN
        INSERT INTO usa VALUES ('RS-P1', 'Test RS', 'Municipio A', 'Dinámica', 3);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una parada sin hito después (RR-110)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-110%' THEN RAISE; END IF;
    END;

    /**
     * @brief RR-111: el hito de orden 1 (origen) está en el municipio
     * de la ruta.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-111%.
     */
    BEGIN
        INSERT INTO ruta_turistica VALUES ('Test RS', 'Municipio B', 'Origen ajeno', 60, '08:00', 'baja');
        INSERT INTO ruta_fija VALUES ('Test RS', 'Municipio B', 'Origen ajeno');
        INSERT INTO conforma VALUES ('Test RS', 'Municipio B', 'Origen ajeno', 'Test RS', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                    ('Test RS', 'Municipio B', 'Origen ajeno', 'Test RS', 'Municipio B', 'Parroquia B', 'Hito 2', 2);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó un origen fuera del municipio de la ruta (RR-111)';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-111%' THEN RAISE; END IF;
    END;

    /**
     * @brief Renombrar una ruta lleva consigo su tipo, su creador y su
     * secuencia, y se acepta.
     */
    UPDATE ruta_turistica SET nombre_ruta = 'Dinámica renombrada' WHERE nombre_ruta = 'Dinámica';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief HU-33.3 (renombrar el municipio, con RR-111 al confirmar)
     * se prueba en HU-17.4, criterio 1, y HU-25.4, criterio 2: eliminar
     * las rutas con sus datos se acepta.
     */
    DELETE FROM ruta_turistica WHERE nombre_estado = 'Test RS';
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
\echo 'OK: rutas-gestion (RR-34, RR-35, RR-36, RR-107, RR-108, RR-109, RR-110 y RR-111)'