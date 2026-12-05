-- ============================================================
/**
 * @file database/jobs/incidencias-vencimientos.sql
 * @brief Programa la sincronización de vencimientos mediante pg_cron (RR-91).
 * @author Javier Otero
 * @rr RR-91
 */
-- ============================================================

-- Instalación separada del build, para el administrador de un entorno aprobado.
-- Verificar pg_cron habilitado y acceso del usuario de instalación a rv_owner.
-- Ejecutar siempre con la misma cuenta administradora; no como app_rv.
\set ON_ERROR_STOP on
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname='pg_cron') THEN
        RAISE EXCEPTION 'Habilitar pg_cron en el entorno antes de programar RR-91';
    END IF;
    IF NOT pg_has_role(current_user,'rv_owner','SET') THEN
        RAISE EXCEPTION 'El usuario de instalación requiere SET ROLE rv_owner';
    END IF;
    IF to_regprocedure('rutasvzla.fn_sincronizar_incidencias()') IS NULL THEN
        RAISE EXCEPTION 'Aplicar primero la función de RR-91';
    END IF;
END $$;
-- Cada minuto; el nombre estable permite repetir la configuración sin duplicar.
SELECT cron.schedule('rutasvzla-rr91-vencimientos','* * * * *',
    'SET ROLE rv_owner; SELECT rutasvzla.fn_sincronizar_incidencias();');
-- Verificar cron.job y cron.job_run_details en el entorno real.
