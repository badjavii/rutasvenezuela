-- ============================================================
/**
 * @file database/tests/visitantes-administracion.sql
 *
 * @author Valeria Loreto
 *
 * @brief Comprueba las operaciones administrativas de visitantes
 * (HU-09.1 a HU-09.4).
 *
 * @spec SDD-AC-01
 *
 * @test Comprueba las operaciones administrativas de visitantes
 * (HU-09.1 a HU-09.4).
 *
 * @scenario Prepara V-1 con ruta propia, contratación, credencial,
 * recorrido y evaluación. Crea, edita y elimina un visitante libre,
 * modifica el documento de V-1 y ensaya conservación y rotación de
 * contraseña mediante autenticación.
 *
 * @expected Se conservan las asociaciones tras el cambio de documento,
 * se rechazan duplicados y eliminación con dependencias, la clave nueva
 * permite acceder y la anterior se rechaza; la sesión de la cuenta
 * eliminada deja de validarse.
 *
 * @fixture fixtures/experiencias-prueba.sql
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
 * @note El caso de eliminación comprueba un mensaje que enumera cinco
 * dependencias, no cinco bloqueos aislados. La sesión previa se
 * comprueba después de eliminar la cuenta, no inmediatamente después de
 * rotar su clave.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see database/03_reglas/visitantes-administracion.sql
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
SET LOCAL search_path = rutasvzla, pg_temp;

/**
 * @brief Incluir fixtures/experiencias-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/experiencias-prueba.sql

/**
 * @brief Construir una contratación de guía para V-1.
 *
 * @details Se crea una ruta fija con la secuencia de Ruta, se adscribe
 * el guía y se vincula la contratación al visitante, guía y ruta.
 */
INSERT INTO ruta_turistica VALUES ('Test EXP','M','Ruta fija',90,'08:00','baja');
INSERT INTO ruta_fija VALUES ('Test EXP','M','Ruta fija');
INSERT INTO conforma SELECT estado_ruta,municipio_ruta,'Ruta fija',estado_hito,municipio_hito,
    parroquia_hito,nombre_hito,orden FROM conforma WHERE nombre_ruta='Ruta';
INSERT INTO sirve VALUES ('RTN-EXP','LIC-EXP','Test EXP','M','Ruta fija');
INSERT INTO contratacion(fecha_contratacion) VALUES (CURRENT_DATE) RETURNING nro_contratacion AS contrato \gset
INSERT INTO contrata_visitante VALUES (:contrato,'V-1');
INSERT INTO contrata_guia VALUES (:contrato,'RTN-EXP','LIC-EXP');
INSERT INTO contrata_ruta VALUES (:contrato,'Test EXP','M','Ruta fija');

/**
 * @brief Preparar una credencial del visitante.
 *
 * @details V18-TEST reserva H1 para el día siguiente y se asocia al
 * guía validador.
 */
INSERT INTO credencial_digital VALUES ('V18-TEST',CURRENT_DATE+1,10,1,'emitido');
INSERT INTO adquiere VALUES ('V18-TEST','V-1');
INSERT INTO reserva_hito VALUES ('V18-TEST','Test EXP','M','P','H1');
INSERT INTO valida VALUES ('V18-TEST',:guia_id);

/**
 * @brief Preparar el historial y la evaluación de V-1.
 *
 * @details El recorrido del día anterior se completa con pasos por H1 y
 * H2 y respalda EV-V18.
 */
INSERT INTO recorrido(fecha_hora_inicio) VALUES (CURRENT_DATE-1) RETURNING id_recorrido AS recorrido_id \gset
INSERT INTO realiza VALUES (:recorrido_id,'V-1');
INSERT INTO sobre VALUES (:recorrido_id,'Test EXP','M','Ruta');
INSERT INTO transita VALUES (:recorrido_id,'Test EXP','M','P','H1',CURRENT_DATE-1+time '08:00'),
    (:recorrido_id,'Test EXP','M','P','H2',CURRENT_DATE-1+time '09:00');
