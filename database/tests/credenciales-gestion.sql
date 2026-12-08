-- ============================================================
/**
 * @file database/tests/credenciales-gestion.sql
 *
 * @brief Verifica la adquisición, consulta y cancelación de
 * credenciales en V08.
 *
 * @spec SDD-AC-03
 *
 * @test HU-23.1; RR-55 a RR-59, RR-72, RR-73 y RR-127 a RR-132 según el
 * escenario original.
 *
 * @scenario Prepara una promoción limitada a H1 y contrasta cinco
 * solicitudes inválidas. Adquiere credenciales con y sin promoción,
 * comprueba códigos, propiedad y cancelación, y simula el vencimiento y
 * el canje con cambios directos de ensayo bajo rv_owner.
 *
 * @expected Los destinos, horarios, grupos y validadores inválidos se
 * rechazan; las credenciales válidas quedan asociadas al visitante y
 * los estados terminales impiden nuevas cancelaciones.
 *
 * @fixture fixtures/experiencias-prueba.sql
 *
 * @restriction RR-55 a RR-59, RR-72, RR-73, RR-127 a RR-132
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
 * @security Las cuentas de ensayo son ficticias y no se deben
 * reutilizar en producción. Los cambios de rol y de app.id_cuenta
 * reproducen los contextos de autorización del contrato SQL.
 *
 * @note La prueba de comercio a medianoche también utiliza una cuenta
 * de guía como validador; la captura de check_violation no aísla cuál
 * condición motivó el rechazo.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/03_reglas/credenciales-gestion.sql
 *
 * @see database/04_seguridad/credenciales-gestion.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Establecer la codificación del cliente.
 *
 * @details El metacomando de psql fija UTF8 para interpretar los textos
 * de ensayo.
 */
\encoding UTF8

/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Las operaciones permanecen en la misma transacción hasta
 * ROLLBACK; no se confirma la preparación.
 */
BEGIN;
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres de la prueba.
 *
 * @details Prioriza rutasvzla y conserva los demás esquemas de la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Los esquemas de búsqueda deben pertenecer a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_temp;

/**
 * @brief Preparar visitantes, aliados y destinos.
 *
 * @details Se capturan las cuentas V-1 y V-2 y se registra la promoción
 * Museo V08 con vigencia hasta CURRENT_DATE+3, grupo máximo de dos y H1
 * como destino incluido.
 */
\ir fixtures/experiencias-prueba.sql
SELECT id_cuenta AS visitante_id FROM cuenta_visitante WHERE cedula_pasaporte='V-1' \gset
SELECT id_cuenta AS otro_id FROM cuenta_visitante WHERE cedula_pasaporte='V-2' \gset
INSERT INTO experiencia_turistica VALUES ('Museo V08',CURRENT_DATE,'Visita',10,2,5,CURRENT_DATE+3,NULL);
INSERT INTO promueve VALUES ('Museo V08',CURRENT_DATE,'J-EXP');
INSERT INTO dirige VALUES ('Museo V08',CURRENT_DATE,'RTN-EXP','LIC-EXP');
INSERT INTO transcurre VALUES ('Museo V08',CURRENT_DATE,'Test EXP','M','Ruta');
INSERT INTO incluye VALUES ('Museo V08',CURRENT_DATE,'Test EXP','M','P','H1');
RESET ROLE;

/**
 * @brief Adoptar el contexto funcional de visitante.
 *
 * @details El primer bloque comprueba ausencia inicial de credenciales
 * propias, prohibición de INSERT directo, permisos por firma y
 * disponibilidad de al menos cuatro destinos.
 */
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitante_id', true);
DO $$ BEGIN
    ASSERT NOT EXISTS (SELECT FROM fn_mis_credenciales());
    ASSERT NOT has_table_privilege('credencial_digital','INSERT');
    ASSERT has_function_privilege('sp_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb)','EXECUTE');
    ASSERT NOT has_function_privilege('rol_comercio','sp_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb)','EXECUTE');
    ASSERT to_regprocedure('fn_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb)') IS NULL;
    ASSERT NOT has_function_privilege('rol_comercio','fn_mis_credenciales()','EXECUTE');
    ASSERT jsonb_array_length(fn_opciones_credencial()->'destinations') >= 4;
END $$;

