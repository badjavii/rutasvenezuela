-- ============================================================
/**
 * @file database/00_esquema.sql
 * @brief Aprovisiona roles, extensiones, esquema y privilegios predeterminados.
 * @spec SDD-SEG
 * @pre PostgreSQL 16 o posterior; usuario administrador autorizado a gestionar
 * los roles y extensiones indicados. En Supabase debe verificarse que el
 * administrador gestionado tenga los permisos necesarios.
 * @details Los roles son globales al clúster; se crean si no existen. Se
 * restringen las membresías de las tres cuentas técnicas y se separa el
 * propietario de los objetos del lector interno sujeto a RLS.
 * @security Las cuentas de aplicación no reciben las contraseñas en este
 * archivo. Las membresías técnicas usan INHERIT FALSE, SET TRUE, ADMIN FALSE.
 * @warning DROP SCHEMA CASCADE elimina los objetos y datos de rutasvzla.
 * No ejecutar sobre una base que deba conservarse.
 * @post Crea rutasvzla vacío, con rv_owner como propietario.
 */
-- ============================================================

-- 00_esquema.sql
-- Lo que comparten todas las capacidades: roles, extensión y esquema rutasvzla.
-- Requiere PostgreSQL 16 o posterior (opciones INHERIT y SET de GRANT).
-- Lo ejecuta build.sql al principio, conectado como el administrador de la base
-- (postgres en local o en Supabase). No crea tablas: cada integrante crea las
-- suyas en 01_tablas/<capacidad>.sql.
--
-- Borra y vuelve a crear el esquema rutasvzla: la base se construye siempre
-- desde los scripts del repositorio.

-- 1. Roles
-- Los roles son de todo el servidor, no de una base: se crean solo si no existen,
-- para poder ejecutar el script muchas veces.
/**
 * @brief Crea los roles requeridos que todavía no existen.
 * @details format con %I construye identificadores SQL correctamente citados.
 * No elimina roles preexistentes.
 */
DO $$
DECLARE
    nombre text;
BEGIN
    FOREACH nombre IN ARRAY ARRAY['rv_owner', 'rol_visitante', 'rol_guia', 'rol_comercio',
                                  'rol_ente', 'rol_funcionario', 'rol_administrador',
                                  'rol_autenticacion', 'app_rv', 'app_rv_auth', 'app_rv_admin', 'rv_reader']
    LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = nombre) THEN
            EXECUTE format('CREATE ROLE %I', nombre);
        END IF;
    END LOOP;
END
$$;

-- rv_owner, los roles de actor y rol_autenticacion no inician sesión.
-- rol_autenticacion solo puede ejecutar la rutina de inicio de sesión: la usa
-- app_rv_auth antes de que exista una sesión, sin recibir privilegios de un actor.
/**
 * @brief Configura la frontera de propietarios, lectores y actores sin LOGIN.
 * @role rv_owner, rv_reader, roles de actor y rol_autenticacion
 * @security rv_reader queda sin BYPASSRLS ni privilegios administrativos.
 */
ALTER ROLE rv_owner NOLOGIN;
ALTER ROLE rv_reader NOLOGIN NOINHERIT NOSUPERUSER NOCREATEROLE NOCREATEDB NOBYPASSRLS;
GRANT rv_reader TO CURRENT_USER WITH INHERIT FALSE, SET TRUE;
ALTER DEFAULT PRIVILEGES FOR ROLE rv_reader REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER ROLE rol_visitante NOLOGIN;
ALTER ROLE rol_guia NOLOGIN;
ALTER ROLE rol_comercio NOLOGIN;
ALTER ROLE rol_ente NOLOGIN;
ALTER ROLE rol_funcionario NOLOGIN;
ALTER ROLE rol_administrador NOLOGIN;
ALTER ROLE rol_autenticacion NOLOGIN;

-- Cuentas técnicas separadas; las contraseñas se aprovisionan fuera de Git.
/**
 * @brief Configura los tres logins de la aplicación sin herencia automática.
 * @role app_rv, app_rv_auth, app_rv_admin
 * @security Las contraseñas se aprovisionan por un canal privado.
 */
