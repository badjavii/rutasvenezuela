-- ============================================================
/**
 * @file database/tests/territorio-catalogo.sql
 *
 * @brief Comprueba claves naturales y acciones referenciales del
 * catálogo territorial.
 *
 * @spec SDD-TP-07
 *
 * @test Comprueba claves naturales y acciones referenciales del
 * catálogo territorial.
 *
 * @scenario HU-12.1/3/4, HU-33.1/3/4 y HU-34.1/3/4: seis procedimientos
 * temporales crean estados, municipios y parroquias, prueban
 * restricciones, renombran claves y eliminan un territorio
 * independiente.
 *
 * @expected Se admiten nombres repetidos en ámbitos distintos, se
 * rechazan duplicados en la misma clave, nulos y referencias
 * inexistentes; se propagan los cambios y se bloquean eliminaciones con
 * dependientes.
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
 * @note Se limita a las tablas y claves del catálogo. Las referencias
 * de otros módulos y la autorización de las rutinas se comprueban en
 * otros scripts.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/territorio-catalogo/spec.md
 *
 * @see database/03_reglas/territorio-catalogo.sql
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
 * @brief Comprobar la clave natural de estado.
 *
 * @scenario Inserta Test A y Test B; ensaya duplicado y nombre NULL.
 *
 * @expected unique_violation y not_null_violation para los casos
 * negativos.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_estados()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO estado (nombre_estado) VALUES ('Test A'), ('Test B');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un estado duplicado. El subbloque revierte
     * sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO estado VALUES ('Test A');
        RAISE EXCEPTION 'Se aceptó un estado duplicado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un nombre de estado nulo. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO estado VALUES (NULL);
        RAISE EXCEPTION 'Se aceptó un nombre de estado nulo';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar la clave compuesta de municipio.
 *
 * @scenario Libertador existe en dos estados; se rechaza repetición
 * dentro del mismo estado, estado inexistente y nombre NULL.
 *
 * @expected Las claves y referencias permiten los homónimos
 * territoriales válidos.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_municipios()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO municipio (nombre_estado, nombre_municipio)
        VALUES ('Test A', 'Libertador'), ('Test B', 'Libertador'),
               ('Test A', 'Sucre');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un municipio duplicado en el mismo estado.
     * El subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO municipio VALUES ('Test A', 'Libertador');
        RAISE EXCEPTION 'Se aceptó un municipio duplicado en el mismo estado';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un municipio sin estado. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO municipio VALUES ('Inexistente', 'Libertador');
        RAISE EXCEPTION 'Se aceptó un municipio sin estado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un municipio sin nombre. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO municipio VALUES ('Test A', NULL);
        RAISE EXCEPTION 'Se aceptó un municipio sin nombre';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar la clave compuesta de parroquia.
 *
 * @scenario San José se registra en tres combinaciones territoriales;
 * se prueban duplicados, municipio de otro estado y nombre NULL.
 *
 * @expected La clave completa determina la identidad y el padre debe
 * existir.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_parroquias()
LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
        VALUES ('Test A', 'Libertador', 'San José'),
               ('Test B', 'Libertador', 'San José'),
               ('Test A', 'Sucre', 'San José');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó una parroquia duplicada en el mismo
     * municipio. El subbloque revierte sus cambios al capturar la
     * excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        INSERT INTO parroquia VALUES ('Test A', 'Libertador', 'San José');
        RAISE EXCEPTION 'Se aceptó una parroquia duplicada en el mismo municipio';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó una parroquia con municipio inexistente en
     * ese estado. El subbloque revierte sus cambios al capturar la
     * excepción.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        INSERT INTO parroquia VALUES ('Test B', 'Sucre', 'San José');
        RAISE EXCEPTION 'Se aceptó una parroquia con municipio inexistente en ese estado';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó una parroquia sin nombre. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected not_null_violation.
     */
    BEGIN
        INSERT INTO parroquia VALUES ('Test A', 'Sucre', NULL);
        RAISE EXCEPTION 'Se aceptó una parroquia sin nombre';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar el borrado restrictivo del catálogo.
 *
 * @scenario Intenta eliminar un estado con municipios y un municipio
 * con parroquias.
 *
 * @expected foreign_key_violation (23503) o restrict_violation (23001),
 * según la versión de PostgreSQL.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_borrado_restringido()
LANGUAGE plpgsql AS $$
BEGIN

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se eliminó un estado con municipios. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM estado WHERE nombre_estado = 'Test A';
        RAISE EXCEPTION 'Se eliminó un estado con municipios';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se eliminó un municipio con parroquias. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        DELETE FROM municipio WHERE nombre_estado = 'Test A'
            AND nombre_municipio = 'Libertador';
        RAISE EXCEPTION 'Se eliminó un municipio con parroquias';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar la propagación de cambios de claves naturales.
 *
 * @scenario Renombra Test A y Libertador; verifica ambas claves en San
 * José e intenta colisión con Test B.
 *
 * @expected Las referencias se actualizan en cascada y el nombre
 * duplicado se rechaza.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_propagacion_claves()
LANGUAGE plpgsql AS $$
BEGIN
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

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó renombrar un estado a un nombre existente.
     * El subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        UPDATE estado SET nombre_estado = 'Test B' WHERE nombre_estado = 'Test A corregido';
        RAISE EXCEPTION 'Se aceptó renombrar un estado a un nombre existente';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar el borrado de un territorio independiente.
 *
 * @scenario Crea una jerarquía de tres registros y los elimina de hoja
 * a raíz.
 *
 * @expected No quedan estados, municipios ni parroquias de Test sin
 * hijos.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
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
CALL pg_temp.test_estados();
CALL pg_temp.test_municipios();
CALL pg_temp.test_parroquias();
CALL pg_temp.test_borrado_restringido();
CALL pg_temp.test_propagacion_claves();
CALL pg_temp.test_borrado_sin_dependencias();

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: territorio-catalogo (estructuras y claves)'