UPDATE recorrido SET fecha_hora_fin=CURRENT_DATE-1+time '10:00',estado_recorrido='completado' WHERE id_recorrido=:recorrido_id;
INSERT INTO evaluacion_experiencia VALUES ('EV-V18',4,4,'Buen paseo',CURRENT_DATE,true);
INSERT INTO respaldada_por VALUES ('EV-V18',:recorrido_id);
INSERT INTO evalua_ruta VALUES ('EV-V18','Test EXP','M','Ruta');
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('V-NUEVO','prueba@example.test');
INSERT INTO cuenta_administrador VALUES ('V-NUEVO',:admin_id);
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_admin;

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
DECLARE
    nueva integer;
    con_ruta integer;
    clave text := gen_random_uuid()::text;
BEGIN

    /**
     * @brief Registrar un visitante con el documento usado por un
     * administrador.
     *
     * @expected Se crea una cuenta de visitante distinta y se consulta
     * Ana con grupo A+. La coincidencia de documento entre tipos de
     * actor no impide el alta.
     */
    CALL sp_guardar_visitante(NULL,'V-NUEVO','Ana','Paz','Venezuela','español','000','A+','Ninguna',clave);
    SELECT id_cuenta INTO STRICT nueva FROM fn_visitantes_admin() WHERE cedula_pasaporte='V-NUEVO';
    ASSERT EXISTS (SELECT FROM fn_visitantes_admin() WHERE id_cuenta=nueva AND nombres='Ana' AND grupo_sanguineo='A+');

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un registro duplicado. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_guardar_visitante(NULL,'V-NUEVO','Ana','Paz','Venezuela','español','000','A+','Ninguna',clave);
        RAISE EXCEPTION 'Se aceptó un registro duplicado';
    EXCEPTION WHEN unique_violation THEN NULL; END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un documento duplicado en la edición. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_guardar_visitante(nueva,'V-1','Ana','Paz','Venezuela','español','000','A+','Ninguna',NULL);
        RAISE EXCEPTION 'Se aceptó un documento duplicado en la edición';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    SELECT id_cuenta INTO STRICT con_ruta FROM fn_visitantes_admin() WHERE cedula_pasaporte='V-1';

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se eliminó al dueño de una ruta. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        CALL sp_eliminar_visitante(con_ruta);
        RAISE EXCEPTION 'Se eliminó al dueño de una ruta';
    EXCEPTION WHEN foreign_key_violation THEN
        ASSERT SQLERRM LIKE '%recorridos%evaluaciones%credenciales%rutas propias%contrataciones de guía%';
    END;

    /**
     * @brief Modificar documentos y datos personales.
     *
     * @details Se cambia el documento del visitante con dependencias y
     * el de la cuenta nueva, sin suministrar contraseña nueva.
     *
     * @expected Se mantienen los identificadores de cuenta y las
     * asociaciones comprobadas posteriormente.
     */
    CALL sp_guardar_visitante(con_ruta,'V-RENOMBRADO','Nuevo','Apellido','Venezuela','español','000','A+','Ninguna',NULL);
    CALL sp_guardar_visitante(nueva,'P-EDIT','Ana María','Paz','Perú','español','111','AB-','Rampa',NULL);
    ASSERT EXISTS (SELECT FROM fn_visitantes_admin() WHERE id_cuenta=nueva AND cedula_pasaporte='P-EDIT'
        AND pais_origen='Perú' AND telefono_emergencia='111' AND accesibilidad='Rampa');
    CALL sp_eliminar_visitante(nueva);
    ASSERT NOT EXISTS (SELECT FROM fn_visitantes_admin() WHERE id_cuenta=nueva);
    ASSERT NOT has_table_privilege('visitante','SELECT');
END $$;

/**
 * @brief Preparar la comprobación de conservación y rotación de
 * contraseña.
 *
 * @details Genera dos claves de ensayo. Una edición con NULL conserva
 * la primera; la rotación establece la segunda. Se comprueba el acceso
 * mediante app_rv_auth.
 */
