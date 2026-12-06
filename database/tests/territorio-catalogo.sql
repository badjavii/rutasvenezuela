-- ============================================================
/**
 * @file database/tests/territorio-catalogo.sql
 * @brief Integridad del catálogo territorial.
 * @spec SDD-TP-07
 * @test Integridad del catálogo territorial.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las relaciones válidas y las acciones referenciales cumplen los casos previstos.
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Pruebas estructurales de territorio-catalogo.
-- HU-12.1/3/4, HU-33.1/3/4 y HU-34.1/3/4: alcance de tablas y claves.
-- No se prueban todavía rutinas de autorización ni las referencias de otros módulos.

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- Casos de contrato SQL. Comparten fixture de catálogo en orden explícito.
-- ------------------------------------------
-- Caso: estados
CREATE PROCEDURE pg_temp.test_estados()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO estado (nombre_estado) VALUES ('Test A'), ('Test B');

    BEGIN
        INSERT INTO estado VALUES ('Test A');
        RAISE EXCEPTION 'Se aceptó un estado duplicado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO estado VALUES (NULL);
        RAISE EXCEPTION 'Se aceptó un nombre de estado nulo';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: municipios
CREATE PROCEDURE pg_temp.test_municipios()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO municipio (nombre_estado, nombre_municipio)
        VALUES ('Test A', 'Libertador'), ('Test B', 'Libertador'),
               ('Test A', 'Sucre');

    BEGIN
        INSERT INTO municipio VALUES ('Test A', 'Libertador');
        RAISE EXCEPTION 'Se aceptó un municipio duplicado en el mismo estado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO municipio VALUES ('Inexistente', 'Libertador');
        RAISE EXCEPTION 'Se aceptó un municipio sin estado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO municipio VALUES ('Test A', NULL);
        RAISE EXCEPTION 'Se aceptó un municipio sin nombre';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: parroquias
CREATE PROCEDURE pg_temp.test_parroquias()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
        VALUES ('Test A', 'Libertador', 'San José'),
               ('Test B', 'Libertador', 'San José'),
               ('Test A', 'Sucre', 'San José');

    BEGIN
        INSERT INTO parroquia VALUES ('Test A', 'Libertador', 'San José');
        RAISE EXCEPTION 'Se aceptó una parroquia duplicada en el mismo municipio';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO parroquia VALUES ('Test B', 'Sucre', 'San José');
        RAISE EXCEPTION 'Se aceptó una parroquia con municipio inexistente en ese estado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    BEGIN
        INSERT INTO parroquia VALUES ('Test A', 'Sucre', NULL);
        RAISE EXCEPTION 'Se aceptó una parroquia sin nombre';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: borrado restringido
CREATE PROCEDURE pg_temp.test_borrado_restringido()
LANGUAGE plpgsql AS $$
BEGIN
    BEGIN
        DELETE FROM estado WHERE nombre_estado = 'Test A';
        RAISE EXCEPTION 'Se eliminó un estado con municipios';
    -- PostgreSQL 18 reporta ON DELETE RESTRICT como restrict_violation (23001);
    -- PostgreSQL 17 o anterior, como foreign_key_violation (23503).
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    BEGIN
        DELETE FROM municipio WHERE nombre_estado = 'Test A'
            AND nombre_municipio = 'Libertador';
        RAISE EXCEPTION 'Se eliminó un municipio con parroquias';
    -- PostgreSQL 18 reporta ON DELETE RESTRICT como restrict_violation (23001);
    -- PostgreSQL 17 o anterior, como foreign_key_violation (23503).
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: propagacion claves
CREATE PROCEDURE pg_temp.test_propagacion_claves()
LANGUAGE plpgsql AS $$
BEGIN
    -- Modificar nombres naturales conserva la integridad de las relaciones.
    UPDATE estado SET nombre_estado = 'Test A corregido'
        WHERE nombre_estado = 'Test A';
    IF NOT EXISTS (SELECT 1 FROM parroquia
        WHERE nombre_estado = 'Test A corregido' AND nombre_municipio = 'Libertador'
          AND nombre_parroquia = 'San José') THEN
        RAISE EXCEPTION 'El cambio de estado no se propagó a su parroquia';
    END IF;

    UPDATE municipio SET nombre_municipio = 'Libertador corregido'
        WHERE nombre_estado = 'Test A corregido' AND nombre_municipio = 'Libertador';
    IF NOT EXISTS (SELECT 1 FROM parroquia
        WHERE nombre_estado = 'Test A corregido' AND nombre_municipio = 'Libertador corregido'
          AND nombre_parroquia = 'San José') THEN
        RAISE EXCEPTION 'El cambio de municipio no se propagó a su parroquia';
    END IF;

    BEGIN
        UPDATE estado SET nombre_estado = 'Test B' WHERE nombre_estado = 'Test A corregido';
        RAISE EXCEPTION 'Se aceptó renombrar un estado a un nombre existente';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: borrado sin dependencias
CREATE PROCEDURE pg_temp.test_borrado_sin_dependencias()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO estado VALUES ('Test sin hijos');
    INSERT INTO municipio VALUES ('Test sin hijos', 'Municipio libre');
    INSERT INTO parroquia VALUES ('Test sin hijos', 'Municipio libre', 'Parroquia libre');

    DELETE FROM parroquia WHERE nombre_estado = 'Test sin hijos';
    DELETE FROM municipio WHERE nombre_estado = 'Test sin hijos';
    DELETE FROM estado WHERE nombre_estado = 'Test sin hijos';

    IF EXISTS (SELECT 1 FROM estado WHERE nombre_estado = 'Test sin hijos')
       OR EXISTS (SELECT 1 FROM municipio WHERE nombre_estado = 'Test sin hijos')
       OR EXISTS (SELECT 1 FROM parroquia WHERE nombre_estado = 'Test sin hijos') THEN
        RAISE EXCEPTION 'No se eliminaron los registros sin dependientes';
    END IF;
END;
$$;

-- Ejecutar casos y revertir tanto fixtures como procedimientos temporales.
CALL pg_temp.test_estados();
CALL pg_temp.test_municipios();
CALL pg_temp.test_parroquias();
CALL pg_temp.test_borrado_restringido();
CALL pg_temp.test_propagacion_claves();
CALL pg_temp.test_borrado_sin_dependencias();

ROLLBACK;
\echo 'OK: territorio-catalogo (estructuras y claves)'
