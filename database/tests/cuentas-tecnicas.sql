-- ============================================================
/**
 * @file database/tests/cuentas-tecnicas.sql
 *
 * @brief Verifica el aislamiento de los tres logins técnicos.
 *
 * @spec SDD-SEG
 *
 * @test Inspección de atributos y membresías; intentos positivos y
 * negativos de SET ROLE.
 *
 * @scenario Compara los conjuntos exactos de roles de app_rv,
 * app_rv_auth y app_rv_admin. Cambia la autorización de sesión para
 * probar que cada login puede adoptar su rol permitido sin asumir los
 * roles ajenos ensayados.
 *
 * @expected Los atributos y opciones de membresía coinciden con el
 * contrato y los cambios no autorizados generan insufficient_privilege.
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo no deben
 * estar ocupados. La sesión debe disponer de autoridad para los cambios
 * de SESSION AUTHORIZATION y los roles utilizados.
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
 * @security La comprobación requiere el contexto autorizado de pruebas;
 * no concede acceso permanente a cuentas de la aplicación.
 *
 * @note SET SESSION AUTHORIZATION requiere que la sesión de prueba
 * pueda adoptar esas identidades. No abre conexiones independientes ni
 * prueba las contraseñas o los pools de Next.js.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/00_esquema.sql
 *
 * @see docs/development/technical-connection-roles.md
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
 * @brief Inspeccionar los atributos y membresías de los logins.
 *
 * @details FOREACH recorre los tres logins. Se exige LOGIN, NOINHERIT y
 * ausencia de capacidades administrativas, bypass de RLS y replicación.
 * array_agg DISTINCT ordena las membresías para compararlas con los
 * conjuntos esperados, incluida la ausencia de rv_owner y de USAGE
 * directo.
 *
 * @expected Cada login tiene exactamente las membresías directas
 * enumeradas.
 */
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

/**
 * @brief Probar cambios de rol desde el login funcional.
 *
 * @details EXECUTE ejecuta los SET LOCAL ROLE dentro de subbloques con
 * manejadores. Se intentan los roles administrador y autenticación, y
 * después se adopta visitante fuera del bloque.
 *
 * @expected insufficient_privilege para los dos intentos negativos.
 */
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

/**
 * @brief Probar el aislamiento del login de autenticación.
 *
 * @details Se intenta adoptar rol_visitante; luego se adopta
 * rol_autenticacion como caso positivo.
 *
 * @expected insufficient_privilege para visitante.
 */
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

/**
 * @brief Probar el aislamiento del login administrativo.
 *
 * @details Se intenta adoptar rol_visitante y después se adopta
 * rol_administrador. RESET SESSION AUTHORIZATION restaura la identidad
 * de la sesión.
 *
 * @expected insufficient_privilege para visitante.
 */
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

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;
\echo 'OK: cuentas técnicas separadas'