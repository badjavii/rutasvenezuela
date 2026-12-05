-- V08/V10. Reserva ficticia de un hito de libre acceso para el día posterior
-- a la carga, a las diez de la mañana en Venezuela. El guía usa su cuenta DEMO.
SET search_path TO rutasvzla, pg_temp;

INSERT INTO credencial_digital
    (codigo_credencial, fecha_hora_programada, monto_abonado, cantidad_beneficiarios, estado_credencial)
VALUES ('DEMO-V-CRED-01', ((CURRENT_TIMESTAMP AT TIME ZONE 'America/Caracas')::date + 1) + TIME '10:00',
        20, 2, 'emitido')
ON CONFLICT (codigo_credencial) DO NOTHING;

INSERT INTO adquiere (codigo_credencial, cedula_pasaporte)
VALUES ('DEMO-V-CRED-01', 'DEMO-S-V1') ON CONFLICT DO NOTHING;

INSERT INTO reserva_hito (codigo_credencial, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
VALUES ('DEMO-V-CRED-01', 'Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración')
ON CONFLICT DO NOTHING;

INSERT INTO valida (codigo_credencial, id_cuenta)
SELECT 'DEMO-V-CRED-01', id_cuenta FROM cuenta_guia
WHERE rtn='RTN-DEMO-001' AND codigo_licencia='LIC-CCS-101'
ON CONFLICT DO NOTHING;
