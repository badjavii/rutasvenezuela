-- ============================================================
/**
 * @file database/tests/canje-credencial.sql
 * @brief Canje de credenciales y autorización de sus validadores.
 * @spec SDD-AC-03
 * @test Canje de credenciales y autorización de sus validadores.
 * @scenario Ejecuta los casos y las comprobaciones definidos en el script.
 * @expected El canje autorizado cumple las condiciones temporales y de estado; los intentos
 * inválidos se rechazan.
 * @fixture fixtures/experiencias-prueba.sql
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

-- Evitar que cambie el minuto entre la preparación y el canje de prueba.
DO $$ BEGIN
    IF extract(second FROM clock_timestamp()) >= 57 THEN PERFORM pg_sleep(3); END IF;
END $$;
INSERT INTO credencial_digital
SELECT codigo, date_trunc('minute',clock_timestamp() AT TIME ZONE 'America/Caracas') + desfase, 10, 1, estado
FROM (VALUES ('GUIA',interval '0','emitido'), ('COMERCIO',interval '0','emitido'),
             ('DESPUES',interval '1 hour','emitido'), ('CADUCA',interval '-1 minute','emitido'),
             ('CANCELADA',interval '1 day','cancelado')) AS f(codigo,desfase,estado);
-- Un servicio cuya hora programada cae fuera de su horario del martes 09:00–12:00.
INSERT INTO credencial_digital VALUES ('CERRADO', CURRENT_DATE+7,0,1,'emitido');
INSERT INTO reserva_comercio VALUES ('CERRADO','J-EXP');
INSERT INTO reserva_hito SELECT codigo_credencial,'Test EXP','M','P','H1' FROM credencial_digital
    WHERE codigo_credencial IN ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA');
INSERT INTO adquiere SELECT codigo_credencial,'V-1' FROM credencial_digital
    WHERE codigo_credencial IN ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA','CERRADO');
INSERT INTO valida SELECT codigo_credencial,CASE WHEN codigo_credencial IN ('COMERCIO','CERRADO') THEN :comercio_id ELSE :guia_id END
    FROM credencial_digital WHERE codigo_credencial IN ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA','CERRADO');
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'guia_id',true);
DO $$ BEGIN
    BEGIN
        PERFORM fn_validar_credencial('GUIA');
        RAISE EXCEPTION 'Se aceptó una cuenta de guía con el rol de comercio';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('app.id_cuenta', :'comercio_id',true);
DO $$
DECLARE r jsonb;
BEGIN
    ASSERT NOT has_function_privilege('rol_visitante','fn_validar_credencial(varchar)','EXECUTE');
    ASSERT NOT has_function_privilege('rol_visitante','sp_canjear_credencial(varchar)','EXECUTE');
    ASSERT NOT has_table_privilege('credencial_digital','UPDATE');
    ASSERT to_regprocedure('fn_revisar_credencial(varchar,boolean)') IS NULL;
    ASSERT fn_validar_credencial('AUSENTE')->>'resultado'='inexistente';
    CALL sp_canjear_credencial('GUIA',r); ASSERT r->>'resultado'='otro_aliado';
    ASSERT NOT (r ? 'fecha');
    CALL sp_canjear_credencial('CERRADO',r); ASSERT r->>'resultado'='fuera_horario';
    ASSERT fn_validar_credencial('COMERCIO')->>'resultado'='valida';
    CALL sp_canjear_credencial('COMERCIO',r); ASSERT r->>'resultado'='canjeada';
    CALL sp_canjear_credencial('COMERCIO',r); ASSERT r->>'resultado'='ya_usada';
END $$;
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia_id',true);
DO $$
DECLARE r jsonb;
BEGIN
    ASSERT fn_validar_credencial('CANCELADA')->>'estado'='cancelado';
    CALL sp_canjear_credencial('CANCELADA',r); ASSERT r->>'resultado'='cancelada';
    CALL sp_canjear_credencial('CADUCA',r); ASSERT r->>'resultado'='vencida';
    CALL sp_canjear_credencial('DESPUES',r); ASSERT r->>'resultado'='anticipada';
    ASSERT fn_validar_credencial('GUIA')->>'estado'='emitido';
    CALL sp_canjear_credencial('GUIA',r); ASSERT r->>'resultado'='canjeada';
    ASSERT fn_validar_credencial('GUIA')->>'resultado'='ya_usada';
END $$;
-- Entre la consulta de V10 y el canje el visitante puede cancelar desde V08.
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitante_id',true);
CALL sp_cancelar_credencial('DESPUES');
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia_id',true);
DO $$ DECLARE r jsonb; BEGIN
    CALL sp_canjear_credencial('DESPUES',r); ASSERT r->>'resultado'='cancelada';
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM credencial_digital WHERE codigo_credencial IN
        ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA','CERRADO') AND estado_credencial='canjeado')=2;
    ASSERT fn_vencimiento_credencial(timestamp '2026-12-02 23:59')=timestamp '2026-12-03 00:00';
END $$;
ROLLBACK;
\echo 'OK: V10, autenticidad, horario, actor asociado y canje único'
