-- ============================================================
/**
 * @file database/tests/instituciones-rutinas.sql
 *
 * @author Javier Otero
 *
 * @brief Verifica las operaciones administrativas sobre entes públicos
 * y competencia territorial (HU-31.1 a HU-31.4).
 *
 * @spec SDD-TP-03
 *
 * @test Verifica las operaciones administrativas sobre entes públicos y
 * competencia territorial (HU-31.1 a HU-31.4).
 *
 * @scenario Prepara un administrador y tres municipios de dos estados.
 * Registra un ente municipal y uno estadal, consulta sus zonas,
 * modifica el RIF y la contraseña, y contrasta la eliminación de un
 * ente libre frente a otro con funcionario adscrito.
 *
 * @expected Las operaciones válidas conservan las asociaciones
 * requeridas. Se rechazan RIF y denominaciones repetidos, competencias
 * incompatibles o vacías, eliminación de entes referenciados y acceso
 * no autorizado.
 *
 * @restriction RR-4, RR-12, RR-16, RR-17, RR-82
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe tener autorización para
 * adoptar los logins técnicos y roles indicados.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security La preparación directa se realiza bajo rv_owner; las
 * operaciones protegidas se ejecutan con los roles de aplicación y el
 * contexto app.id_cuenta. Los cambios de SESSION AUTHORIZATION simulan
 * identidades SQL, no conexiones independientes.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note La comprobación del hash se realiza bajo rv_owner y no por la
 * interfaz administrativa. La prueba de eliminación comprueba la
 * ausencia del ente en el listado y las restricciones pendientes, no
 * todos los atributos de cada relación eliminada.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/instituciones-entes/spec.md
 *
 * @see database/03_reglas/instituciones-entes.sql
 *
 * @see docs/development/security.md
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
 * @brief Preparar identidad administrativa y territorio.
 *
 * @details RETURNING y el metacomando de psql capturan admin_id. Los
 * municipios A y B pertenecen al mismo estado; C pertenece a otro. Las
 * asociaciones se validan antes de asumir el rol administrativo.
 */
INSERT INTO cuenta(contrasena) VALUES ('hash-fixture') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-ENTE-ADMIN','ente@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-ENTE-ADMIN',:admin_id);
INSERT INTO estado VALUES ('Test ente API'),('Test ente API B');
INSERT INTO municipio VALUES ('Test ente API','A'),('Test ente API','B'),('Test ente API B','C');

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true);

/**
 * @brief Registrar, consultar y modificar entes públicos.
 *
 * @details v_zonas contiene una competencia municipal y v_dos dos
 * competencias del mismo estado. Las rutinas se ejecutan con la cuenta
 * administrativa; SET CONSTRAINTS adelanta las restricciones de
 * participación.
 *
 * @expected HU-31.1 a HU-31.3: las altas y cambios válidos quedan
 * disponibles; los casos negativos se aíslan en bloques EXCEPTION.
 */
DO $$
DECLARE
    v_zonas JSONB := '[{"nombre_estado":"Test ente API","nombre_municipio":"A"}]';
    v_dos JSONB := '[{"nombre_estado":"Test ente API","nombre_municipio":"A"},{"nombre_estado":"Test ente API","nombre_municipio":"B"}]';
