-- ============================================================
/**
 * @file database/00_esquema.sql
 *
 * @brief Aprovisiona la configuración base de seguridad y reconstruye
 * el esquema rutasvzla.
 *
 * @spec SDD-SEG
 *
 * @roles Propietarios y lector interno: rv_owner, rv_reader.
 * Roles funcionales: rol_visitante, rol_guia, rol_comercio, rol_ente,
 * rol_funcionario, rol_administrador y rol_autenticacion.
 * Cuentas técnicas: app_rv, app_rv_auth y app_rv_admin.
 *
 * @dependencies PostgreSQL 16 o posterior; disponibilidad de pgcrypto y
 * permisos para instalarla o trasladarla al esquema extensions.
 *
 * @pre Ejecutar como administrador autorizado mediante build.sql. Debe
 * poder crear y modificar los roles indicados, administrar sus
 * membresías, crear esquemas y gestionar pgcrypto. En Supabase,
 * comprobar estas capacidades del administrador gestionado antes de
 * ejecutar.
 *
 * @details Los roles pertenecen al clúster, no exclusivamente a
 * rutasvzla. Se crean los ausentes, se configuran los atributos
 * declarados, se retiran membresías directas ajenas al contrato técnico
 * y se conceden los roles correspondientes. A continuación se prepara
 * pgcrypto y se reconstruye el esquema de aplicación.
 *
 * @security Las cuentas técnicas no reciben claves en este archivo. Las
 * membresías funcionales se conceden con INHERIT FALSE, SET TRUE y
 * ADMIN FALSE. rv_owner posee el esquema y rv_reader se reserva para
 * las rutinas de lectura sujetas a RLS selectivo. La fase 04 completa
 * los privilegios de las rutinas y del lector.
 *
 * @warning DROP SCHEMA IF EXISTS rutasvzla CASCADE destruye sus objetos
 * y datos, y puede eliminar objetos dependientes fuera del esquema.
 * Solo ejecutar sobre un destino autorizado para reconstrucción. Los
 * cambios de roles afectan al clúster; no ejecutar indiscriminadamente
 * sobre un servidor compartido.
 *
 * @note No se restablecen todos los atributos ni todos los privilegios
 * de roles preexistentes. Las revocaciones de membresía requieren
 * autoridad sobre las concesiones existentes; las opciones de otras
 * concesiones no se verifican aquí. Las pruebas de esquema y cuentas
 * técnicas comprueban el contrato instalado.
 *
 * @transaction El archivo no abre ni confirma una transacción propia.
 * build.sql lo incluye dentro de su transacción de construcción.
 * Ejecutarlo de forma independiente no ofrece esa misma garantía.
 *
 * @post Si concluye correctamente, rutasvzla se crea vacío bajo
 * rv_owner y quedan aplicadas las sentencias de aprovisionamiento. No
 * se crean tablas ni rutinas de negocio; las fases posteriores las
 * construyen.
 *
 * @see database/build.sql
 *
 * @see database/04_seguridad/rls-selectivo.sql
 *
 * @see database/tests/00_esquema.sql
 *
 * @see database/tests/cuentas-tecnicas.sql
 *
 * @see docs/development/security.md
 *
 * @see docs/development/technical-connection-roles.md
 *
 * @see docs/development/supabase-setup.md
 */
-- ============================================================


/**
 * @brief Crear los doce roles requeridos que aún no existen.
 *
 * @details Recorre los identificadores de roles y consulta pg_roles.
 * format con %I cita el identificador correctamente en CREATE ROLE.
 *
 * @note Los roles existentes se reutilizan; no se eliminan ni se
 * recrean por esta operación.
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

/**
 * @brief Impedir el inicio de sesión del propietario de los objetos.
 *
 * @role rv_owner
 *
 * @security NOLOGIN impide autenticarse directamente como propietario;
 * no impide SET ROLE a un miembro autorizado. No modifica otros
 * atributos del rol.
 */
ALTER ROLE rv_owner NOLOGIN;

