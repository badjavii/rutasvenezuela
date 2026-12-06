-- ============================================================
/**
 * @file database/tests/datos-credenciales.sql
 * @brief Disponibilidad y coherencia de las credenciales de demostración.
 * @spec SDD-AC-03, SDD-AC-06
 * @test Disponibilidad y coherencia de las credenciales de demostración.
 * @scenario Inspecciona los registros existentes después de cargar el conjunto de
 * demostración.
 * @expected Las reservas y relaciones de demostración cumplen las aserciones del script.
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 8 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- V08 y V10 comparten la credencial de demostración a través de sus rutinas.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_temp;
SELECT id_cuenta AS visitante FROM cuenta_visitante WHERE cedula_pasaporte='DEMO-S-V1' \gset
SELECT id_cuenta AS guia FROM cuenta_guia WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101' \gset
SELECT id_cuenta AS comercio_rp2 FROM cuenta_comercio WHERE rif_juridico='J-DEMO-S-01' \gset
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitante', true);
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_credenciales() AS item
        WHERE item->>'codigo'='DEMO-V-CRED-01' AND item->>'destino'='Centro histórico de demostración'
        AND (item->>'beneficiarios')::integer=2);
END $$;
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia', true);
DO $$ BEGIN
    ASSERT fn_validar_credencial('DEMO-V-CRED-01')->>'resultado' IN ('anticipada','valida','vencida');
END $$;
-- El guía y el comercio de defensa ven la misma edición con su acceso habitual.
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_desempeno_experiencias()
        WHERE titulo='Visita al centro histórico (demostración)' AND monto_abonado=20 AND cupo_maximo=8);
END $$;
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'comercio_rp2', true);
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_desempeno_experiencias()
        WHERE titulo='Visita al centro histórico (demostración)' AND monto_abonado=20 AND cupo_maximo=8);
END $$;
-- Las doce ediciones permiten recorrer dos páginas en V11 y V20.
DO $$ BEGIN
    ASSERT (SELECT count(*)=12 AND sum(canjeadas)=8 AND sum(canceladas)=12
               AND sum(emitidas+vencidas)=16 AND sum(cupos_canjeados)=8 AND sum(monto_abonado)=810
            FROM fn_desempeno_experiencias() WHERE titulo LIKE 'Caracas · %');
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM reserva_comercio WHERE codigo_credencial LIKE 'DEMORP2%')=12;
    ASSERT (SELECT count(*) FROM reserva_hito WHERE codigo_credencial LIKE 'DEMORP2%')=24;
    ASSERT NOT EXISTS (SELECT FROM reserva_comercio r JOIN credencial_digital c USING (codigo_credencial)
        WHERE r.codigo_credencial LIKE 'DEMORP2%' AND NOT fn_horario_credencial(jsonb_build_array(r.rif_juridico),c.fecha_hora_programada));
END $$;
ROLLBACK;
