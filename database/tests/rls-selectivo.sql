-- ============================================================
/**
 * @file database/tests/rls-selectivo.sql
 *
 * @brief Comprueba el aislamiento territorial mediante RLS selectivo y
 * las rutinas institucionales.
 *
 * @spec SDD-SEG
 *
 * @test Comprueba el aislamiento territorial mediante RLS selectivo y
 * las rutinas institucionales.
 *
 * @scenario Crea dos instituciones municipales con funcionarios e hitos
 * separados; reporta una incidencia por funcionario. Contrasta las
 * consultas públicas de las rutinas y las lecturas directas del rol
 * interno rv_reader.
 *
 * @expected Cada identidad obtiene sus registros territoriales y no los
 * ajenos. Se verifican atributos del lector, ENABLE RLS sin FORCE,
 * propiedad de cuatro funciones y ausencia de los privilegios directos
 * ensayados.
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
 * @note No demuestra RLS global: las políticas se verifican en
 * competencia e incidencia. Los roles de actor no reciben SELECT
 * directo para estas consultas. La prueba no abre conexiones
 * independientes ni valida el pool de la aplicación.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see specs/territory-heritage/reportes-conservacion/spec.md
 *
 * @see database/03_reglas/reportes-conservacion.sql
 *
 * @see docs/development/security.md
 *
 * @see database/04_seguridad/rls-selectivo.sql
 *
 * @see docs/development/rls-selectivo.md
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
 * @brief Inspeccionar el contrato de seguridad instalado.
 *
 * @expected rv_reader no inicia sesión ni evita RLS; las dos tablas
 * tienen RLS habilitado sin FORCE y las cuatro funciones pertenecen a
 * rv_reader con SECURITY DEFINER.
 */
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM pg_roles WHERE rolname='rv_reader' AND NOT rolcanlogin AND NOT rolbypassrls AND NOT rolsuper);
    ASSERT (SELECT count(*) FROM pg_class WHERE oid IN ('incidencia'::regclass,'competencia'::regclass) AND relrowsecurity AND NOT relforcerowsecurity)=2;
    ASSERT (SELECT count(*) FROM pg_proc WHERE oid IN ('fn_consultar_incidencias()'::regprocedure,'fn_detalle_incidencias_gestion()'::regprocedure,'fn_reporte_conservacion(varchar,varchar)'::regprocedure,'fn_consultar_territorio_conservacion()'::regprocedure) AND proowner='rv_reader'::regrole AND prosecdef)=4;
    ASSERT NOT pg_has_role('app_rv','rv_reader','MEMBER');
    ASSERT NOT has_table_privilege('rol_funcionario','incidencia','SELECT');
    ASSERT NOT has_table_privilege('rol_ente','competencia','SELECT');
    ASSERT NOT has_table_privilege('rv_reader','cuenta','SELECT');
    ASSERT NOT has_table_privilege('rv_reader','incidencia','UPDATE');
END $$;
INSERT INTO estado VALUES ('TEST RLS');
INSERT INTO municipio VALUES ('TEST RLS','A'),('TEST RLS','B');

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('TEST RLS','A','P','H1','H2');
SELECT pg_temp.crear_hitos('TEST RLS','B','P','H3');
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS ea \gset
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS eb \gset
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS fa \gset
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS fb \gset
INSERT INTO ente_publico VALUES ('TEST-RLS-EA','Ente A','municipal','Enlace','Decreto'),('TEST-RLS-EB','Ente B','municipal','Enlace','Decreto');
INSERT INTO cuenta_ente_publico VALUES ('TEST-RLS-EA',:ea),('TEST-RLS-EB',:eb);
INSERT INTO competencia VALUES ('TEST-RLS-EA','TEST RLS','A'),('TEST-RLS-EB','TEST RLS','B');
INSERT INTO funcionario VALUES ('TEST-RLS-FA','Funcionario A','Cargo'),('TEST-RLS-FB','Funcionario B','Cargo');
INSERT INTO cuenta_funcionario VALUES ('TEST-RLS-FA',:fa),('TEST-RLS-FB',:fb);
INSERT INTO pertenece_a VALUES ('TEST-RLS-FA','TEST-RLS-EA'),('TEST-RLS-FB','TEST-RLS-EB');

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
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_funcionario para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_funcionario;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'fa', true);
CALL sp_reportar_incidencia((statement_timestamp() AT TIME ZONE 'America/Caracas')::timestamp, (statement_timestamp() AT TIME ZONE 'America/Caracas')::date+3,'crítico','RLS A','{"nombre_estado":"TEST RLS","nombre_municipio":"A","nombre_parroquia":"P","nombre_hito":"H1"}','[]',NULL) \gset
SELECT set_config('test.rls_a', :'p_reporte', true);

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'fb', true);
CALL sp_reportar_incidencia((statement_timestamp() AT TIME ZONE 'America/Caracas')::timestamp, (statement_timestamp() AT TIME ZONE 'America/Caracas')::date+3,'crítico','RLS B','{"nombre_estado":"TEST RLS","nombre_municipio":"B","nombre_parroquia":"P","nombre_hito":"H3"}','[]',NULL) \gset
SELECT set_config('test.rls_b', :'p_reporte', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_b')::integer);
    ASSERT NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT NOT EXISTS (SELECT FROM jsonb_array_elements(fn_detalle_incidencias_gestion()) x WHERE (x->>'numero_reporte')::integer=current_setting('test.rls_a')::integer);
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'fa', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_b')::integer);
END $$;

/**
 * @brief Adoptar rol_ente para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_ente;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'ea', true);
DO $$
BEGIN
    ASSERT fn_consultar_territorio_conservacion()='[{"nombre_estado":"TEST RLS","nombre_municipio":"A"}]'::jsonb;
    ASSERT (fn_reporte_conservacion('TEST RLS','B')->>'disponibles')::integer=0;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'eb', true);
DO $$
BEGIN
    ASSERT fn_consultar_territorio_conservacion()='[{"nombre_estado":"TEST RLS","nombre_municipio":"B"}]'::jsonb;
    ASSERT (fn_reporte_conservacion('TEST RLS','A')->>'disponibles')::integer=0;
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
     * @brief Caso negativo: Consulta sin identidad aceptada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM fn_consultar_territorio_conservacion();
        RAISE EXCEPTION 'Consulta sin identidad aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Comprobar las políticas directamente bajo el lector interno.
 *
 * @security Se adopta desde la sesión autorizada de prueba, no desde
 * app_rv. Las identidades de los dos funcionarios delimitan las filas
 * visibles.
 *
 * @expected Cada funcionario obtiene su incidencia y una sola
 * competencia.
 */
SET LOCAL ROLE rv_reader;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'fa', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT NOT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_b')::integer);
    ASSERT (SELECT count(*) FROM competencia)=1;
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'fb', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_b')::integer);
    ASSERT NOT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT (SELECT count(*) FROM competencia)=1;
END $$;
RESET ROLE;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: RLS selectivo'