BEGIN
    CALL sp_registrar_ente('TEST-E-API','Ente API','municipal','Enlace','Decreto','clave-prueba',v_zonas);
    CALL sp_registrar_ente('TEST-E-API2','Ente API 2','estadal','Enlace','Decreto','clave-prueba',v_dos);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_entes() WHERE rif_institucional='TEST-E-API')
       OR (SELECT count(*) FROM fn_consultar_competencias('TEST-E-API2'))<>2 THEN
        RAISE EXCEPTION 'HU-31.2: faltan datos de consulta';
    END IF;

    /**
     * @brief Caso negativo: HU-31.1: aceptó RIF repetido.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_ente('TEST-E-API','Duplicado','municipal','Enlace','Decreto','clave-prueba',v_zonas);
        RAISE EXCEPTION 'HU-31.1: aceptó RIF repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: RR-12: aceptó denominación repetida.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_ente('TEST-E-DEN','Ente API','municipal','Enlace','Decreto','clave-prueba',v_zonas);
        RAISE EXCEPTION 'RR-12: aceptó denominación repetida';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Aceptó competencia municipal múltiple.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-82:%.
     */
    BEGIN
        CALL sp_registrar_ente('TEST-E-RR82','Ente inválido','municipal','Enlace','Decreto','clave-prueba',v_dos);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Aceptó competencia municipal múltiple';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-82:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo: Aceptó ente sin competencia.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-16:%.
     */
    BEGIN
        CALL sp_registrar_ente('TEST-E-RR16','Ente vacío','nacional','Enlace','Decreto','clave-prueba','[]');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Aceptó ente sin competencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-16:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Modificar identidad, nivel y competencia.
     *
     * @details Sustituye el RIF, la denominación, los datos de enlace,
     * la clave y la competencia de un municipio por dos del mismo
     * estado.
     *
     * @expected La consulta encuentra TEST-E-API3 y dos competencias.
     */
    CALL sp_modificar_ente('TEST-E-API','TEST-E-API3','Ente actualizado','estadal','Enlace 2','Decreto 2','nueva-clave',v_dos);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_entes() WHERE rif_institucional='TEST-E-API3' AND denominacion='Ente actualizado')
       OR (SELECT count(*) FROM fn_consultar_competencias('TEST-E-API3'))<>2 THEN
        RAISE EXCEPTION 'HU-31.3: no actualizó ente y competencia';
    END IF;

    /**
     * @brief Caso negativo: Aceptó cambio de RIF repetido.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_modificar_ente('TEST-E-API3','TEST-E-API2','Ente actualizado','estadal','Enlace','Decreto',NULL,v_dos);
        RAISE EXCEPTION 'Aceptó cambio de RIF repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Expuso contraseñas directamente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM contrasena FROM cuenta;
        RAISE EXCEPTION 'Expuso contraseñas directamente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Comprobar el hash y preparar una referencia impeditiva.
 *
 * @details Bajo rv_owner se recupera contrasena por la asociación
 * cuenta_ente_publico. crypt reutiliza el hash como sal para verificar
 * nueva-clave; se rechazan un hash nulo o el texto plano. Se crea un
 * funcionario adscrito a TEST-E-API3.
 *
 * @expected El hash verifica la nueva contraseña y el funcionario queda
 * asociado.
 */
DO $$
DECLARE
    v_hash TEXT;
    v_func INTEGER;
BEGIN
    SELECT c.contrasena INTO v_hash FROM cuenta c JOIN cuenta_ente_publico ce USING(id_cuenta)
        WHERE ce.rif_institucional='TEST-E-API3';
    IF v_hash IS NULL OR v_hash='nueva-clave' OR extensions.crypt('nueva-clave',v_hash)<>v_hash THEN
        RAISE EXCEPTION 'No almacenó hash verificable de contraseña';
    END IF;
    INSERT INTO cuenta(contrasena) VALUES ('hash-fixture-f') RETURNING id_cuenta INTO v_func;
    INSERT INTO funcionario VALUES ('TEST-E-F','Funcionario','Cargo');
    INSERT INTO cuenta_funcionario VALUES ('TEST-E-F',v_func);
    INSERT INTO pertenece_a VALUES ('TEST-E-F','TEST-E-API3');
END $$;

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true);

/**
 * @brief Comprobar la eliminación administrativa.
 *
 * @details El funcionario asociado impide eliminar TEST-E-API3.
 * TEST-E-API2 no tiene esa referencia, se elimina y se comprueban las
 * restricciones pendientes.
 *
 * @expected La primera eliminación se rechaza; TEST-E-API2 deja de
 * aparecer en el listado.
 */
DO $$
BEGIN

    /**
     * @brief Caso negativo: HU-31.4: eliminó ente con funcionario.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        CALL sp_eliminar_ente('TEST-E-API3');
        RAISE EXCEPTION 'HU-31.4: eliminó ente con funcionario';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    CALL sp_eliminar_ente('TEST-E-API2');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    IF EXISTS (SELECT 1 FROM fn_consultar_entes() WHERE rif_institucional='TEST-E-API2') THEN
        RAISE EXCEPTION 'HU-31.4: no eliminó ente libre';
    END IF;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;

/**
 * @brief Comprobar el rechazo de un rol ajeno.
 *
 * @details Con app_rv y rol_visitante se intenta consultar entes.
 *
 * @expected insufficient_privilege.
 */
DO $$
BEGIN

    /**
     * @brief Caso negativo: Concedió consulta de entes al visitante.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_entes();
        RAISE EXCEPTION 'Concedió consulta de entes al visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: rutinas protegidas de instituciones'