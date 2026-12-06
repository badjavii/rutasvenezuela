-- ============================================================
/**
 * @file database/tests/identidad-transaccional.sql
 * @author Valeria Loreto
 * @brief Aislamiento del contexto de identidad y resolución de actores.
 * @spec SDD-SEG
 * @test Aislamiento del contexto de identidad y resolución de actores.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected El contexto transaccional determina la identidad sin conceder acceso directo a
 * las tablas.
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Casos de sesión transaccional y de correspondencia cuenta-administrador.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;

DO $$
DECLARE
    cuenta_admin integer;
    cuenta_visitante_prueba integer;
    contexto text;
BEGIN
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO cuenta_admin;
    INSERT INTO administrador VALUES ('ADMIN-SESION', 'admin@example.test');
    INSERT INTO cuenta_administrador VALUES ('ADMIN-SESION', cuenta_admin);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO cuenta_visitante_prueba;
    INSERT INTO visitante VALUES ('VIS-SESION','Ana','Gil','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES ('VIS-SESION', cuenta_visitante_prueba);
    SET CONSTRAINTS ALL IMMEDIATE;

    BEGIN
        PERFORM fn_cuenta_actual();
        RAISE EXCEPTION 'Se aceptó una sesión ausente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    FOREACH contexto IN ARRAY ARRAY['', 'abc', '123456789012345', '-1'] LOOP
        PERFORM set_config('app.id_cuenta', contexto, true);
        BEGIN
            PERFORM fn_cuenta_actual();
            RAISE EXCEPTION 'Se aceptó un contexto inválido';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
    END LOOP;
    PERFORM set_config('app.id_cuenta', cuenta_visitante_prueba::text, true);
    BEGIN
        PERFORM fn_administrador_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta de visitante como administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    PERFORM set_config('app.id_cuenta', cuenta_admin::text, true);
    BEGIN
        PERFORM fn_visitante_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM fn_comercio_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo comercio';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM fn_funcionario_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo funcionario';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM fn_ente_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo ente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM fn_guia_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo guia';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    IF fn_cuenta_actual() IS DISTINCT FROM cuenta_admin OR
       fn_administrador_actual() IS DISTINCT FROM 'ADMIN-SESION' THEN
        RAISE EXCEPTION 'La identidad no coincide con la sesión';
    END IF;
END $$;
-- Simular una rutina de negocio que concede EXECUTE únicamente al administrador.
CREATE FUNCTION prueba_operacion_administrativa() RETURNS varchar
LANGUAGE sql SECURITY DEFINER SET search_path = rutasvzla, pg_temp
AS 'SELECT fn_administrador_actual()';
GRANT EXECUTE ON FUNCTION prueba_operacion_administrativa() TO rol_administrador;
SET LOCAL ROLE rol_administrador;
DO $$
BEGIN
    ASSERT prueba_operacion_administrativa() = 'ADMIN-SESION';
    ASSERT NOT has_function_privilege('fn_cuenta_actual()', 'EXECUTE');
    ASSERT NOT has_table_privilege('cuenta', 'SELECT');
END $$;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    ASSERT NOT has_function_privilege('prueba_operacion_administrativa()', 'EXECUTE');
END $$;
ROLLBACK;
