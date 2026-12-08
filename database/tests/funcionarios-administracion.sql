-- ============================================================
/**
 * @file database/tests/funcionarios-administracion.sql
 *
 * @brief Verifica el contrato administrativo de funcionarios (HU-26.1 a
 * HU-26.4).
 *
 * @spec SDD-AC-01, SDD-TP-03
 *
 * @test Verifica el contrato administrativo de funcionarios (HU-26.1 a
 * HU-26.4).
 *
 * @scenario Prepara dos instituciones municipales y una identidad
 * administrativa. Registra, consulta, modifica y elimina un
 * funcionario; comprueba continuidad de la cuenta al cambiar su cédula
 * y revocación de la sesión al eliminarla. Contrasta protección por
 * incidencias y conservación de competencia de cierre.
 *
 * @expected Los cambios autorizados se reflejan en el listado; los
 * identificadores duplicados y las instituciones inexistentes se
 * rechazan. Las referencias de incidencias impiden la eliminación y
 * RR-90 impide perder competencia.
 *
 * @fixture fixtures/visitantes-prueba.sql, fixtures/hitos-prueba.sql,
 * fixtures/funcionarios-incidencias-prueba.sql
 *
 * @restriction RR-90
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe poder cambiar SESSION
 * AUTHORIZATION y asumir los roles indicados.
 *
 * @details Los casos negativos se aíslan mediante bloques EXCEPTION. Se
 * comprueba el tipo de error, su mensaje o la restricción según el
 * manejador original; una excepción de ensayo indica que una operación
 * indebida no fue rechazada.
 *
 * @transaction Los bloques BEGIN y ROLLBACK delimitan el ensayo. SET
 * CONSTRAINTS ALL IMMEDIATE comprueba las restricciones diferidas en
 * los puntos explícitos; ROLLBACK no equivale a confirmar la
 * transacción.
 *
 * @security Los datos de ensayo son ficticios. La preparación directa
 * bajo rv_owner y las llamadas bajo roles funcionales, cuando existen,
 * son contextos distintos; no se conceden permisos permanentes.
 *
 * @note La prueba de sesión comprueba la ausencia de resultados de
 * fn_validar_sesion, no el comportamiento de una cookie o un
 * dispositivo real. La captura de foreign_key_violation para el emisor
 * no exige una restricción determinada.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/03_reglas/funcionarios-administracion.sql
 *
 * @see database/04_seguridad/funcionarios-administracion.sql
 *
 * @see database/03_reglas/inicio-sesion.sql
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Delimita el contexto de prueba y permite revertirlo al final
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario de la base de datos.
 *
 * @security La preparación e inspección inicial se realizan con
 * rv_owner, no con los privilegios de los actores de aplicación.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y conserva el orden de los demás esquemas
 * de la sentencia. El ajuste LOCAL termina con la transacción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path = rutasvzla, pg_temp;

/**
 * @brief Incluir el fixture fixtures/visitantes-prueba.sql.
 *
 * @details El metacomando de psql resuelve la ruta respecto al archivo
 * consumidor y ejecuta su contenido en la sesión y transacción
 * actuales.
 */
\ir fixtures/visitantes-prueba.sql

/**
 * @brief Incluir el fixture fixtures/hitos-prueba.sql.
 *
 * @details El metacomando de psql resuelve la ruta respecto al archivo
 * consumidor y ejecuta su contenido en la sesión y transacción
 * actuales.
 */
\ir fixtures/hitos-prueba.sql

/**
 * @brief Preparar el territorio y las identidades administrativas.
 *
 * @details El fixture de hitos crea H1 en M. Se añade N y se asigna a
 * cada institución competencia exclusiva en uno de los municipios,
 * junto con su cuenta. El administrador se asocia a una cuenta
 * independiente.
 */
INSERT INTO estado VALUES ('Test EXP');
INSERT INTO municipio VALUES ('Test EXP','M');
SELECT pg_temp.crear_hitos('Test EXP','M','P','H1');
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('ADMIN-26','admin@example.test');
INSERT INTO cuenta_administrador VALUES ('ADMIN-26',:admin_id);
INSERT INTO municipio VALUES ('Test EXP','N');
INSERT INTO ente_publico VALUES ('G-26A','Oficina A','municipal','Enlace','Decreto'),
    ('G-26B','Oficina B','municipal','Enlace','Decreto');