/**
 * @brief Configurar el lector interno de RLS selectivo.
 *
 * @role rv_reader
 *
 * @security NOLOGIN y NOINHERIT separan el lector de las cuentas
 * técnicas. NOCREATEROLE y NOCREATEDB restringen sus capacidades
 * administrativas.
 *
 * @details Los atributos reservados al superusuario se comprueban
 * posteriormente mediante pg_roles, sin modificarlos directamente.
 * Esto permite el aprovisionamiento en PostgreSQL gestionado.
 *
 * @note Las políticas RLS y los privilegios específicos del lector
 * se instalan en la fase 04.
 */
ALTER ROLE rv_reader NOLOGIN NOINHERIT NOCREATEROLE NOCREATEDB;

/**
 * @brief Permitir al instalador adoptar el lector interno.
 *
 * @role CURRENT_USER
 *
 * @privilege SET TRUE, INHERIT FALSE
 *
 * @details La membresía permite adoptar rv_reader para las operaciones
 * autorizadas del aprovisionamiento y las pruebas. ADMIN no se
 * especifica en esta sentencia.
 */
GRANT rv_reader TO CURRENT_USER WITH INHERIT FALSE, SET TRUE;

/**
 * @brief Retirar EXECUTE predeterminado para las futuras rutinas del
 * lector.
 *
 * @role rv_reader
 *
 * @details Adopta temporalmente el rol lector para modificar sus
 * propios privilegios predeterminados y restablece después el rol
 * de la sesión. No requiere privilegios de superusuario.
 *
 * @security No concede ni revoca retroactivamente los privilegios de
 * rutinas ya existentes.
 */
SET LOCAL ROLE rv_reader;
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
RESET ROLE;

/**
 * @brief Deshabilitar LOGIN de los seis roles de actor y de
 * autenticación.
 *
 * @details Son roles efectivos que se adoptan mediante las cuentas
 * técnicas autorizadas, no credenciales de conexión propias.
 *
 * @note rol_autenticacion recibe sus rutinas de inicio, validación y
 * cierre de sesión en la fase 04; aquí solo se fija NOLOGIN.
 */
ALTER ROLE rol_visitante NOLOGIN;
ALTER ROLE rol_guia NOLOGIN;
ALTER ROLE rol_comercio NOLOGIN;
ALTER ROLE rol_ente NOLOGIN;
ALTER ROLE rol_funcionario NOLOGIN;
ALTER ROLE rol_administrador NOLOGIN;
ALTER ROLE rol_autenticacion NOLOGIN;

/**
 * @brief Configurar las tres cuentas técnicas de conexión.
 *
 * @role app_rv, app_rv_auth, app_rv_admin
 *
 * @security LOGIN habilita la autenticación; NOINHERIT evita la
 * herencia automática de privilegios por defecto. NOCREATEROLE y
 * NOCREATEDB restringen sus capacidades administrativas.
 *
 * @details La ausencia de SUPERUSER, BYPASSRLS y REPLICATION se
 * comprueba posteriormente mediante pg_roles para mantener la
 * compatibilidad con PostgreSQL gestionado en Supabase.
 *
 * @note No se establece PASSWORD; las claves se aprovisionan fuera del
 * repositorio.
 */
ALTER ROLE app_rv LOGIN NOINHERIT NOCREATEROLE NOCREATEDB;
ALTER ROLE app_rv_auth LOGIN NOINHERIT NOCREATEROLE NOCREATEDB;
ALTER ROLE app_rv_admin LOGIN NOINHERIT NOCREATEROLE NOCREATEDB;

/**
 * @brief Verificar la ausencia de atributos administrativos elevados
 * en los doce roles de RutasVenezuela.
 *
 * @spec SDD-SEG
 *
 * @details Consulta pg_roles para comprobar SUPERUSER, REPLICATION,
 * BYPASSRLS, CREATEROLE y CREATEDB sin modificar atributos reservados
 * al superusuario.
 *
 * @security Conserva las restricciones del modelo de seguridad tanto
 * en PostgreSQL local como en Supabase.
 *
 * @exception P0001 Si alguno de los roles posee atributos elevados.
 *
 * @transaction Una infracción interrumpe la construcción e impide
 * confirmar el aprovisionamiento.
 *
 * @see docs/development/security.md
 *
 * @see docs/development/supabase-setup.md
 */
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname IN (
            'rv_owner', 'rv_reader',
            'app_rv', 'app_rv_auth', 'app_rv_admin',
            'rol_visitante', 'rol_guia', 'rol_comercio',
            'rol_ente', 'rol_funcionario',
            'rol_administrador', 'rol_autenticacion'
        )
        AND (
            rolsuper OR rolreplication OR rolbypassrls
            OR rolcreaterole OR rolcreatedb
        )
    ) THEN
        RAISE EXCEPTION
            'Un rol de RutasVenezuela tiene privilegios elevados';
    END IF;