/**
 * @brief Transferir el identificador de guía al bloque PL/pgSQL.
 *
 * @details La variable psql se guarda en una configuración local
 * test.guia y se lee con current_setting dentro del cuerpo DO. Los
 * cinco casos negativos usan el contrato de adquisición.
 */
SELECT set_config('test.guia', :'guia_id', true);
DO $$
DECLARE codigo_generado varchar; guia integer := current_setting('test.guia')::int;
    promocion jsonb := jsonb_build_array('Museo V08', CURRENT_DATE);
    hito jsonb := '["Test EXP","M","P","H1"]';
    detalle text;
BEGIN
    BEGIN

        /**
         * @brief Rechazar hora no entera.
         *
         * @details Se solicita 10:30 en lugar de una hora exacta.
         *
         * @expected check_violation; ck_credencial_hora_entera.
         */
        CALL sp_adquirir_credencial(CURRENT_DATE + 1 + time '10:30',10,1,hito,guia,NULL,codigo_generado);
        RAISE EXCEPTION 'Se aceptó una reserva a las 10:30';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_hora_entera';
    END;
    BEGIN

        /**
         * @brief Rechazar destino ajeno a la promoción.
         *
         * @details H2 existe, pero no se incluye en Museo V08.
         *
         * @expected ck_credencial_destino.
         */
        CALL sp_adquirir_credencial(CURRENT_DATE+1,10,1,'["Test EXP","M","P","H2"]',guia,promocion,codigo_generado);
        RAISE EXCEPTION 'La promoción aceptó un destino ajeno';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_destino';
    END;
    BEGIN

        /**
         * @brief Rechazar exceso de beneficiarios.
         *
         * @details Se solicitan tres plazas frente al límite de dos.
         *
         * @expected ck_credencial_promocion.
         */
        CALL sp_adquirir_credencial(CURRENT_DATE+1,10,3,hito,guia,promocion,codigo_generado);
        RAISE EXCEPTION 'La promoción aceptó un grupo demasiado grande';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_promocion';
    END;
    BEGIN

        /**
         * @brief Rechazar reserva fuera de vigencia.
         *
         * @details La visita se solicita siete días después de
         * CURRENT_DATE.
         *
         * @expected ck_credencial_promocion.
         */
        CALL sp_adquirir_credencial(CURRENT_DATE+7,10,1,hito,guia,promocion,codigo_generado);
        RAISE EXCEPTION 'La promoción aceptó una visita fuera de vigencia';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_promocion';
    END;
    BEGIN

        /**
         * @brief Rechazar cuenta de visitante como validador.
         *
         * @details Se usa la cuenta del propio adquirente y se fuerzan
         * las restricciones.
         *
         * @expected ck_credencial_validador.
         */
        CALL sp_adquirir_credencial(CURRENT_DATE+1,10,1,hito,current_setting('app.id_cuenta')::int,NULL,codigo_generado);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una cuenta visitante como validador';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_validador';
    END;
    ASSERT NOT EXISTS (SELECT FROM fn_mis_credenciales());
END $$;

/**
 * @brief Adquirir la credencial vinculada a la promoción.
 *
 * @details \gset promo_ agrega el prefijo al resultado de CALL;
 * test.promocion transporta el código al bloque. Se comprueban la
 * experiencia y la hora de visita.
 */
CALL sp_adquirir_credencial(CURRENT_DATE+1+time '10:00',10,2,'["Test EXP","M","P","H1"]',
    :guia_id,jsonb_build_array('Museo V08',CURRENT_DATE),NULL) \gset promo_
SELECT set_config('test.promocion', :'promo_codigo', true);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c
        WHERE c->>'codigo'=current_setting('test.promocion') AND c->>'experiencia'='Museo V08'
          AND (c->>'fecha')::timestamp::time=time '10:00');
END $$;
SET CONSTRAINTS ALL DEFERRED;

/**
 * @brief Adquirir una credencial sin promoción.
 *
 * @details Se captura el código, se fuerza la validación y se verifica
 * su formato alfanumérico de uno a treinta caracteres. También se
 * comprueban estado, monto, destino, beneficiarios y ausencia de
 * experiencia.
 */
CALL sp_adquirir_credencial(CURRENT_DATE+2,15.50,2,'["Test EXP","M","P","H1"]',:guia_id,NULL,NULL) \gset
SELECT set_config('test.codigo', :'codigo', true);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT current_setting('test.codigo') ~ '^[[:alnum:]]{1,30}$';
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c WHERE c->>'estado'='emitido' AND (c->>'monto')::numeric=15.5
        AND c->>'destino'='H1' AND (c->>'beneficiarios')::int=2 AND c->>'experiencia' IS NULL);