INSERT INTO competencia VALUES ('G-26A','Test EXP','M'),('G-26B','Test EXP','N');
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS ente_a \gset
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS ente_b \gset
INSERT INTO cuenta_ente_publico VALUES ('G-26A',:ente_a),('G-26B',:ente_b);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
SELECT gen_random_uuid()::text AS clave \gset

/**
 * @brief Registrar al funcionario mediante la interfaz administrativa.
 *
 * @details Se utiliza V-1, documento de un visitante ya preparado, con
 * una cuenta propia de funcionario. La clave aleatoria queda en una
 * variable de psql para probar luego el acceso.
 *
 * @expected La cuenta se recupera como elegido desde G-26A.
 */
CALL sp_guardar_funcionario(NULL,'V-1','Ana Gil','Inspectora','G-26A',:'clave');
SELECT id_cuenta AS elegido FROM fn_funcionarios_admin('G-26A') WHERE cedula_funcionario='V-1' \gset

/**
 * @brief Comprobar el listado y los rechazos de alta.
 *
 * @details Se verifican las dos instituciones y el listado vacío de
 * G-26B. Se ensaya una cédula de funcionario duplicada y una
 * institución inexistente.
 *
 * @expected unique_violation y foreign_key_violation respectivamente.
 */
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_instituciones_para_funcionarios() WHERE rif_institucional IN ('G-26A','G-26B'))=2;
    ASSERT NOT EXISTS (SELECT FROM fn_funcionarios_admin('G-26B'));

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cédula duplicada».
     *
     * @expected unique_violation.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_guardar_funcionario(NULL,'V-1','Ana','Inspectora','G-26B',gen_random_uuid()::text);
        RAISE EXCEPTION 'Se aceptó una cédula duplicada';
    EXCEPTION WHEN unique_violation THEN NULL; END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una institución inexistente».
     *
     * @expected foreign_key_violation.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_guardar_funcionario(NULL,'F-INV','Ana','Inspectora','G-INVALIDO',gen_random_uuid()::text);
        RAISE EXCEPTION 'Se aceptó una institución inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
END $$;

/**
 * @brief Modificar la cédula y la adscripción conservando la cuenta.
 *
 * @details Se usa elegido para cambiar el identificador a F-NUEVA, el
 * cargo a Coordinadora y la institución a G-26B; NULL conserva la
 * contraseña según el escenario.
 *
 * @expected El funcionario sale del listado de A y aparece en B.
 */
CALL sp_guardar_funcionario(:elegido,'F-NUEVA','Ana Gil','Coordinadora','G-26B',NULL);
DO $$ BEGIN
    ASSERT NOT EXISTS (SELECT FROM fn_funcionarios_admin('G-26A'));
    ASSERT EXISTS (SELECT FROM fn_funcionarios_admin('G-26B') WHERE cedula_funcionario='F-NUEVA' AND cargo='Coordinadora');
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;

/**
 * @brief Verificar la autenticación con el nuevo identificador.
 *
 * @details Se adopta app_rv_auth y rol_autenticacion. El resultado debe
 * corresponder a elegido y rol_funcionario; \gset conserva la sesión
 * para la prueba de revocación.
 */
SELECT id_sesion AS sesion_funcionario FROM fn_iniciar_sesion('funcionario','F-NUEVA',:'clave')
WHERE id_cuenta=:elegido AND rol='rol_funcionario' \gset
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;

/**
 * @brief Eliminar al funcionario sin incidencias.
 *
 * @details El administrador solicita la eliminación. La consulta
 * posterior comprueba que F-NUEVA ya no está en el listado de G-26B.
 */
CALL sp_eliminar_funcionario(:elegido);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_funcionarios_admin('G-26B') WHERE cedula_funcionario='F-NUEVA'); END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;

/**
 * @brief Comprobar que la sesión anterior dejó de ser válida.
 *
 * @details El resultado booleano se captura en sesion_eliminada y \if
 * selecciona el caso de error cuando todavía existe una fila válida.
 *
 * @expected No se devuelve una sesión vigente.
 */
SELECT NOT EXISTS (SELECT FROM fn_validar_sesion(:'sesion_funcionario')) AS sesion_eliminada \gset
\if :sesion_eliminada
\else
    DO $$ BEGIN RAISE EXCEPTION 'La sesión de la cuenta eliminada sigue vigente'; END $$;
