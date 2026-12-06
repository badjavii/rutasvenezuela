-- ============================================================
/**
 * @file database/jobs/incidencias-vencimientos.sql
 * @author Javier Otero
 * @brief Instala la tarea periódica de sincronización de vencimientos.
 * @spec SDD-TP-02
 * @restriction RR-91
 *
 * @schedule Cada minuto (expresión cron: cinco asteriscos separados por espacios).
 * @pre pg_cron instalado; fn_sincronizar_incidencias() disponible.
 * El instalador debe poder asumir rv_owner mediante SET ROLE.
 * @post Registra o actualiza la tarea con el nombre estable
 * rutasvzla-rr91-vencimientos para el usuario que la programa.
 *
 * @security Ejecutar desde una cuenta administradora autorizada, no app_rv.
 * El comando programado adopta rv_owner antes de ejecutar la rutina.
 * @note La instalación se realiza fuera de build.sql. Consultar
 * cron.job y cron.job_run_details para comprobar el registro y la ejecución.
 * @see fn_sincronizar_incidencias
 */
-- ============================================================

-- Instalación separada del build, para el administrador de un entorno aprobado.
-- Verificar pg_cron habilitado y acceso del usuario de instalación a rv_owner.
-- Ejecutar siempre con la misma cuenta administradora; no como app_rv.
\set ON_ERROR_STOP on
/**
 * @brief Comprueba las precondiciones de instalación de la tarea RR-91.
 * @exception raise_exception Si falta pg_cron, la membresía necesaria
 * para SET ROLE o la función de sincronización.
 * @details ON_ERROR_STOP impide continuar con el registro si falla.
 */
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
/**
 * @brief Programa la sincronización periódica con un nombre estable.
 * @schedule Cada minuto.
 * @security El trabajo se registra bajo el usuario instalador; el comando
 * cambia a rv_owner antes de invocar la función. Se requiere conservar
 * dicha capacidad en las ejecuciones posteriores.
 * @return Identificador de la tarea devuelto por cron.schedule.
 */
SELECT cron.schedule('rutasvzla-rr91-vencimientos','* * * * *',
    'SET ROLE rv_owner; SELECT rutasvzla.fn_sincronizar_incidencias();');
-- Verificar cron.job y cron.job_run_details en el entorno real.
