-- ============================================================
/**
 * @file database/tests/cuentas-tecnicas.sql
 * @brief Separación de cuentas técnicas y membresías de roles.
 * @spec SDD-SEG
 * @test Separación de cuentas técnicas y membresías de roles.
 * @scenario Ejecuta los casos y las comprobaciones definidos en el script.
 * @expected Cada login puede asumir exclusivamente los roles que le corresponden.
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 5 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Verificar la separación efectiva de logins técnicos.
BEGIN;
DO $$
DECLARE
    v_login text;
    v_roles text[];
    v_esperados text[];
BEGIN
    FOREACH v_login IN ARRAY ARRAY['app_rv_auth','app_rv','app_rv_admin'] LOOP
        ASSERT EXISTS (SELECT FROM pg_roles WHERE rolname=v_login AND rolcanlogin AND NOT rolinherit
            AND NOT rolsuper AND NOT rolcreaterole AND NOT rolcreatedb AND NOT rolbypassrls AND NOT rolreplication);
        v_esperados := CASE v_login
            WHEN 'app_rv_auth' THEN ARRAY['rol_autenticacion']
            WHEN 'app_rv_admin' THEN ARRAY['rol_administrador']
            ELSE ARRAY['rol_comercio','rol_ente','rol_funcionario','rol_guia','rol_visitante'] END;
        SELECT array_agg(DISTINCT r.rolname::text ORDER BY r.rolname::text) INTO v_roles
        FROM pg_auth_members m JOIN pg_roles r ON r.oid=m.roleid JOIN pg_roles u ON u.oid=m.member
        WHERE u.rolname=v_login;
        ASSERT v_roles IS NOT DISTINCT FROM v_esperados, 'Membresías incorrectas: '||v_login;
        ASSERT NOT EXISTS (SELECT FROM pg_auth_members m JOIN pg_roles u ON u.oid=m.member
            WHERE u.rolname=v_login AND (m.inherit_option OR NOT m.set_option OR m.admin_option));
        ASSERT NOT pg_has_role(v_login,'rv_owner','MEMBER');
        ASSERT NOT has_schema_privilege(v_login,'rutasvzla','USAGE');
    END LOOP;
END $$;

SET SESSION AUTHORIZATION app_rv;
DO $$
BEGIN
    BEGIN
        EXECUTE 'SET LOCAL ROLE rol_administrador';
        RAISE EXCEPTION 'app_rv asumió rol_administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        EXECUTE 'SET LOCAL ROLE rol_autenticacion';
        RAISE EXCEPTION 'app_rv asumió rol_autenticacion';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SET LOCAL ROLE rol_visitante;
RESET SESSION AUTHORIZATION;

SET SESSION AUTHORIZATION app_rv_auth;
DO $$
BEGIN
    BEGIN
        EXECUTE 'SET LOCAL ROLE rol_visitante';
        RAISE EXCEPTION 'app_rv_auth asumió rol_visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SET LOCAL ROLE rol_autenticacion;
RESET SESSION AUTHORIZATION;

SET SESSION AUTHORIZATION app_rv_admin;
DO $$
BEGIN
    BEGIN
        EXECUTE 'SET LOCAL ROLE rol_visitante';
        RAISE EXCEPTION 'app_rv_admin asumió rol_visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SET LOCAL ROLE rol_administrador;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: cuentas técnicas separadas'