END
$$;

/**
 * @brief Fijar la zona horaria de las tres cuentas técnicas.
 *
 * @details America/Caracas se aplica como configuración predeterminada
 * al iniciar nuevas sesiones. No equivale a cambiar la zona de una
 * conexión ya abierta mediante SET ROLE.
 */
ALTER ROLE app_rv SET TimeZone = 'America/Caracas';
ALTER ROLE app_rv_auth SET TimeZone = 'America/Caracas';
ALTER ROLE app_rv_admin SET TimeZone = 'America/Caracas';

/**
 * @brief Retirar las membresías directas que no corresponden al
 * contrato técnico.
 *
 * @details pg_auth_members y pg_roles permiten identificar las
 * concesiones a cada login. Se conserva únicamente la lista de roles
 * permitidos por cada cuenta; DISTINCT evita repetir la misma pareja.
 * REVOKE se construye con identificadores citados mediante format.
 *
 * @security La revocación depende de la autoridad del instalador y de
 * los otorgantes existentes. No elimina todos los privilegios directos
 * ni garantiza por sí sola la ausencia de caminos indirectos de
 * pertenencia.
 */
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
 * @brief Conceder a app_rv los cinco roles funcionales no
 * administrativos.
 *
 * @role app_rv
 *
 * @privilege SET TRUE, INHERIT FALSE, ADMIN FALSE
 *
 * @details Puede asumir visitante, guía, comercio, ente o funcionario.
 * No recibe en esta concesión los roles de administración ni
 * autenticación.
 */
GRANT rol_visitante, rol_guia, rol_comercio, rol_ente, rol_funcionario
    TO app_rv WITH INHERIT FALSE, SET TRUE, ADMIN FALSE;

/**
 * @brief Separar la autenticación de los demás roles funcionales.
 *
 * @role app_rv_auth
 *
 * @privilege SET TRUE, INHERIT FALSE, ADMIN FALSE
 *
 * @details La cuenta técnica adopta rol_autenticacion para las rutinas
 * de sesión.
 */
GRANT rol_autenticacion TO app_rv_auth WITH INHERIT FALSE, SET TRUE, ADMIN FALSE;

/**
 * @brief Separar las operaciones administrativas.
 *
 * @role app_rv_admin
 *
 * @privilege SET TRUE, INHERIT FALSE, ADMIN FALSE
 *
 * @details La cuenta técnica adopta rol_administrador para las rutinas
 * administrativas autorizadas.
 */
GRANT rol_administrador TO app_rv_admin WITH INHERIT FALSE, SET TRUE, ADMIN FALSE;

/**
 * @brief Permitir al instalador asumir el propietario del esquema.
 *
 * @role CURRENT_USER
 *
 * @security La concesión no especifica las opciones de membresía. Es
 * distinta de las concesiones limitadas de las cuentas técnicas.
 */
GRANT rv_owner TO CURRENT_USER;

/**
 * @brief Permitir al instalador adoptar los roles usados por las
 * pruebas.
 *
 * @role CURRENT_USER
 *
 * @privilege SET TRUE, INHERIT FALSE
 *
 * @note El script no especifica ADMIN en esta concesión; no sustituye
 * la autorización necesaria para SET SESSION AUTHORIZATION.
 */
GRANT rol_visitante, rol_guia, rol_comercio, rol_ente, rol_funcionario, rol_administrador,
      rol_autenticacion
    TO CURRENT_USER WITH INHERIT FALSE, SET TRUE;

