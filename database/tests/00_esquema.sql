-- ============================================================
/**
 * @file database/tests/00_esquema.sql
 *
 * @brief Verifica la configuración base del esquema y el contrato de
 * acceso a las rutinas.
 *
 * @spec SDD-SEG
 *
 * @test Inspección de los catálogos y ejecución de dos funciones de
 * ensayo creadas por rv_owner.
 *
 * @scenario Se comprueban la propiedad del esquema, los roles sin
 * LOGIN, las membresías de app_rv, USAGE, pgcrypto y la zona horaria
 * configurada. Se contrasta la ejecución de una función sin concesión
 * con otra concedida a rol_autenticacion.
 *
 * @expected Las aserciones aceptan la configuración exigida y el
 * cálculo de hash distingue la clave correcta de la incorrecta.
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo no deben
 * estar ocupados.
 *
 * @details Las comprobaciones inspeccionan los resultados y señalan las
 * discrepancias mediante ASSERT o RAISE EXCEPTION.
 *
 * @transaction BEGIN y ROLLBACK delimitan la prueba. Las comprobaciones
 * diferidas solo se fuerzan donde el script utiliza SET CONSTRAINTS ALL
 * IMMEDIATE; ROLLBACK no las ejecuta como si fuera COMMIT.
 *
 * @security La comprobación requiere el contexto autorizado de pruebas;
 * no concede acceso permanente a cuentas de la aplicación.
 *
 * @note La prueba de USAGE de actores solo enumera visitante y
 * administrador; el recuento de cinco membresías funcionales no
 * identifica por sí solo cuáles son. cuentas-tecnicas.sql complementa
 * esa comprobación.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/00_esquema.sql
 *
 * @see docs/development/security.md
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
 * @brief Inspeccionar la configuración de seguridad instalada.
 *
 * @details pg_namespace identifica al propietario; pg_roles y
 * pg_auth_members permiten comprobar atributos y opciones de membresía.
 * Las funciones has_*_privilege evalúan privilegios efectivos y
 * pg_db_role_setting contiene la configuración declarada para el rol.
 *
 * @expected Las catorce aserciones del bloque se satisfacen.
 */
DO $$
BEGIN
    ASSERT (SELECT nspowner::regrole::text FROM pg_namespace WHERE nspname = 'rutasvzla') = 'rv_owner',
        'El esquema rutasvzla no existe o su dueño no es rv_owner';
    ASSERT (SELECT count(*) FROM pg_roles
            WHERE rolname IN ('rol_visitante', 'rol_guia', 'rol_comercio',
                              'rol_ente', 'rol_funcionario', 'rol_administrador',
                              'rol_autenticacion')
              AND NOT rolcanlogin) = 7,
        'Faltan roles de actor o rol_autenticacion, o alguno puede iniciar sesión';
    ASSERT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rv_owner' AND NOT rolcanlogin),
        'rv_owner no existe o puede iniciar sesión';
    ASSERT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_rv' AND rolcanlogin AND NOT rolinherit),
        'app_rv debe ser LOGIN NOINHERIT';

    /**
     * @brief Contar las membresías funcionales de app_rv.
     *
     * @details DISTINCT evita contar varias concesiones del mismo rol
     * por administradores diferentes. LIKE limita el recuento a nombres
     * que comienzan por rol_.
     *
     * @expected Cinco roles distintos.
     */
    ASSERT (SELECT count(DISTINCT r.rolname) FROM pg_auth_members m
            JOIN pg_roles r ON r.oid = m.roleid
            JOIN pg_roles u ON u.oid = m.member
            WHERE u.rolname = 'app_rv' AND r.rolname LIKE 'rol\_%') = 5,
        'app_rv no tiene los cinco roles funcionales';

    /**
     * @brief Verificar las opciones de las membresías.
     *
     * @details Cada fila debe permitir SET y no permitir INHERIT ni
     * ADMIN; no se admite que app_rv sea miembro de rv_owner.
     *
     * @expected Ninguna fila incompatible.
     */
    ASSERT NOT EXISTS (SELECT 1 FROM pg_auth_members m
                       JOIN pg_roles u ON u.oid = m.member
                       WHERE u.rolname = 'app_rv'
                         AND (m.inherit_option OR NOT m.set_option OR m.admin_option)),
        'Las membresías de app_rv deben ser INHERIT FALSE, SET TRUE y ADMIN FALSE';
    ASSERT NOT pg_has_role('app_rv', 'rv_owner', 'MEMBER'),
        'app_rv no debe ser miembro de rv_owner';

    /**
     * @brief Contrastar la entrada al esquema.
     *
     * @details USAGE debe faltar para app_rv y PUBLIC; se exige para
     * autenticación, visitante y administrador.
     *
     * @expected Se distinguen el login técnico y los roles efectivos.
     */
    ASSERT NOT has_schema_privilege('app_rv', 'rutasvzla', 'USAGE'),
        'app_rv no debe tener privilegios propios sobre rutasvzla';
    ASSERT has_schema_privilege('rol_autenticacion', 'rutasvzla', 'USAGE'),
        'rol_autenticacion debe poder usar rutasvzla';
    ASSERT has_schema_privilege('rol_visitante', 'rutasvzla', 'USAGE')
       AND has_schema_privilege('rol_administrador', 'rutasvzla', 'USAGE'),
        'Los roles de actor deben poder usar rutasvzla';
    ASSERT NOT has_schema_privilege('public', 'rutasvzla', 'USAGE'),
        'PUBLIC no debe poder usar rutasvzla';

    /**
     * @brief Verificar la extensión criptográfica.
     *
     * @details pg_extension localiza pgcrypto en extensions y las
     * funciones de privilegio comprueban que rv_owner puede resolver el
     * esquema y ejecutar crypt(text,text).
     */
    ASSERT (SELECT extnamespace::regnamespace::text FROM pg_extension WHERE extname = 'pgcrypto') = 'extensions',
        'pgcrypto debe estar instalada en el esquema extensions';
    ASSERT has_schema_privilege('rv_owner', 'extensions', 'USAGE')
       AND has_function_privilege('rv_owner', 'extensions.crypt(text, text)', 'EXECUTE'),
        'rv_owner debe poder usar extensions.crypt';

    /**
     * @brief Comprobar la zona horaria declarada.
     *
     * @details ANY busca el ajuste America/Caracas en setconfig de
     * app_rv. No mide la zona horaria efectiva de una conexión nueva.
     */
    ASSERT EXISTS (SELECT 1 FROM pg_db_role_setting s JOIN pg_roles r ON r.oid = s.setrole
                   WHERE r.rolname = 'app_rv' AND 'TimeZone=America/Caracas' = ANY (s.setconfig)),
        'app_rv debe usar la zona horaria America/Caracas';
