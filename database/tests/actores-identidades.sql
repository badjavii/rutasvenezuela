-- ============================================================
/**
 * @file database/tests/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Integridad de la especialización de cuentas y asociaciones de actores.
 * @spec SDD-AC-01
 * @test Integridad de la especialización de cuentas y asociaciones de actores.
 * @scenario Ejecuta los casos y las comprobaciones definidos en el script.
 * @expected Las cuentas y actores válidos cumplen las participaciones y exclusividades
 * declaradas.
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 3 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- RED: contrato de identidad y FK desbloqueadas. Todos los datos se revierten.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_cuenta INTEGER;
    v_otra INTEGER;
    v_ente INTEGER;
    v_func INTEGER;
    v_tabla TEXT;
BEGIN
    FOREACH v_tabla IN ARRAY ARRAY['cuenta','visitante','cuenta_visitante','funcionario','cuenta_funcionario','pertenece_a','administrador','cuenta_administrador'] LOOP
        IF to_regclass('rutasvzla.' || v_tabla) IS NULL THEN
            RAISE EXCEPTION 'Falta tabla de identidad: %', v_tabla;
        END IF;
    END LOOP;
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO visitante VALUES ('TEST-ID-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES ('TEST-ID-V',v_cuenta);
    PERFORM set_config('app.id_cuenta', v_cuenta::text, true);
    ASSERT fn_visitante_actual() IS NOT DISTINCT FROM 'TEST-ID-V';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        INSERT INTO cuenta (contrasena) VALUES ('hash-fixture');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió cuenta huérfana';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO administrador VALUES ('TEST-ID-A','test@example.org');
        INSERT INTO cuenta_administrador VALUES ('TEST-ID-A',v_cuenta);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-61 permitió dos actores por cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-61:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO visitante VALUES ('TEST-ID-X','Nombre','Apellido','Venezuela','Español','000','X+','Ninguna');
        RAISE EXCEPTION 'RR-120 permitió grupo sanguíneo inválido';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO visitante VALUES ('TEST-ID-Y','Nombre','Apellido','Venezuela','Español','000','A-','Ninguna');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-62 permitió visitante sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-62:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO administrador VALUES ('TEST-ID-Y','admin@example.org');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-65 permitió administrador sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-65:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO funcionario VALUES ('TEST-ID-F0','Funcionario','Cargo');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-64 permitió funcionario sin cuenta';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-64:%' THEN RAISE; END IF;
    END;
    INSERT INTO estado VALUES ('Test identidad');
    INSERT INTO municipio VALUES ('Test identidad','A');
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_ente;
    INSERT INTO ente_publico VALUES ('TEST-ID-E','Ente identidad','municipal','Enlace','Decreto');
    INSERT INTO competencia VALUES ('TEST-ID-E','Test identidad','A');
    INSERT INTO cuenta_ente_publico VALUES ('TEST-ID-E',v_ente);
    PERFORM set_config('app.id_cuenta', v_ente::text, true);
    ASSERT fn_ente_actual() IS NOT DISTINCT FROM 'TEST-ID-E';
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_func;
    INSERT INTO funcionario VALUES ('TEST-ID-F','Funcionario','Cargo');
    INSERT INTO cuenta_funcionario VALUES ('TEST-ID-F',v_func);
    BEGIN
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-68 permitió funcionario sin ente';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-68:%' THEN RAISE; END IF;
    END;
    INSERT INTO pertenece_a VALUES ('TEST-ID-F','TEST-ID-E');
    PERFORM set_config('app.id_cuenta', v_func::text, true);
    ASSERT fn_funcionario_actual() IS NOT DISTINCT FROM 'TEST-ID-F';
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        DELETE FROM pertenece_a WHERE cedula_funcionario='TEST-ID-F';
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-68 permitió quitar el ente';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-68:%' THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO cuenta_ente_publico VALUES ('TEST-ID-E2',-999);
        RAISE EXCEPTION 'FK de ente aceptó cuenta inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    IF (SELECT count(*) FROM pg_constraint WHERE connamespace='rutasvzla'::regnamespace
        AND conname IN ('fk_cuenta_ente_publico_cuenta','fk_genera_cuenta','fk_verifica_funcionario','fk_cierra_funcionario')
        AND contype='f' AND confupdtype='c' AND confdeltype='r') <> 4 THEN
        RAISE EXCEPTION 'Faltan las cuatro FK de territorio y patrimonio';
    END IF;
END $$;
ROLLBACK;
\echo 'OK: identidades y cuatro FK desbloqueadas'
