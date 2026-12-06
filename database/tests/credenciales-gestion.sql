-- ============================================================
/**
 * @file database/tests/credenciales-gestion.sql
 * @brief Reserva, destino, validador y reglas de credenciales.
 * @spec SDD-AC-03
 * @test Reserva, destino, validador y reglas de credenciales.
 * @scenario Ejecuta los casos y las comprobaciones definidos en el script.
 * @expected Se verifican las condiciones de adquisición y los rechazos esperados.
 * @fixture fixtures/experiencias-prueba.sql
 * @restriction RR-55
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 21 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

\encoding UTF8
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_temp;
\ir fixtures/experiencias-prueba.sql
SELECT id_cuenta AS visitante_id FROM cuenta_visitante WHERE cedula_pasaporte='V-1' \gset
SELECT id_cuenta AS otro_id FROM cuenta_visitante WHERE cedula_pasaporte='V-2' \gset
INSERT INTO experiencia_turistica VALUES ('Museo V08',CURRENT_DATE,'Visita',10,2,5,CURRENT_DATE+3,NULL);
INSERT INTO promueve VALUES ('Museo V08',CURRENT_DATE,'J-EXP');
INSERT INTO dirige VALUES ('Museo V08',CURRENT_DATE,'RTN-EXP','LIC-EXP');
INSERT INTO transcurre VALUES ('Museo V08',CURRENT_DATE,'Test EXP','M','Ruta');
INSERT INTO incluye VALUES ('Museo V08',CURRENT_DATE,'Test EXP','M','P','H1');
RESET ROLE;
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
-- HU-23.1: código único, vínculos completos y estado inicial. RR-55..59,72,73,127..132.
SELECT set_config('test.guia', :'guia_id', true);
DO $$
DECLARE codigo_generado varchar; guia integer := current_setting('test.guia')::int;
    promocion jsonb := jsonb_build_array('Museo V08', CURRENT_DATE);
    hito jsonb := '["Test EXP","M","P","H1"]';
    detalle text;
BEGIN
    BEGIN
        CALL sp_adquirir_credencial(CURRENT_DATE + 1 + time '10:30',10,1,hito,guia,NULL,codigo_generado);
        RAISE EXCEPTION 'Se aceptó una reserva a las 10:30';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_hora_entera';
    END;
    BEGIN
        CALL sp_adquirir_credencial(CURRENT_DATE+1,10,1,'["Test EXP","M","P","H2"]',guia,promocion,codigo_generado);
        RAISE EXCEPTION 'La promoción aceptó un destino ajeno';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_destino';
    END;
    BEGIN
        CALL sp_adquirir_credencial(CURRENT_DATE+1,10,3,hito,guia,promocion,codigo_generado);
        RAISE EXCEPTION 'La promoción aceptó un grupo demasiado grande';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_promocion';
    END;
    BEGIN
        CALL sp_adquirir_credencial(CURRENT_DATE+7,10,1,hito,guia,promocion,codigo_generado);
        RAISE EXCEPTION 'La promoción aceptó una visita fuera de vigencia';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_promocion';
    END;
    BEGIN
        CALL sp_adquirir_credencial(CURRENT_DATE+1,10,1,hito,current_setting('app.id_cuenta')::int,NULL,codigo_generado);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se aceptó una cuenta visitante como validador';
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS detalle=CONSTRAINT_NAME; ASSERT detalle='ck_credencial_validador';
    END;
    ASSERT NOT EXISTS (SELECT FROM fn_mis_credenciales());
END $$;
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
CALL sp_adquirir_credencial(CURRENT_DATE+2,15.50,2,'["Test EXP","M","P","H1"]',:guia_id,NULL,NULL) \gset
SELECT set_config('test.codigo', :'codigo', true);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT current_setting('test.codigo') ~ '^[[:alnum:]]{1,30}$';
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c WHERE c->>'estado'='emitido' AND (c->>'monto')::numeric=15.5
        AND c->>'destino'='H1' AND (c->>'beneficiarios')::int=2 AND c->>'experiencia' IS NULL);
END $$;
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN
    ASSERT NOT EXISTS (SELECT FROM fn_mis_credenciales());
    BEGIN CALL sp_cancelar_credencial(current_setting('test.codigo')::varchar);
        RAISE EXCEPTION 'Se canceló la credencial ajena';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('app.id_cuenta', :'visitante_id', true);
CALL sp_cancelar_credencial(:'codigo');
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() c WHERE c->>'estado'='cancelado');
    BEGIN CALL sp_cancelar_credencial(current_setting('test.codigo')::varchar);
        RAISE EXCEPTION 'Se canceló por segunda vez';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
SET CONSTRAINTS ALL DEFERRED;
-- El próximo martes a las 10 cae en el horario conocido de J-EXP (09:00–12:00).
SELECT (CURRENT_DATE + (2 - extract(isodow FROM CURRENT_DATE)::integer + 7) % 7 + 7 + time '10:00') AS proximo \gset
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
-- Simular el paso del tiempo sin depender de esperas reales.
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
ROLLBACK;
\echo 'OK: adquisición, consulta y cancelación de credenciales V08'
