-- ============================================================
/**
 * @file database/tests/territorio-eventos-rutinas.sql
 *
 * @brief Comprueba las rutinas administrativas de territorio y eventos
 * (HU-12, HU-33, HU-34 y HU-24).
 *
 * @spec SDD-TP-07, SDD-TP-05
 *
 * @test Comprueba las rutinas administrativas de territorio y eventos
 * (HU-12, HU-33, HU-34 y HU-24).
 *
 * @scenario Prepara cuentas de administrador y visitante, dos hitos y
 * un territorio de ensayo. Registra y consulta catálogo, modifica
 * nombres, traslada una parroquia, elimina registros y comprueba
 * eventos con clave compuesta.
 *
 * @expected Las consultas reflejan los registros y los cambios; se
 * rechazan duplicados, eliminaciones con dependientes, acceso directo,
 * identidad incompatible, contexto vacío y operaciones de visitante.
 *
 * @fixture fixtures/hitos-prueba.sql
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
 * @note Los recuentos del cronograma comprueban cantidad, no todos los
 * atributos ni la ordenación de los eventos; las fechas fijas se
 * conservan.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/territorio-catalogo/spec.md
 *
 * @see database/03_reglas/territorio-catalogo.sql
 *
 * @see specs/territory-heritage/patrimonio-eventos/spec.md
 *
 * @see database/03_reglas/patrimonio-eventos.sql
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
 * @brief Preparar las identidades de administrador y visitante.
 *
 * @details RETURNING y gset almacenan los identificadores de cuenta en
 * variables del cliente; no autentican a los actores.
 */
INSERT INTO cuenta(contrasena) VALUES ('hash-test-rutinas') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-RUT-ADMIN','rutinas@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-RUT-ADMIN', :admin_id);
INSERT INTO cuenta(contrasena) VALUES ('hash-test-visitante') RETURNING id_cuenta AS visit_id \gset
INSERT INTO visitante VALUES ('TEST-RUT-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-RUT-V', :visit_id);
INSERT INTO estado VALUES ('Test eventos API');
INSERT INTO municipio VALUES ('Test eventos API','M');

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('Test eventos API','M','P','H1','H2');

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
DO $$
BEGIN

    /**
     * @brief Registrar y consultar el catálogo territorial.
     *
     * @expected Test API A contiene M y P; Test API B admite un
     * municipio homónimo.
     */
    CALL sp_registrar_estado('Test API A');
    CALL sp_registrar_estado('Test API B');
    CALL sp_registrar_municipio('Test API A','M');
    CALL sp_registrar_municipio('Test API B','M');
    CALL sp_registrar_parroquia('Test API A','M','P');
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_estados() WHERE nombre_estado='Test API A')
        OR NOT EXISTS (SELECT 1 FROM fn_consultar_municipios('Test API A') WHERE nombre_municipio='M')
        OR NOT EXISTS (SELECT 1 FROM fn_consultar_parroquias('Test API A','M') WHERE nombre_parroquia='P') THEN
        RAISE EXCEPTION 'Faltan registros del catálogo';
    END IF;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Aceptó estado repetido. El subbloque revierte sus
     * cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_estado('Test API A');
        RAISE EXCEPTION 'Aceptó estado repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Eliminó estado con dependencias. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        CALL sp_eliminar_estado('Test API A');
        RAISE EXCEPTION 'Eliminó estado con dependencias';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;

    /**
     * @brief Modificar nombres y trasladar una parroquia.
     *
     * @details El estado A pasa a C; M pasa a M2 y P se traslada al
     * municipio M del estado B bajo el nombre P2.
     *
     * @expected La consulta del municipio de destino devuelve P2.
     */
    CALL sp_modificar_estado('Test API A','Test API C');
    CALL sp_modificar_municipio('Test API C','M','Test API C','M2');
    CALL sp_modificar_parroquia('Test API C','M2','P','Test API B','M','P2');
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_parroquias('Test API B','M') WHERE nombre_parroquia='P2') THEN
        RAISE EXCEPTION 'No se trasladó parroquia';
    END IF;

    /**
     * @brief Eliminar los registros territoriales en orden de
     * dependencia.
     *
     * @details Se elimina primero P2, luego los municipios y finalmente
     * los estados.
     */
    CALL sp_eliminar_parroquia('Test API B','M','P2');
    CALL sp_eliminar_municipio('Test API B','M');
    CALL sp_eliminar_municipio('Test API C','M2');
    CALL sp_eliminar_estado('Test API B');
    CALL sp_eliminar_estado('Test API C');

    /**
     * @brief Registrar tres eventos con identidades compuestas
     * distintas.
     *
     * @details H1 tiene Fiesta en dos fechas y H2 tiene Fiesta el 5 de
     * diciembre de 2026.
     *
     * @expected La repetición exacta de hito, nombre y fecha se
     * rechaza.
     */
    CALL sp_registrar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-05');
    CALL sp_registrar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-06');
    CALL sp_registrar_evento('Test eventos API','M','P','H2','Fiesta','2026-12-05');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Aceptó evento repetido. El subbloque revierte sus
     * cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-05');
        RAISE EXCEPTION 'Aceptó evento repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Modificar y eliminar una edición del evento.
     *
     * @expected H1 conserva dos eventos tras el cambio a Festival del 7
     * de diciembre y uno después de eliminarlo.
     */
    CALL sp_modificar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-05','Festival','2026-12-07');
    IF (SELECT count(*) FROM fn_consultar_eventos('Test eventos API','M','P','H1')) <> 2 THEN
        RAISE EXCEPTION 'Cronograma incorrecto';
    END IF;
    CALL sp_eliminar_evento('Test eventos API','M','P','H1','Festival','2026-12-07');
    IF (SELECT count(*) FROM fn_consultar_eventos('Test eventos API','M','P','H1')) <> 1 THEN
        RAISE EXCEPTION 'No se eliminó evento';
    END IF;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Acceso directo a tabla. El subbloque revierte sus
     * cambios al capturar la excepción.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM 1 FROM estado LIMIT 1;
        RAISE EXCEPTION 'Acceso directo a tabla';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visit_id', true);
DO $$
BEGIN

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Aceptó cuenta visitante como administrador. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_registrar_estado('Test acceso falso');
        RAISE EXCEPTION 'Aceptó cuenta visitante como administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', '', true);
DO $$
BEGIN

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Aceptó contexto vacío. El subbloque revierte sus
     * cambios al capturar la excepción.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_estados();
        RAISE EXCEPTION 'Aceptó contexto vacío';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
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
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visit_id', true);
DO $$
BEGIN

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Concedió rutina administrativa a visitante. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_registrar_estado('Test acceso falso');
        RAISE EXCEPTION 'Concedió rutina administrativa a visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Concedió consulta administrativa a visitante. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_eventos('Test eventos API','M','P','H1');
        RAISE EXCEPTION 'Concedió consulta administrativa a visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: rutinas de territorio y eventos, permisos y contexto'