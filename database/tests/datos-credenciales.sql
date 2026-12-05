-- V08 y V10 comparten la credencial de demostración a través de sus rutinas.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_temp;
SELECT id_cuenta AS visitante FROM cuenta_visitante WHERE cedula_pasaporte='DEMO-S-V1' \gset
SELECT id_cuenta AS guia FROM cuenta_guia WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101' \gset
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
ROLLBACK;