ALTER ROLE app_rv LOGIN NOINHERIT NOSUPERUSER NOCREATEROLE NOCREATEDB NOBYPASSRLS NOREPLICATION;
ALTER ROLE app_rv_auth LOGIN NOINHERIT NOSUPERUSER NOCREATEROLE NOCREATEDB NOBYPASSRLS NOREPLICATION;
ALTER ROLE app_rv_admin LOGIN NOINHERIT NOSUPERUSER NOCREATEROLE NOCREATEDB NOBYPASSRLS NOREPLICATION;
ALTER ROLE app_rv SET TimeZone = 'America/Caracas';
ALTER ROLE app_rv_auth SET TimeZone = 'America/Caracas';
ALTER ROLE app_rv_admin SET TimeZone = 'America/Caracas';

-- Retirar membresías que no correspondan al contrato de cada cuenta dedicada.
DO $$
DECLARE
    v_membresia record;
BEGIN
    FOR v_membresia IN
        SELECT DISTINCT u.rolname AS login, r.rolname AS rol
        FROM pg_auth_members m JOIN pg_roles r ON r.oid=m.roleid
        JOIN pg_roles u ON u.oid=m.member
        WHERE u.rolname IN ('app_rv','app_rv_auth','app_rv_admin')
          AND NOT (
              (u.rolname='app_rv' AND r.rolname IN ('rol_visitante','rol_guia','rol_comercio','rol_ente','rol_funcionario'))
              OR (u.rolname='app_rv_auth' AND r.rolname='rol_autenticacion')
              OR (u.rolname='app_rv_admin' AND r.rolname='rol_administrador')
          )
    LOOP
        EXECUTE format('REVOKE %I FROM %I',v_membresia.rol,v_membresia.login);
    END LOOP;
END
$$;
/**
 * @brief Autoriza exclusivamente la asunción de los roles funcionales.
 * @role app_rv
 * @privilege SET TRUE, INHERIT FALSE, ADMIN FALSE
 * @note Las cuentas de autenticación y administración reciben sus roles
 * respectivos mediante las concesiones siguientes.
 */
GRANT rol_visitante, rol_guia, rol_comercio, rol_ente, rol_funcionario
    TO app_rv WITH INHERIT FALSE, SET TRUE, ADMIN FALSE;
GRANT rol_autenticacion TO app_rv_auth WITH INHERIT FALSE, SET TRUE, ADMIN FALSE;
GRANT rol_administrador TO app_rv_admin WITH INHERIT FALSE, SET TRUE, ADMIN FALSE;

-- Quien ejecuta el build necesita poder actuar como rv_owner para crear sus objetos,
-- y como cada rol de actor para que las pruebas SQL hagan SET LOCAL ROLE.
GRANT rv_owner TO CURRENT_USER;
GRANT rol_visitante, rol_guia, rol_comercio, rol_ente, rol_funcionario, rol_administrador,
      rol_autenticacion
    TO CURRENT_USER WITH INHERIT FALSE, SET TRUE;

-- 2. Extensión para guardar contraseñas con hash (crypt y gen_salt).
-- Va siempre en el esquema extensions, como en Supabase, para que las rutinas la
-- llamen igual en local y en Supabase: extensions.crypt(...), extensions.gen_salt(...).
CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

-- Si un build anterior la instaló en public, se mueve.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_extension
               WHERE extname = 'pgcrypto' AND extnamespace::regnamespace::text <> 'extensions') THEN
        ALTER EXTENSION pgcrypto SET SCHEMA extensions;
    END IF;
END
$$;

-- rv_owner es el dueño de las rutinas SECURITY DEFINER: necesita usar pgcrypto.
GRANT USAGE ON SCHEMA extensions TO rv_owner;

-- 3. Esquema
/**
 * @brief Reconstruye el espacio de nombres de la aplicación.
 * @warning Elimina todas las relaciones, datos, rutinas y objetos dependientes
 * de rutasvzla; solo debe ejecutarse en una reconstrucción autorizada.
 */
DROP SCHEMA IF EXISTS rutasvzla CASCADE;
CREATE SCHEMA rutasvzla AUTHORIZATION rv_owner;

-- Nadie entra al esquema salvo su dueño, los roles de actor y rol_autenticacion.
REVOKE ALL ON SCHEMA rutasvzla FROM PUBLIC;
GRANT USAGE ON SCHEMA rutasvzla
    TO rol_visitante, rol_guia, rol_comercio, rol_ente, rol_funcionario, rol_administrador,
       rol_autenticacion;

-- PostgreSQL deja ejecutar a PUBLIC toda función nueva. Para las de rv_owner se
-- quita: cada rutina recibe su GRANT EXECUTE en 04_seguridad/<capacidad>.sql.
ALTER DEFAULT PRIVILEGES FOR ROLE rv_owner REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
