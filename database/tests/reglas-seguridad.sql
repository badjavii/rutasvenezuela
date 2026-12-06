-- ============================================================
/**
 * @file database/tests/reglas-seguridad.sql
 * @brief Controles de privilegios de las rutinas y relaciones.
 * @spec SDD-SEG
 * @test Controles de privilegios de las rutinas y relaciones.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Los permisos y rechazos comprobados respetan la separación de responsabilidades.
 * @restriction RR-29, RR-30
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Pruebas transversales: las reglas de 03_reglas no dependen de los privilegios
-- ni de las políticas de RLS de quien escribe.
-- Un trigger corre con el rol activo cuando se encoló el evento (PostgreSQL 18) o
-- cuando se dispara, por ejemplo al confirmar (PostgreSQL 17 y anteriores). Los
-- roles de actor no tienen SELECT sobre las tablas, y con RLS verían solo sus
-- filas: si la función del trigger corriera con ese rol, la regla fallaría por
-- permisos o decidiría con datos incompletos. Por eso toda función de trigger es
-- SECURITY DEFINER y su dueño es rv_owner (docs/development/database-conventions.md).

BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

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

ROLLBACK;
\echo 'OK: reglas-seguridad (funciones de trigger SECURITY DEFINER)'

-- Un actor que escribe (aquí con un INSERT concedido solo para la prueba) recibe la
-- respuesta de la regla, no un error de permisos: RR-29 y RR-30 se verifican al
-- confirmar con el rol del actor todavía activo.

BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

INSERT INTO estado VALUES ('Test RS');
INSERT INTO municipio VALUES ('Test RS', 'Municipio A');
GRANT INSERT ON via, via_modo, tramo TO rol_visitante;

SET LOCAL ROLE rol_visitante;

DO $$
BEGIN
    -- Una vía completa se acepta.
    INSERT INTO via VALUES ('Test RS', 'Municipio A', 'Calle Uno', 'calle', 'asfalto', 'habilitada');
    INSERT INTO via_modo VALUES ('Test RS', 'Municipio A', 'Calle Uno', 'a pie');
    INSERT INTO tramo VALUES ('Test RS', 'Municipio A', 'Calle Uno', 1, false, false);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    -- Una vía sin tramos ni modos se rechaza por la regla.
    BEGIN
        INSERT INTO via VALUES ('Test RS', 'Municipio A', 'Calle Dos', 'calle', 'asfalto', 'habilitada');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una vía sin tramos ni modos';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-29%' AND SQLERRM NOT LIKE 'RR-30%' THEN RAISE; END IF;
    END;
END
$$;

ROLLBACK;
\echo 'OK: reglas-seguridad (las reglas no dependen de los privilegios del actor)'