END $$;

/**
 * @brief Contrastar el aislamiento por titular.
 *
 * @details Se cambia a V-2 sin cambiar el rol visitante. La consulta
 * debe estar vacía y cancelar la credencial de V-1 debe fallar.
 *
 * @expected insufficient_privilege.
 */
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN
    ASSERT NOT EXISTS (SELECT FROM fn_mis_credenciales());
    BEGIN CALL sp_cancelar_credencial(current_setting('test.codigo')::varchar);
        RAISE EXCEPTION 'Se canceló la credencial ajena';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('app.id_cuenta', :'visitante_id', true);

/**
 * @brief Cancelar como titular y rechazar la repetición.
 *
 * @details Se restaura la identidad V-1. Tras cancelar, la consulta
 * debe reflejar cancelado; una segunda cancelación debe fallar.
 *
 * @expected check_violation para el segundo intento.
 */
CALL sp_cancelar_credencial(:'codigo');
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c WHERE c->>'estado'='cancelado');
    BEGIN CALL sp_cancelar_credencial(current_setting('test.codigo')::varchar);
        RAISE EXCEPTION 'Se canceló por segunda vez';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
SET CONSTRAINTS ALL DEFERRED;

/**
 * @brief Calcular una cita comercial dentro del horario.
 *
 * @details ISODOW representa martes con 2; el módulo siete calcula el
 * desplazamiento y se agregan siete días para garantizar una fecha
 * futura. La cita queda a las 10:00, dentro de 09:00–12:00.
 */
SELECT (CURRENT_DATE + (2 - extract(isodow FROM CURRENT_DATE)::integer + 7) % 7 + 7 + time '10:00') AS proximo \gset

/**
 * @brief Reservar el comercio y verificar códigos distintos.
 *
 * @details La credencial de servicio se captura con el prefijo nueva_ y
 * se copia a servicio. Se compara su código con la reserva previa y se
 * ensaya una reserva a medianoche con validador guía.
 *
 * @expected Códigos diferentes y check_violation para el caso negativo.
 */
CALL sp_adquirir_credencial(:'proximo',0,1,'["J-EXP"]',:comercio_id,NULL,NULL) \gset nueva_
\set servicio :nueva_codigo
SELECT set_config('test.servicio', :'servicio', true),set_config('test.guia', :'guia_id', true);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ DECLARE codigo_generado varchar; BEGIN
    ASSERT current_setting('test.codigo') <> current_setting('test.servicio');
    BEGIN
        CALL sp_adquirir_credencial(CURRENT_DATE+2,1,1,'["J-EXP"]',current_setting('test.guia')::int,NULL,codigo_generado);
        RAISE EXCEPTION 'Se reservó un comercio a medianoche';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Simular vencimiento sin esperar.
 *
 * @details El propietario mueve la fecha de la reserva de servicio al
 * día anterior. Al regresar a V-1 se verifica que la consulta informa
 * vencido y no permite cancelar.
 *
 * @expected check_violation para la cancelación.
 */
UPDATE credencial_digital SET fecha_hora_programada=CURRENT_DATE-1 WHERE codigo_credencial=:'servicio';
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitante_id', true);
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c WHERE c->>'codigo'=current_setting('test.servicio') AND c->>'estado'='vencido');
    BEGIN CALL sp_cancelar_credencial(current_setting('test.servicio')::varchar);
        RAISE EXCEPTION 'Se canceló una credencial vencida';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Simular el estado canjeado.
 *
 * @details El propietario establece el estado directamente para aislar
 * la prueba de cancelación. La consulta del visitante debe reflejar
 * canjeado y rechazar la operación.
 *
 * @expected check_violation para la cancelación.
 */
UPDATE credencial_digital SET estado_credencial='canjeado' WHERE codigo_credencial=:'servicio';
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitante_id', true);
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c WHERE c->>'estado'='canjeado');
    BEGIN CALL sp_cancelar_credencial(current_setting('test.servicio')::varchar);
        RAISE EXCEPTION 'Se canceló una credencial canjeada';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;
\echo 'OK: adquisición, consulta y cancelación de credenciales V08'