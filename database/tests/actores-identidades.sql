-- ============================================================
/**
 * @file database/tests/actores-identidades.sql
 *
 * @author Valeria Loreto
 *
 * @brief Verifica la exclusividad de cuentas y las participaciones
 * obligatorias de identidad.
 *
 * @spec SDD-AC-01
 *
 * @test RR-61, RR-62, RR-64, RR-65, RR-68 y RR-120; asociaciones de
 * visitante, administrador, funcionario y ente.
 *
 * @scenario Construye identidades válidas, fija app.id_cuenta y fuerza
 * las restricciones diferidas. Intenta crear cuentas huérfanas,
 * compartir una cuenta, omitir asociaciones obligatorias y eliminar la
 * adscripción. Inspecciona cuatro claves foráneas integradas.
 *
 * @expected Las identidades válidas se resuelven; las infracciones
 * generan las excepciones esperadas y las cuatro FK declaran
 * actualización en cascada y eliminación restrictiva.
 *
 * @restriction RR-61, RR-62, RR-64, RR-65, RR-68, RR-120
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo no deben
 * estar ocupados.
 *
 * @details Los bloques con EXCEPTION crean subtransacciones: si se
 * detecta una infracción, se revierten las operaciones del bloque y se
 * comprueba el error esperado. RAISE EXCEPTION señala un caso negativo
 * que no fue rechazado.
 *
 * @transaction BEGIN y ROLLBACK delimitan la prueba. Las comprobaciones
 * diferidas solo se fuerzan donde el script utiliza SET CONSTRAINTS ALL
 * IMMEDIATE; ROLLBACK no las ejecuta como si fuera COMMIT.
 *
 * @security Las cuentas de ensayo son ficticias y no se deben
 * reutilizar en producción. Los cambios de rol y de app.id_cuenta
 * reproducen los contextos de autorización del contrato SQL.
 *
 * @note La FK de ente se prueba con una referencia inexistente en ambos
 * extremos; la captura no identifica cuál FK produjo el error. Se
 * conserva la prueba tal como está.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/03_reglas/actores-identidades.sql
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Las operaciones permanecen en la misma transacción hasta
 * ROLLBACK; no se confirma la preparación.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para preparar la prueba.
 *
 * @security La preparación directa se ejecuta con privilegios de
 * rv_owner, no con los permisos de un actor funcional.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres de la prueba.
 *
 * @details Prioriza rutasvzla y conserva los demás esquemas de la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Los esquemas de búsqueda deben pertenecer a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Ejecutar las pruebas de integridad de identidad.
 *
 * @details Se preparan asociaciones válidas y bloques con manejadores
 * de excepciones para las infracciones. El contexto de cuenta se fija
 * mediante set_config con alcance local.
 *
 * @expected Las tres funciones de identidad devuelven las claves
 * esperadas.
 */
DO $$
DECLARE
    v_cuenta INTEGER;
    v_otra INTEGER;
    v_ente INTEGER;
    v_func INTEGER;
    v_tabla TEXT;
