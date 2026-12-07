-- ============================================================
/**
 * @file database/tests/reglas-seguridad.sql
 *
 * @brief Comprueba el contexto de ejecución de funciones de trigger y
 * el cumplimiento de RR-29 y RR-30 bajo un actor.
 *
 * @spec SDD-SEG
 *
 * @test Comprueba el contexto de ejecución de funciones de trigger y el
 * cumplimiento de RR-29 y RR-30 bajo un actor.
 *
 * @scenario Inspecciona pg_proc y, en una segunda transacción, concede
 * INSERT temporalmente a rol_visitante para ensayar una vía completa y
 * otra sin relaciones obligatorias.
 *
 * @expected Todas las funciones de trigger inspeccionadas tienen
 * SECURITY DEFINER, propietario rv_owner y search_path fijo. La vía
 * completa supera la comprobación diferida; la incompleta produce RR-29
 * o RR-30.
 *
 * @restriction RR-29, RR-30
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
 * @note La concesión de INSERT es exclusivamente de ensayo y se
 * revierte. El segundo caso acepta cualquiera de los dos prefijos, no
 * demuestra ambos rechazos por separado.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/movilidad-vias-y-tramos/spec.md
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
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
 * @brief Inspeccionar las funciones de trigger del esquema.
 *
 * @details Consulta pg_proc y agrega los nombres que incumplen el
 * propietario, SECURITY DEFINER o la configuración de search_path.
 *
 * @expected La lista de infracciones es nula.
 */
DO $$
DECLARE
    v_funciones text;
BEGIN
    SELECT string_agg(p.proname, ', ' ORDER BY p.proname)
      INTO v_funciones
      FROM pg_proc p
     WHERE p.pronamespace = 'rutasvzla'::regnamespace
       AND p.prorettype = 'trigger'::regtype
       AND (NOT p.prosecdef
            OR p.proowner <> 'rv_owner'::regrole
            OR NOT coalesce(p.proconfig, '{}') @> ARRAY['search_path=rutasvzla, pg_temp']);
    IF v_funciones IS NOT NULL THEN
        RAISE EXCEPTION 'Funciones de trigger que no son SECURITY DEFINER de rv_owner con search_path fijo: %', v_funciones;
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
\echo 'OK: reglas-seguridad (funciones de trigger SECURITY DEFINER)'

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
INSERT INTO estado VALUES ('Test RS');
INSERT INTO municipio VALUES ('Test RS', 'Municipio A');

/**
 * @brief Conceder INSERT exclusivamente para el ensayo.
 *
 * @security Permite al visitante insertar vías, modos y tramos sin
 * SELECT directo; la concesión desaparece al revertir la transacción.
 */
GRANT INSERT ON via, via_modo, tramo TO rol_visitante;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    INSERT INTO via VALUES ('Test RS', 'Municipio A', 'Calle Uno', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test RS', 'Municipio A', 'Calle Uno', 'a pie');
    INSERT INTO tramo VALUES ('Test RS', 'Municipio A', 'Calle Uno', 1, false, false);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Caso negativo: Se aceptó una vía sin tramos ni modos.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-29%.
     */
    BEGIN
        INSERT INTO via VALUES ('Test RS', 'Municipio A', 'Calle Dos', 'calle', 'asfalto', 'habilitada');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una vía sin tramos ni modos';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-29%' AND SQLERRM NOT LIKE 'RR-30%' THEN RAISE; END IF;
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
\echo 'OK: reglas-seguridad (las reglas no dependen de los privilegios del actor)'