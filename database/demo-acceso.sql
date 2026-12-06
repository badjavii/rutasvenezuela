-- ============================================================
/**
 * @file database/demo-acceso.sql
 * @author Sebastián Armas
 * @brief Aprovisiona el hash de contraseña para las cuentas ficticias DEMO.
 * @spec SDD-AC-01
 * @param demo_clave Variable de psql con una contraseña de al menos 12 caracteres.
 * @pre Base de demostración cargada; conexión administrativa local.
 * @details Conserva las cuentas y sus identificadores. Actualiza únicamente
 * los hashes de las cuentas que coinciden con los prefijos DEMO especificados.
 * @security Usa crypt y gen_salt de pgcrypto. No almacena la contraseña en Git;
 * evitar argumentos visibles en el historial de shell y logs de SQL. gset
 * evita imprimir el resultado de set_config, no garantiza secreto absoluto.
 * @warning Solo para datos ficticios; no usar con cuentas operativas ni
 * compartir la contraseña fuera del entorno de defensa.
 * @post Los hashes de las cuentas seleccionadas se actualizan al confirmar.
 * El script no revoca por sí mismo las sesiones ya emitidas.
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
/**
 * @brief Reemplaza los hashes de las cuentas seleccionadas por prefijos DEMO.
 * @security El filtro identifica las seis relaciones de cuenta de actor;
 * no se modifican roles, membresías ni cuentas fuera del filtro.
 */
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
