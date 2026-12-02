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
    IF fn_cuenta_actual() IS DISTINCT FROM cuenta_admin OR
       fn_administrador_actual() IS DISTINCT FROM 'ADMIN-SESION' THEN
        RAISE EXCEPTION 'La identidad no coincide con la sesión';
    END IF;
END $$;
ROLLBACK;