\endif
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Preparar tres funcionarios vinculados a reportes.
 *
 * @details El fixture crea un verificador, un responsable de cierre y
 * un emisor en G-26A. Se fuerzan las restricciones antes de regresar al
 * rol administrador.
 */
\ir fixtures/funcionarios-incidencias-prueba.sql
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;

/**
 * @brief Probar la protección de los tres funcionarios referenciados.
 *
 * @details El bucle intenta borrar cada funcionario listado. Para F-VER
 * y F-CIE comprueba además el mensaje sobre verificación o cierre.
 *
 * @expected foreign_key_violation y tres funcionarios conservados.
 */
DO $$
DECLARE protegido record;
BEGIN
    FOR protegido IN SELECT * FROM fn_funcionarios_admin('G-26A') LOOP

        /**
         * @brief Caso negativo de integridad o autorización.
         *
         * @scenario El caso falla si se alcanza el mensaje de ensayo:
         * «Se eliminó un funcionario con incidencias».
         *
         * @expected foreign_key_violation. El mensaje debe coincidir
         * con el patrón %verificó o cerró%.
         *
         * @details El manejador acepta el error indicado; si no ocurre,
         * RAISE EXCEPTION hace fallar el caso. Las operaciones del
         * subbloque con excepción se revierten.
         */
        BEGIN
            CALL sp_eliminar_funcionario(protegido.id_cuenta);
            RAISE EXCEPTION 'Se eliminó un funcionario con incidencias';
        EXCEPTION WHEN foreign_key_violation THEN
            IF protegido.cedula_funcionario IN ('F-VER','F-CIE') THEN
                ASSERT SQLERRM LIKE '%verificó o cerró%';
            END IF;
        END;
    END LOOP;
    ASSERT (SELECT count(*) FROM fn_funcionarios_admin('G-26A'))=3;
END $$;

/**
 * @brief Modificar el identificador del responsable de cierre.
 *
 * @details Se conserva la cuenta y la adscripción en G-26A al cambiar a
 * F-CAMBIO. Se fuerzan las restricciones para verificar la consistencia
 * referencial.
 */
CALL sp_guardar_funcionario(:cierre,'F-CAMBIO','Funcionario de cierre','Supervisor','G-26A',NULL);
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Rechazar el traslado que elimina competencia de cierre.
 *
 * @details El hito afectado está en M y G-26B solo tiene competencia en
 * N. Se intenta cambiar la adscripción de F-CAMBIO.
 *
 * @expected check_violation con prefijo RR-90:; se mantiene G-26A.
 */
DO $$ DECLARE cuenta_cierre integer; BEGIN
    SELECT id_cuenta INTO STRICT cuenta_cierre FROM fn_funcionarios_admin(NULL) WHERE cedula_funcionario='F-CAMBIO';
    BEGIN
        CALL sp_guardar_funcionario(cuenta_cierre,'F-CAMBIO','Funcionario de cierre','Supervisor','G-26B',NULL);
        RAISE EXCEPTION 'Se perdió la competencia de un cierre';
    EXCEPTION WHEN check_violation THEN ASSERT SQLERRM LIKE 'RR-90:%'; END;
    ASSERT EXISTS (SELECT FROM fn_funcionarios_admin('G-26A') WHERE id_cuenta=cuenta_cierre);
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv;

/**
 * @brief Contrastar los permisos del actor funcional.
 *
 * @details El login app_rv adopta rol_funcionario y se comprueba que no
 * tiene EXECUTE sobre el listado administrativo ni la eliminación.
 */
SET LOCAL ROLE rol_funcionario;
DO $$ BEGIN
    ASSERT NOT has_function_privilege(current_user,'fn_funcionarios_admin(text)','EXECUTE');
    ASSERT NOT has_function_privilege(current_user,'sp_eliminar_funcionario(integer)','EXECUTE');
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;

/**
 * @brief Rechazar una cuenta de ente bajo el rol administrativo.
 *
 * @details El rol permite entrar a la función, pero la resolución de
 * identidad debe impedir la consulta de instituciones cuando la cuenta
 * no es de administrador.
 *
 * @expected insufficient_privilege.
 */
SELECT set_config('app.id_cuenta', :'ente_a', true);
DO $$ BEGIN

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta ajena».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN PERFORM * FROM fn_instituciones_para_funcionarios(); RAISE EXCEPTION 'Se aceptó una cuenta ajena';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;