SELECT gen_random_uuid()::text AS primera, gen_random_uuid()::text AS segunda \gset
CALL sp_guardar_visitante(NULL,'V-CLAVE','Alba','Luna','Venezuela','español','000','AB+','Rampa',:'primera');
SELECT id_cuenta AS rotada_id FROM fn_visitantes_admin() WHERE cedula_pasaporte='V-CLAVE' \gset
CALL sp_guardar_visitante(:rotada_id,'V-CLAVE','Alba','Luna','Venezuela','español','000','AB+','Rampa',NULL);
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_auth.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_auth;

/**
 * @brief Adoptar rol_autenticacion para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_autenticacion;
SELECT id_sesion AS sesion_previa FROM fn_iniciar_sesion('visitante','V-CLAVE',:'primera') \gset
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;
CALL sp_guardar_visitante(:rotada_id,'V-CLAVE','Alba','Luna','Venezuela','español','000','AB+','Rampa',:'segunda');
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_auth.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_auth;

/**
 * @brief Adoptar rol_autenticacion para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_autenticacion;

/**
 * @brief Comprobar el rechazo de la contraseña anterior de V-CLAVE.
 *
 * @param p_clave Contraseña anterior de ensayo (text).
 *
 * @return void; termina sin valor si la autenticación falla con
 * invalid_password.
 *
 * @exception raise_exception Si se acepta la contraseña anterior.
 *
 * @security Se crea y ejecuta en el contexto rol_autenticacion de la
 * sesión de prueba.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE FUNCTION pg_temp.comprobar_clave_anterior(p_clave text) RETURNS void LANGUAGE plpgsql AS $$

/**
 * @brief Comprobar el rechazo del caso negativo.
 *
 * @details Si se admite la operación, el ensayo falla con el
 * diagnóstico: Se aceptó la contraseña anterior. El subbloque revierte
 * sus cambios al capturar la excepción.
 *
 * @expected invalid_password.
 */
BEGIN
    PERFORM * FROM fn_iniciar_sesion('visitante','V-CLAVE',p_clave);
    RAISE EXCEPTION 'Se aceptó la contraseña anterior';
EXCEPTION WHEN invalid_password THEN NULL;
END;
$$;
SELECT pg_temp.comprobar_clave_anterior(:'primera');
SELECT EXISTS (SELECT FROM fn_iniciar_sesion('visitante','V-CLAVE',:'segunda')
                WHERE id_cuenta=:rotada_id AND rol='rol_visitante') AS acceso_correcto \gset
\if :acceso_correcto
\else
  DO $$ BEGIN RAISE EXCEPTION 'Falló la verificación de contraseña del visitante'; END $$;
\endif
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;
CALL sp_eliminar_visitante(:rotada_id);
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_auth.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_auth;

/**
 * @brief Adoptar rol_autenticacion para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_autenticacion;

/**
 * @brief Comprobar la sesión anterior después de eliminar la cuenta.
 *
 * @expected La función de validación no devuelve filas; psql comprueba
 * el booleano capturado por gset.
 */
SELECT NOT EXISTS (SELECT FROM fn_validar_sesion(:'sesion_previa')) AS sesion_eliminada \gset
\if :sesion_eliminada
\else
  DO $$ BEGIN RAISE EXCEPTION 'Una sesión de la cuenta eliminada sigue siendo válida'; END $$;
\endif
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Inspeccionar las asociaciones del visitante renombrado.
 *
 * @expected crea, adquiere, realiza y contrata_visitante contienen
 * V-RENOMBRADO.
 */
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM crea WHERE cedula_pasaporte='V-RENOMBRADO');
    ASSERT EXISTS (SELECT FROM adquiere WHERE cedula_pasaporte='V-RENOMBRADO');
    ASSERT EXISTS (SELECT FROM realiza WHERE cedula_pasaporte='V-RENOMBRADO');
    ASSERT EXISTS (SELECT FROM contrata_visitante WHERE cedula_pasaporte='V-RENOMBRADO');
END $$;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_admin;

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
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_visitantes_admin(); RAISE EXCEPTION 'Identidad ajena aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET LOCAL SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;
DO $$ BEGIN
    ASSERT NOT has_function_privilege(current_user,'sp_eliminar_visitante(integer)','EXECUTE');
    ASSERT NOT has_function_privilege(current_user,'fn_visitantes_admin()','EXECUTE');
END $$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;