-- ============================================================
/**
 * @file database/tests/patrimonio-eventos.sql
 *
 * @author Javier Otero
 *
 * @brief Verifica la identidad compuesta y la dependencia referencial
 * de los eventos de un hito.
 *
 * @spec SDD-TP-05
 *
 * @test Verifica la identidad compuesta y la dependencia referencial de
 * los eventos de un hito.
 *
 * @scenario Crea Museo y Plaza con categoría y ubicación compartidas;
 * registra tres festivales que difieren por fecha o hito. Contrasta
 * duplicados, referencias inexistentes, fecha nula, modificación de
 * claves y eliminación.
 *
 * @expected Se aceptan eventos homónimos con claves diferentes; los
 * duplicados y referencias inválidas se rechazan. Renombrar Museo
 * propaga su clave al evento y eliminar eventos no elimina el hito.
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
 * @note Es una prueba estructural con DML directo bajo rv_owner; no
 * ejecuta las rutinas administrativas de eventos ni comprueba su
 * autorización.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/patrimonio-eventos/spec.md
 *
 * @see database/03_reglas/patrimonio-eventos.sql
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
 * @brief Comprobar la estructura de eventos y sus claves.
 *
 * @details Construye dos hitos completos de libre acceso en la misma
 * parroquia; cada uno tiene categoría y ubicación. Los eventos
 * comparten nombre para contrastar las demás partes de la clave.
 */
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

    /**
     * @brief Registrar eventos con claves distintas.
     *
     * @details Festival se registra en Museo en dos fechas y en Plaza
     * en una de ellas. La identidad incluye la clave territorial del
     * hito, el nombre del evento y la fecha de inicio.
     *
     * @expected Se admiten las tres combinaciones.
     */
    INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Museo', 'Festival', DATE '2026-12-01'),
                              ('Eventos', 'A', 'P', 'Museo', 'Festival', DATE '2026-12-02'),
                              ('Eventos', 'A', 'P', 'Plaza', 'Festival', DATE '2026-12-01');

    /**
     * @brief Caso negativo: Se aceptó evento repetido.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Museo', 'Festival', DATE '2026-12-01');
        RAISE EXCEPTION 'Se aceptó evento repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó evento sin hito existente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Otro', 'Festival', DATE '2026-12-01');
        RAISE EXCEPTION 'Se aceptó evento sin hito existente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó evento sin fecha.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO evento VALUES ('Eventos', 'A', 'P', 'Museo', 'Otro', NULL);
        RAISE EXCEPTION 'Se aceptó evento sin fecha';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó colisión al modificar evento.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        UPDATE evento SET fecha_inicio = DATE '2026-12-02' WHERE nombre_estado = 'Eventos'
          AND nombre_hito = 'Museo' AND fecha_inicio = DATE '2026-12-01';
        RAISE EXCEPTION 'Se aceptó colisión al modificar evento';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Modificar el evento y la clave del hito.
     *
     * @details Se cambia Festival por Feria el 3 de diciembre; al
     * renombrar Museo se comprueba la propagación de su clave hacia
     * evento.
     *
     * @expected La fila se encuentra con Museo nuevo, Feria y la fecha
     * modificada.
     */
    UPDATE evento SET nombre_evento = 'Feria', fecha_inicio = DATE '2026-12-03'
        WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo' AND fecha_inicio = DATE '2026-12-01';
    UPDATE hito SET nombre_hito = 'Museo nuevo' WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo';
    IF NOT EXISTS (SELECT 1 FROM evento WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo'
                   AND nombre_evento = 'Feria' AND fecha_inicio = DATE '2026-12-03') THEN
        RAISE EXCEPTION 'No se propagó la modificación del hito';
    END IF;

    /**
     * @brief Caso negativo: Se eliminó un hito con dependientes.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM hito WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo';
        RAISE EXCEPTION 'Se eliminó un hito con dependientes';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Eliminar eventos sin eliminar su hito.
     *
     * @details Después de comprobar el rechazo de la eliminación de
     * Museo nuevo, se borran sus eventos.
     *
     * @expected El hito sigue existiendo y las restricciones pendientes
     * se satisfacen.
     */
    DELETE FROM evento WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo';
    IF NOT EXISTS (SELECT 1 FROM hito WHERE nombre_estado = 'Eventos' AND nombre_hito = 'Museo nuevo') THEN
        RAISE EXCEPTION 'Eliminar evento alteró el hito';
    END IF;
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
\echo 'OK: patrimonio-eventos (estructuras)'