END
$$;
SET LOCAL ROLE rv_owner;

/**
 * @brief Crear una función sin concesión explícita.
 *
 * @details El propietario efectivo es rv_owner; la función SQL retorna
 * la constante 1. Se utiliza para comprobar los privilegios por
 * defecto.
 *
 * @expected PUBLIC no tiene EXECUTE.
 *
 * @return INTEGER con valor 1.
 *
 * @see database/00_esquema.sql
 */
CREATE FUNCTION rutasvzla.fn_prueba_privilegios() RETURNS integer LANGUAGE sql AS 'SELECT 1';
RESET ROLE;
DO $$
BEGIN
    ASSERT NOT has_function_privilege('public', 'rutasvzla.fn_prueba_privilegios()', 'EXECUTE'),
        'PUBLIC no debe poder ejecutar las funciones de rv_owner sin GRANT';
END
$$;
SET LOCAL ROLE rv_owner;

/**
 * @brief Crear el auxiliar de ensayo criptográfico.
 *
 * @details Genera una sal bcrypt con gen_salt y compara el hash de la
 * clave recibida usando el hash de referencia como segundo argumento de
 * crypt.
 *
 * @expected La clave literal de ensayo coincide; otra clave no.
 *
 * @param p_clave Texto que se contrasta (TEXT).
 *
 * @return BOOLEAN según la igualdad de los hashes.
 *
 * @security SECURITY DEFINER usa los privilegios del propietario y fija
 * search_path a rutasvzla, pg_temp. No es la rutina de autenticación
 * real.
 */
CREATE FUNCTION rutasvzla.fn_prueba_hash(p_clave text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp
    AS $$
DECLARE
    v_hash text := extensions.crypt('clave', extensions.gen_salt('bf'));
BEGIN
    RETURN extensions.crypt(p_clave, v_hash) = v_hash;
END
$$;

/**
 * @brief Conceder el auxiliar únicamente al rol de autenticación.
 *
 * @details La concesión por firma permite invocarlo sin conceder acceso
 * directo a las tablas o a otras funciones.
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_prueba_hash(text) TO rol_autenticacion;
RESET ROLE;

/**
 * @brief Contrastar la ejecución como autenticación.
 *
 * @details Se adopta el rol de autenticación y se prueba la clave
 * correcta, la incorrecta y la ausencia de EXECUTE de la función sin
 * concesión.
 */
SET LOCAL ROLE rol_autenticacion;
DO $$
BEGIN
    ASSERT rutasvzla.fn_prueba_hash('clave'),
        'rol_autenticacion debe poder ejecutar una rutina que usa extensions.crypt';
    ASSERT NOT rutasvzla.fn_prueba_hash('otra'),
        'Una contraseña distinta no debe coincidir con el hash';
    ASSERT NOT has_function_privilege('rutasvzla.fn_prueba_privilegios()', 'EXECUTE'),
        'rol_autenticacion solo debe ejecutar las rutinas que se le otorgan';
END
$$;
RESET ROLE;

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;
\echo 'OK: 00_esquema'