-- ============================================================
/**
 * @file database/tests/datos-credenciales.sql
 *
 * @brief Comprueba la disponibilidad de las reservas y las métricas de
 * demostración de V08, V10 y RP-2.
 *
 * @spec SDD-AC-03, SDD-AC-06
 *
 * @test Comprueba la disponibilidad de las reservas y las métricas de
 * demostración de V08, V10 y RP-2.
 *
 * @scenario Consulta la reserva DEMO-V-CRED-01 desde el visitante y el
 * guía, y compara el desempeño de la edición de defensa desde sus dos
 * aliados. Inspecciona las doce ediciones Caracas y los destinos de las
 * 36 credenciales de RP-2.
 *
 * @expected La reserva tiene dos beneficiarios; ambos aliados consultan
 * la edición con monto 20 y cupo 8. Las métricas y las reservas
 * coinciden con los valores preparados por la carga.
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. La sesión de prueba debe poder cambiar
 * SESSION AUTHORIZATION y asumir los roles indicados.
 *
 * @details Las consultas inspeccionan los registros persistentes de
 * demostración; las aserciones y excepciones señalan las discrepancias
 * con los valores esperados.
 *
 * @transaction No se insertan datos de ensayo. Los bloques
 * transaccionales delimitan los ajustes de rol y contexto; se conservan
 * los datos persistentes.
 *
 * @security Las consultas deben ejecutarse desde la sesión autorizada
 * de pruebas; las identidades de actor se establecen por el script
 * cuando corresponde.
 *
 * @note No realiza el canje ni modifica las credenciales. Acepta
 * anticipada, valida o vencida según el instante de ejecución. El
 * agregado de doce ediciones no verifica por sí mismo el orden o la
 * paginación de V11 y V20.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/05_datos/credenciales-gestion.sql
 *
 * @see database/05_datos/reportes-promociones.sql
 *
 * @see database/03_reglas/reportes-promociones.sql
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
SET LOCAL search_path TO rutasvzla, pg_temp;

/**
 * @brief Recuperar los identificadores de los aliados y del titular.
 *
 * @details Las consultas sobre las asociaciones cargadas usan los
 * resultados de SELECT mediante el metacomando \gset, que define las
 * variables visitante, guia y comercio_rp2 sin fijar números de cuenta
 * en el script.
 */
SELECT id_cuenta AS visitante FROM cuenta_visitante WHERE cedula_pasaporte='DEMO-S-V1' \gset
SELECT id_cuenta AS guia FROM cuenta_guia WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101' \gset
SELECT id_cuenta AS comercio_rp2 FROM cuenta_comercio WHERE rif_juridico='J-DEMO-S-01' \gset
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitante', true);

/**
 * @brief Consultar la reserva desde la identidad del visitante.
 *
 * @details fn_mis_credenciales devuelve elementos JSONB; se filtra el
 * código de defensa, el nombre del destino y la cantidad de
 * beneficiarios.
 *
 * @expected DEMO-V-CRED-01 corresponde al centro histórico y tiene dos
 * beneficiarios.
 */
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() AS item
        WHERE item->>'codigo'='DEMO-V-CRED-01' AND item->>'destino'='Centro histórico de demostración'
        AND (item->>'beneficiarios')::integer=2);
END $$;
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia', true);

/**
 * @brief Validar la reserva como el guía asociado.
 *
 * @details El resultado depende de la fecha y hora del ensayo; se
 * aceptan los tres resultados temporales indicados sin efectuar el
 * canje.
 *
 * @expected anticipada, valida o vencida.
 */
DO $$ BEGIN
    ASSERT fn_validar_credencial('DEMO-V-CRED-01')->>'resultado' IN ('anticipada','valida','vencida');
END $$;

/**
 * @brief Consultar la edición de defensa como guía.
 *
 * @details La rutina de desempeño debe incluir la edición dirigida por
 * RTN-DEMO-001, con el monto de la reserva original y su cupo.
 *
 * @expected Monto 20 y cupo máximo 8.
 */
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_desempeno_experiencias()
        WHERE titulo='Visita al centro histórico (demostración)' AND monto_abonado=20 AND cupo_maximo=8);
END $$;
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'comercio_rp2', true);

/**
 * @brief Consultar la misma edición como comercio.
 *
 * @details Se cambia a rol_comercio y a la identidad del promotor
 * J-DEMO-S-01. El reporte debe exponer la edición que comparte con el
 * guía.
 *
 * @expected Monto 20 y cupo máximo 8.
 */
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_desempeno_experiencias()
        WHERE titulo='Visita al centro histórico (demostración)' AND monto_abonado=20 AND cupo_maximo=8);
END $$;

/**
 * @brief Contrastar los agregados de las doce ediciones de Caracas.
 *
 * @details Las sumas verifican ocho credenciales canjeadas, doce
 * canceladas y dieciséis emitidas o vencidas. Los cupos canjeados suman
 * ocho; el monto total esperado es 810.
 *
 * @expected Doce ediciones con los agregados exactos.
 */
DO $$ BEGIN
    ASSERT (SELECT count(*)=12 AND sum(canjeadas)=8 AND sum(canceladas)=12
               AND sum(emitidas+vencidas)=16 AND sum(cupos_canjeados)=8 AND sum(monto_abonado)=810
            FROM fn_desempeno_experiencias() WHERE titulo LIKE 'Caracas · %');
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Comprobar la distribución de reservas y el horario comercial.
 *
 * @details El prefijo DEMORP2 delimita la muestra. El JOIN por
 * codigo_credencial permite evaluar fn_horario_credencial sobre el RIF
 * en JSONB y la fecha programada de cada reserva comercial.
 *
 * @expected Doce reservas comerciales, veinticuatro de hito y ninguna
 * reserva comercial fuera del horario según la función.
 */
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM reserva_comercio WHERE codigo_credencial LIKE 'DEMORP2%')=12;
    ASSERT (SELECT count(*) FROM reserva_hito WHERE codigo_credencial LIKE 'DEMORP2%')=24;
    ASSERT NOT EXISTS (SELECT FROM reserva_comercio r JOIN credencial_digital c USING (codigo_credencial)
        WHERE r.codigo_credencial LIKE 'DEMORP2%' AND NOT fn_horario_credencial(jsonb_build_array(r.rif_juridico),c.fecha_hora_programada));
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;