/**
 * @brief Preparar el esquema compartido de extensiones.
 *
 * @details Se utiliza el mismo nombre en PostgreSQL local y Supabase
 * para permitir llamadas calificadas a pgcrypto. Si el esquema existe,
 * se conserva.
 */
CREATE SCHEMA IF NOT EXISTS extensions;

/**
 * @brief Instalar pgcrypto en el esquema extensions cuando esté
 * ausente.
 *
 * @details La extensión proporciona crypt y gen_salt para las rutinas
 * de contraseña. IF NOT EXISTS no garantiza que una instalación previa
 * esté en el esquema esperado.
 */
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

/**
 * @brief Trasladar pgcrypto a extensions si está en otro esquema.
 *
 * @details Consulta pg_extension y resuelve el nombre del espacio
 * mediante regnamespace; ejecuta ALTER EXTENSION únicamente cuando
 * corresponde.
 *
 * @warning El traslado puede afectar a consumidores que utilicen
 * nombres calificados con el esquema anterior; requiere permisos
 * suficientes y que la extensión admita el traslado.
 */
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_extension
               WHERE extname = 'pgcrypto' AND extnamespace::regnamespace::text <> 'extensions') THEN
        ALTER EXTENSION pgcrypto SET SCHEMA extensions;
    END IF;
END
$$;

/**
 * @brief Permitir al propietario resolver las funciones de pgcrypto.
 *
 * @role rv_owner
 *
 * @privilege USAGE
 *
 * @security USAGE habilita la resolución de nombres, no concede por sí
 * mismo EXECUTE sobre funciones de la extensión. La prueba de esquema
 * comprueba también crypt(text, text).
 */
GRANT USAGE ON SCHEMA extensions TO rv_owner;

/**
 * @brief Eliminar el esquema de aplicación anterior.
 *
 * @warning CASCADE elimina relaciones, rutinas, datos y dependientes.
 * La sentencia es destructiva; su reversión solo es posible mientras la
 * transacción siga sin confirmar.
 *
 * @pre Destino autorizado para una reconstrucción completa.
 */
DROP SCHEMA IF EXISTS rutasvzla CASCADE;

/**
 * @brief Crear el nuevo esquema con el propietario establecido.
 *
 * @role rv_owner
 *
 * @post Se dispone de un esquema vacío para las fases 01 a 05.
 */
CREATE SCHEMA rutasvzla AUTHORIZATION rv_owner;

/**
 * @brief Retirar los privilegios del esquema concedidos a PUBLIC.
 *
 * @role PUBLIC
 *
 * @security La revocación afecta a los privilegios de esquema de
 * PUBLIC; no equivale a revocar todos los permisos de todos los roles.
 */
REVOKE ALL ON SCHEMA rutasvzla FROM PUBLIC;

/**
 * @brief Habilitar el acceso al espacio de nombres para actores y
 * autenticación.
 *
 * @role rol_visitante, rol_guia, rol_comercio, rol_ente,
 * rol_funcionario, rol_administrador, rol_autenticacion
 *
 * @privilege USAGE
 *
 * @security No concede SELECT, INSERT, UPDATE, DELETE ni EXECUTE sobre
 * los objetos. Los permisos específicos se establecen en 04_seguridad.
 * rv_reader recibe USAGE por separado en la fase RLS.
 */
GRANT USAGE ON SCHEMA rutasvzla
    TO rol_visitante, rol_guia, rol_comercio, rol_ente, rol_funcionario, rol_administrador,
       rol_autenticacion;

/**
 * @brief Revocar EXECUTE predeterminado a PUBLIC para futuras funciones
 * de rv_owner.
 *
 * @role rv_owner
 *
 * @details Adopta temporalmente el rol propietario para modificar sus
 * propios privilegios predeterminados. RESET ROLE restablece el rol
 * de la sesión antes de continuar la construcción.
 *
 * @security Las rutinas creadas por el propietario requieren sus
 * concesiones explícitas. No modifica las ACL de funciones existentes
 * ni de objetos creados por otros roles.
 *
 * @see database/04_seguridad/
 *
 * @see database/tests/00_esquema.sql
 */
SET LOCAL ROLE rv_owner;
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
RESET ROLE;
