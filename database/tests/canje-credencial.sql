-- ============================================================
/**
 * @file database/tests/canje-credencial.sql
 *
 * @brief Verifica la validación y el canje único de credenciales en
 * V10.
 *
 * @spec SDD-AC-03
 *
 * @test Seis credenciales de prueba y cambios entre comercio, guía y
 * visitante.
 *
 * @scenario Prepara credenciales emitidas, canceladas, anticipadas,
 * caducadas y fuera de horario. Comprueba el rol y la identidad del
 * validador, los resultados JSONB y la cancelación entre consulta y
 * canje.
 *
 * @expected Solo GUIA y COMERCIO quedan canjeadas; los demás intentos
 * devuelven los resultados específicos que comprueba el script.
 *
 * @fixture fixtures/experiencias-prueba.sql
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
 * @note Los casos del minuto actual dependen del reloj real. La espera
 * de tres segundos reduce el riesgo de cruzar el límite del minuto,
 * pero no lo elimina. Las llamadas son secuenciales, no una prueba
 * concurrente.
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
\ir fixtures/experiencias-prueba.sql
SELECT id_cuenta AS visitante_id FROM cuenta_visitante WHERE cedula_pasaporte='V-1' \gset

/**
 * @brief Reducir la exposición al cambio de minuto.
 *
 * @details clock_timestamp obtiene la hora real, incluso dentro de una
 * transacción. Si quedan como máximo tres segundos del minuto,
 * pg_sleep(3) desplaza la preparación hacia el siguiente.
 *
 * @expected Se reduce, pero no se elimina, el riesgo temporal.
 */
DO $$ BEGIN
    IF extract(second FROM clock_timestamp()) >= 57 THEN PERFORM pg_sleep(3); END IF;
END $$;

/**
 * @brief Preparar las credenciales temporales.
 *
 * @details date_trunc fija el minuto corriente de Caracas. Los desfases
 * de cero, una hora, menos un minuto y un día permiten contrastar el
 * canje en el momento previsto, anticipado, vencido y cancelado.
 */
INSERT INTO credencial_digital
SELECT codigo, date_trunc('minute',clock_timestamp() AT TIME ZONE 'America/Caracas') + desfase, 10, 1, estado
FROM (VALUES ('GUIA',interval '0','emitido'), ('COMERCIO',interval '0','emitido'),
             ('DESPUES',interval '1 hour','emitido'), ('CADUCA',interval '-1 minute','emitido'),
             ('CANCELADA',interval '1 day','cancelado')) AS f(codigo,desfase,estado);

/**
 * @brief Preparar una reserva fuera de horario.
 *
 * @details El comercio del fixture abre los martes de 09:00 a 12:00; la
 * fecha sin hora corresponde a medianoche. Las relaciones posteriores
 * vinculan destinos, comprador y validador.
 */
INSERT INTO credencial_digital VALUES ('CERRADO', CURRENT_DATE+7,0,1,'emitido');
INSERT INTO reserva_comercio VALUES ('CERRADO','J-EXP');
INSERT INTO reserva_hito SELECT codigo_credencial,'Test EXP','M','P','H1' FROM credencial_digital
    WHERE codigo_credencial IN ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA');
INSERT INTO adquiere SELECT codigo_credencial,'V-1' FROM credencial_digital
    WHERE codigo_credencial IN ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA','CERRADO');
INSERT INTO valida SELECT codigo_credencial,CASE WHEN codigo_credencial IN ('COMERCIO','CERRADO') THEN :comercio_id ELSE :guia_id END
    FROM credencial_digital WHERE codigo_credencial IN ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA','CERRADO');

/**
 * @brief Validar el conjunto preparado.
 *
 * @details Se fuerzan las restricciones pendientes antes de abandonar
 * el rol propietario.
 */
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;

/**
 * @brief Contrastar una identidad incompatible con el rol de comercio.
 *
 * @details La sesión técnica asume rol_comercio, pero app.id_cuenta
 * identifica a un guía. El bloque debe rechazar esa combinación.
 *
 * @expected insufficient_privilege.
 */
SELECT set_config('app.id_cuenta', :'guia_id',true);
DO $$ BEGIN
    BEGIN
        PERFORM fn_validar_credencial('GUIA');
        RAISE EXCEPTION 'Se aceptó una cuenta de guía con el rol de comercio';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

/**
 * @brief Probar el contrato de canje del comercio.
 *
 * @details Se comprueba que el visitante no tiene EXECUTE, el comercio
 * no puede actualizar directamente y la firma antigua no existe. Se
 * ensayan código ausente, otro aliado sin exposición de fecha, servicio
 * cerrado, canje correcto y repetición.
 *
 * @expected inexistente, otro_aliado, fuera_horario, valida, canjeada y
 * ya_usada, según la llamada.
 */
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

/**
 * @brief Contrastar los estados y tiempos del guía.
 *
 * @details El primer bloque bajo rol_guia comprueba cancelación,
 * vencimiento, anticipación y canje correcto; vuelve a consultar el
 * estado tras el canje.
 *
 * @expected cancelada, vencida, anticipada, canjeada y ya_usada.
 */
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

/**
 * @brief Simular cancelación entre consulta y canje.
 *
 * @details El titular cancela DESPUES antes de que el guía intente
 * canjearla. La secuencia comprueba que el canje vuelve a evaluar el
 * estado vigente.
 *
 * @expected cancelada; no se trata de ejecución simultánea.
 */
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

    /**
     * @brief Comprobar el resultado persistido dentro de la
     * transacción.
     *
     * @details Como rv_owner se cuentan las credenciales canjeadas y se
     * comprueba el límite de vencimiento al cruzar medianoche.
     *
     * @expected Dos credenciales canjeadas y vencimiento a las 00:00
     * del día siguiente en el ejemplo.
     */
    ASSERT (SELECT count(*) FROM credencial_digital WHERE codigo_credencial IN
        ('GUIA','COMERCIO','DESPUES','CADUCA','CANCELADA','CERRADO') AND estado_credencial='canjeado')=2;
    ASSERT fn_vencimiento_credencial(timestamp '2026-12-02 23:59')=timestamp '2026-12-03 00:00';
END $$;

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;
\echo 'OK: V10, autenticidad, horario, actor asociado y canje único'