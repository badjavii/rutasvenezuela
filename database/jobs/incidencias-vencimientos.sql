-- ============================================================
/**
 * @file database/jobs/incidencias-vencimientos.sql
 *
 * @author Javier Otero
 *
 * @brief Instala la tarea periódica que sincroniza el estado operativo
 * de las incidencias sujetas a vencimiento.
 *
 * @spec SDD-TP-02
 *
 * @restriction RR-91
 *
 * @schedule Cada minuto, mediante la expresión cron '* * * * *'.
 *
 * @pre La extensión pg_cron debe estar instalada en el entorno de
 * ejecución y la fase 03 debe haber definido la función
 * rutasvzla.fn_sincronizar_incidencias().
 *
 * El usuario de instalación debe disponer de los privilegios necesarios
 * para invocar cron.schedule y asumir rv_owner mediante SET ROLE.
 *
 * @post Registra o actualiza la tarea denominada
 * rutasvzla-rr91-vencimientos para el usuario que la programa.
 * La ejecución de la sincronización queda a cargo de pg_cron.
 *
 * @details La tarea mantiene el estado almacenado de las incidencias
 * activas y vencidas de acuerdo con su fecha estimada de resolución y
 * las prórrogas registradas.
 *
 * fn_sincronizar_incidencias() obtiene la fecha correspondiente a
 * America/Caracas y la entrega a fn_actualizar_vencimientos(). Esta
 * última compara el plazo efectivo con la fecha de evaluación y
 * actualiza únicamente las incidencias cuyo estado debe cambiar.
 *
 * Las consultas que emplean fn_estado_incidencia_vigente() calculan
 * el estado efectivo independientemente de la última ejecución del
 * trabajo. La programación periódica permite sincronizar dicho estado
 * con el valor almacenado, sin depender de una acción del visitante,
 * del guía o del funcionario.
 *
 * @security La instalación se realiza mediante una cuenta
 * administradora autorizada, no mediante app_rv ni los roles
 * funcionales de la aplicación.
 *
 * El trabajo se registra bajo el usuario instalador y su comando
 * adopta rv_owner antes de invocar la rutina. No concede privilegios
 * adicionales a los actores ni requiere exponer la función de
 * sincronización como una operación pública de la aplicación.
 *
 * @note La instalación se realiza fuera de build.sql porque depende
 * de la disponibilidad y configuración de pg_cron en el entorno.
 *
 * @warning El registro de la tarea no garantiza que sus ejecuciones
 * posteriores finalicen correctamente. Deben comprobarse su estado,
 * usuario y resultados en cron.job y cron.job_run_details, según la
 * configuración del entorno.
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see fn_sincronizar_incidencias
 *
 * @see fn_actualizar_vencimientos
 *
 * @see fn_estado_incidencia_vigente
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Interrumpe la ejecución del archivo ante un error.
 *
 * @details ON_ERROR_STOP es una variable del cliente psql. Al
 * habilitarla, un error en la comprobación de precondiciones impide
 * continuar con la sentencia de programación del trabajo.
 *
 * @note No es una sentencia SQL ni inicia una transacción por sí
 * misma. El archivo debe ejecutarse mediante psql o un cliente que
 * interprete sus metacomandos.
 */
\set ON_ERROR_STOP on

/**
 * @brief Comprueba las precondiciones de instalación de RR-91.
 *
 * @details El bloque anónimo consulta pg_extension para comprobar
 * que pg_cron está instalado en la base de datos actual.
 *
 * pg_has_role comprueba si current_user puede asumir rv_owner con
 * SET ROLE. Esta validación se refiere a la capacidad de adoptar el
 * rol y no solamente a la existencia de una membresía.
 *
 * to_regprocedure resuelve la firma calificada de la función de
 * sincronización, sin ejecutarla. Un resultado NULL indica que no
 * se encuentra la rutina con esa firma.
 *
 * @exception raise_exception (P0001) Si pg_cron no está instalado,
 * el usuario no puede asumir rv_owner o la función requerida no
 * se encuentra disponible.
 *
 * @post Si las tres comprobaciones finalizan correctamente, el
 * cliente puede continuar con el registro de la tarea. El bloque
 * no modifica incidencias ni concede membresías o privilegios.
 *
 * @security La comprobación se realiza sobre current_user en el
 * contexto de instalación. No sustituye la comprobación de los
 * permisos para invocar cron.schedule ni de las condiciones de
 * ejecución del trabajo programado.
 *
 * @see pg_has_role
 *
 * @see to_regprocedure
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

/**
 * @brief Programa la sincronización periódica de vencimientos con
 * un nombre estable.
 *
 * @schedule Cada minuto. Los cinco campos de la expresión cron
 * admiten cualquier minuto, hora, día del mes, mes y día de la
 * semana, respectivamente.
 *
 * @pre Las comprobaciones de instalación deben haber finalizado
 * correctamente y el usuario debe poder invocar cron.schedule.
 *
 * @details El nombre rutasvzla-rr91-vencimientos permite volver a
 * configurar el mismo trabajo utilizando el mismo usuario de
 * instalación, en lugar de registrar otro trabajo con un nombre
 * distinto.
 *
 * El comando almacenado contiene dos sentencias: SET ROLE rv_owner
 * establece el rol efectivo y SELECT invoca la función de
 * sincronización mediante su nombre calificado.
 *
 * La fecha de evaluación se obtiene dentro de la función en cada
 * ejecución. No queda fijada al momento de instalar el trabajo ni
 * depende de que la zona horaria del servidor sea America/Caracas.
 *
 * @return Identificador del trabajo (BIGINT), devuelto por
 * cron.schedule. No corresponde al número de incidencias que la
 * función de sincronización actualiza en una ejecución posterior.
 *
 * @security El trabajo se programa bajo la identidad del usuario
 * instalador. Este debe conservar la capacidad de asumir rv_owner
 * durante las ejecuciones posteriores.
 *
 * @note La sentencia registra la programación; no ejecuta de forma
 * inmediata fn_sincronizar_incidencias().
 *
 * @warning Repetir la instalación con otro usuario puede registrar
 * un trabajo independiente. Utilizar siempre la misma cuenta
 * autorizada y verificar que no existan tareas duplicadas.
 *
 * @see cron.schedule
 *
 * @see fn_sincronizar_incidencias
 */
SELECT cron.schedule('rutasvzla-rr91-vencimientos','* * * * *',
    'SET ROLE rv_owner; SELECT rutasvzla.fn_sincronizar_incidencias();');

/**
 * @note La comprobación posterior se realiza en el entorno donde
 * se instaló el trabajo. cron.job permite consultar su registro y
 * cron.job_run_details permite revisar el historial disponible de
 * ejecuciones, incluidos sus resultados y errores.
 *
 * Este archivo no consulta dichas relaciones ni comprueba una
 * ejecución efectiva del trabajo.
 */