-- ============================================================
/**
 * @file database/demo-acceso.sql
 * @author Sebastián Armas
 * @brief Fija una contraseña conocida para las cuentas de demostración (defensa local).
 * @security La contraseña no está en el repositorio: se pasa al ejecutar el script.
 *           Solo cambia cuentas de los datos de demostración (claves DEMO).
 */
-- ============================================================

-- Uso, después de construir la base con los datos de demostración:
--   psql "$ADMIN_DATABASE_URL" -v demo_clave="<contraseña de al menos 12 caracteres>" -f database/demo-acceso.sql
-- ADMIN_DATABASE_URL debe ser una conexión administrativa de la base local, nunca app_rv.
-- El guía entra con RTN, licencia y contraseña (por ejemplo, RTN-DEMO-001 y LIC-CCS-101).

\set ON_ERROR_STOP on
\if :{?demo_clave}
\else
\echo 'Falta -v demo_clave="..."'
\quit
\endif

BEGIN;
-- \gset evita que psql muestre la contraseña en pantalla.
SELECT set_config('rv.demo_clave', :'demo_clave', true) AS clave_fijada \gset
DO $$
BEGIN
    IF length(current_setting('rv.demo_clave')) < 12 THEN
        RAISE EXCEPTION 'La contraseña de demostración debe tener al menos 12 caracteres';
    END IF;
END
$$;
UPDATE rutasvzla.cuenta c
SET contrasena = extensions.crypt(current_setting('rv.demo_clave'), extensions.gen_salt('bf', 10))
WHERE c.id_cuenta IN (
    SELECT id_cuenta FROM rutasvzla.cuenta_visitante WHERE cedula_pasaporte LIKE 'DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_guia WHERE rtn LIKE 'RTN-DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_comercio WHERE rif_juridico LIKE 'J-DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_ente_publico WHERE rif_institucional LIKE 'DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_funcionario WHERE cedula_funcionario LIKE 'DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_administrador WHERE cedula_admin LIKE 'DEMO-%');
COMMIT;