BEGIN

    /**
     * @brief Comprobar las relaciones requeridas.
     *
     * @details to_regclass devuelve NULL cuando no resuelve el nombre;
     * se exige la existencia de las ocho tablas enumeradas.
     */
    FOREACH v_tabla IN ARRAY ARRAY['cuenta','visitante','cuenta_visitante','funcionario','cuenta_funcionario','pertenece_a','administrador','cuenta_administrador'] LOOP
        IF to_regclass('rutasvzla.' || v_tabla) IS NULL THEN
            RAISE EXCEPTION 'Falta tabla de identidad: %', v_tabla;
        END IF;
    END LOOP;

    /**
     * @brief Preparar un visitante válido.
     *
     * @details RETURNING conserva la clave de la cuenta, que se asocia
     * a TEST-ID-V. IS NOT DISTINCT FROM comprueba la identidad sin
     * aceptar NULL como igualdad. Se fuerzan las restricciones antes de
     * reactivar el modo diferido.
     */
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO visitante VALUES ('TEST-ID-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES ('TEST-ID-V',v_cuenta);
    PERFORM set_config('app.id_cuenta', v_cuenta::text, true);
    ASSERT fn_visitante_actual() IS NOT DISTINCT FROM 'TEST-ID-V';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN

        /**
         * @brief Rechazar cuenta huérfana (RR-61).
         *
         * @details Se crea una cuenta sin actor y se fuerzan las
         * restricciones.
         *
         * @expected check_violation con prefijo RR-61:
         */
        INSERT INTO cuenta (contrasena) VALUES ('hash-fixture');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió cuenta huérfana';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;
    BEGIN

        /**
         * @brief Rechazar dos actores por cuenta (RR-61).
         *
         * @details Se intenta asociar el administrador a la cuenta del
         * visitante existente.
         *
         * @expected check_violation con prefijo RR-61:
         */
        INSERT INTO administrador VALUES ('TEST-ID-A','test@example.org');
        INSERT INTO cuenta_administrador VALUES ('TEST-ID-A',v_cuenta);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió dos actores por cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;
    BEGIN

        /**
         * @brief Rechazar grupo sanguíneo inválido (RR-120).
         *
         * @details El valor X+ contrasta el dominio permitido.
         *
         * @expected check_violation; no se comprueba el nombre de la
         * restricción.
         */
        INSERT INTO visitante VALUES ('TEST-ID-X','Nombre','Apellido','Venezuela','Español','000','X+','Ninguna');
        RAISE EXCEPTION 'RR-120 permitió grupo sanguíneo inválido';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN

        /**
         * @brief Rechazar visitante sin cuenta (RR-62).
         *
         * @details Se crea el actor sin cuenta_visitante y se fuerzan
         * las restricciones.
         *
         * @expected check_violation con prefijo RR-62:
         */
        INSERT INTO visitante VALUES ('TEST-ID-Y','Nombre','Apellido','Venezuela','Español','000','A-','Ninguna');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-62 permitió visitante sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-62:%' THEN RAISE; END IF;
    END;
    BEGIN

        /**
         * @brief Rechazar administrador sin cuenta (RR-65).
         *
         * @details Se omite la asociación de cuenta obligatoria.
         *
         * @expected check_violation con prefijo RR-65:
         */
        INSERT INTO administrador VALUES ('TEST-ID-Y','admin@example.org');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-65 permitió administrador sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-65:%' THEN RAISE; END IF;
    END;
    BEGIN

        /**
         * @brief Rechazar funcionario sin cuenta (RR-64).
         *
         * @details Se omite cuenta_funcionario y se fuerza la
         * validación.
         *
         * @expected check_violation con prefijo RR-64:
         */
        INSERT INTO funcionario VALUES ('TEST-ID-F0','Funcionario','Cargo');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-64 permitió funcionario sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-64:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Preparar el ente y su identidad institucional.
     *
     * @details Se crea el territorio, el ente municipal y su
     * competencia; se asocia la cuenta y se comprueba fn_ente_actual().
     *
     * @expected TEST-ID-E.
     */
    INSERT INTO estado VALUES ('Test identidad');
    INSERT INTO municipio VALUES ('Test identidad','A');
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_ente;
    INSERT INTO ente_publico VALUES ('TEST-ID-E','Ente identidad','municipal','Enlace','Decreto');
    INSERT INTO competencia VALUES ('TEST-ID-E','Test identidad','A');
    INSERT INTO cuenta_ente_publico VALUES ('TEST-ID-E',v_ente);
    PERFORM set_config('app.id_cuenta', v_ente::text, true);
    ASSERT fn_ente_actual() IS NOT DISTINCT FROM 'TEST-ID-E';

    /**
     * @brief Contrastar la adscripción obligatoria (RR-68).
     *
     * @details El funcionario tiene cuenta pero aún no pertenece al
     * ente. Al forzar restricciones se exige el rechazo antes de
     * completar la relación.
     *
     * @expected check_violation con prefijo RR-68:
     */
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_func;
    INSERT INTO funcionario VALUES ('TEST-ID-F','Funcionario','Cargo');
    INSERT INTO cuenta_funcionario VALUES ('TEST-ID-F',v_func);
    BEGIN
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-68 permitió funcionario sin ente';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-68:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Completar y resolver la identidad de funcionario.
     *
     * @details La adscripción permite completar las participaciones; se
     * comprueba fn_funcionario_actual y se fuerza la validación.
     *
     * @expected TEST-ID-F.
     */
    INSERT INTO pertenece_a VALUES ('TEST-ID-F','TEST-ID-E');
    PERFORM set_config('app.id_cuenta', v_func::text, true);
    ASSERT fn_funcionario_actual() IS NOT DISTINCT FROM 'TEST-ID-F';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN

        /**
         * @brief Rechazar la pérdida de adscripción (RR-68).
         *
         * @details El DELETE deja al funcionario sin ente y se valida
         * inmediatamente.
         *
         * @expected check_violation con prefijo RR-68:
         */
        DELETE FROM pertenece_a WHERE cedula_funcionario='TEST-ID-F';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-68 permitió quitar el ente';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-68:%' THEN RAISE; END IF;
    END;
    BEGIN

        /**
         * @brief Contrastar integridad referencial de cuenta de ente.
         *
         * @details Se insertan identificadores inexistentes; la captura
         * exige el tipo de error, sin identificar la FK concreta.
         *
         * @expected foreign_key_violation.
         */
        INSERT INTO cuenta_ente_publico VALUES ('TEST-ID-E2',-999);
        RAISE EXCEPTION 'FK de ente aceptó cuenta inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Inspeccionar las cuatro FK integradas.
     *
     * @details Se filtra por esquema, nombres y contype f. confupdtype
     * c representa CASCADE; confdeltype r representa RESTRICT.
     *
     * @expected Exactamente cuatro restricciones coincidentes.
     */
    IF (SELECT count(*) FROM pg_constraint WHERE connamespace='rutasvzla'::regnamespace
        AND conname IN ('fk_cuenta_ente_publico_cuenta','fk_genera_cuenta','fk_verifica_funcionario','fk_cierra_funcionario')
        AND contype='f' AND confupdtype='c' AND confdeltype='r') <> 4 THEN
        RAISE EXCEPTION 'Faltan las cuatro FK de territorio y patrimonio';
    END IF;
END $$;

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;
\echo 'OK: identidades y cuatro FK desbloqueadas'