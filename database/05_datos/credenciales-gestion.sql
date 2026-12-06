-- ============================================================
/**
 * @file database/05_datos/credenciales-gestion.sql
 * @brief Reserva de demostración para V08 y V10.
 * @spec SDD-AC-03
 * @dataset Una credencial emitida para el día posterior a la carga a las 10:00 de Caracas,
 * con dos beneficiarios y un guía validador.
 * @dependencies demo-dependencias-sebastian, guias-contrataciones, patrimonio-hitos.
 * @tables credencial_digital, adquiere, reserva_hito, valida
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @security No contiene contraseñas; depende de las cuentas y destinos de demostración
 * existentes.
 */
-- ============================================================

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
