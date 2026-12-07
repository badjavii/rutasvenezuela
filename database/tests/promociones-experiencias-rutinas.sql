-- ============================================================
/**
 * @file database/tests/promociones-experiencias-rutinas.sql
 *
 * @brief Comprueba la gestión de experiencias y su consulta por
 * vigencia (HU-18 y HU-32).
 *
 * @spec SDD-AC-04
 *
 * @test Comprueba la gestión de experiencias y su consulta por vigencia
 * (HU-18 y HU-32).
 *
 * @scenario Prepara Paseo, dos comercios y un guía; registra
 * experiencias desde ambos tipos de actor, vincula una credencial y
 * modifica la clave de la experiencia. Consulta desde el visitante y
 * cambia el huso horario de la sesión.
 *
 * @expected Se rechazan promotores ajenos, cambios que invaliden
 * reservas y eliminaciones con credenciales. Los límites de vigencia se
 * evalúan conforme a la fecha de Venezuela.
 *
 * @fixture fixtures/experiencias-prueba.sql
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe tener autorización para
 * adoptar los logins técnicos y roles indicados.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security La preparación directa se realiza bajo rv_owner; las
 * operaciones protegidas se ejecutan con los roles de aplicación y el
 * contexto app.id_cuenta. Los cambios de SESSION AUTHORIZATION simulan
 * identidades SQL, no conexiones independientes.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note Las comprobaciones temporales finales se ejecutan como
 * rv_owner, no como visitante. No prueban concurrencia ni la interfaz.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/actors-commerce/promociones-experiencias/spec.md
 *
 * @see database/03_reglas/promociones-experiencias.sql
 *
 * @see docs/development/security.md
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar una transacción de ensayo.
 *
 * @details Delimita los datos y ajustes de la prueba para revertirlos
 * sin confirmar los cambios.
 */
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path = rutasvzla, pg_temp;

/**
 * @brief Incluir fixtures/experiencias-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/experiencias-prueba.sql

/**
 * @brief Preparar una experiencia vigente con relaciones completas.
 *
 * @scenario Paseo queda asociado al comercio J-EXP, al guía
 * RTN-EXP/LIC-EXP, a Ruta y a H1.
 */
INSERT INTO experiencia_turistica VALUES ('Paseo', CURRENT_DATE,'Recorrido cultural',10,4,0,CURRENT_DATE+1,NULL);
INSERT INTO promueve VALUES ('Paseo',CURRENT_DATE,'J-EXP');
INSERT INTO dirige VALUES ('Paseo',CURRENT_DATE,'RTN-EXP','LIC-EXP');
INSERT INTO transcurre VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','Ruta');
INSERT INTO incluye VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','P','H1');

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO cuenta(contrasena) VALUES ('hash-otro') RETURNING id_cuenta AS otro_id \gset
INSERT INTO comercio VALUES ('J-OTRO','Segundo comercio EXP','gastronómico',12,'permiso','cuenta');
INSERT INTO cuenta_comercio VALUES ('J-OTRO',:otro_id);
INSERT INTO ubicado VALUES ('J-OTRO',0,0,0);
INSERT INTO disponible VALUES ('J-OTRO','martes','09:00','12:00');
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_comercio para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_comercio;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_mis_experiencias()); END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'comercio_id', true);

/**
 * @brief Registrar una experiencia desde la cuenta del comercio.
 *
 * @expected La consulta del promotor contiene Paseo y Visita guiada; el
 * actor no dispone de INSERT directo.
 */
CALL sp_registrar_experiencia('Visita guiada',CURRENT_DATE,CURRENT_DATE+1,'Museo y merienda',
    12.50,8,15,NULL,'J-EXP','["RTN-EXP","LIC-EXP"]','["Test EXP","M","Ruta"]',
    '[["Test EXP","M","P","H1"]]','["J-EXP"]');
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_mis_experiencias())=2;
    ASSERT NOT has_table_privilege('experiencia_turistica','INSERT');

    /**
     * @brief Caso negativo: Se aceptó un promotor ajeno.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_registrar_experiencia('Inválida',CURRENT_DATE,CURRENT_DATE+1,'Otro comercio',
            5,1,0,NULL,'OTRO','["RTN-EXP","LIC-EXP"]','["Test EXP","M","Ruta"]','[]','["J-EXP"]');
        RAISE EXCEPTION 'Se aceptó un promotor ajeno';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Adoptar rol_guia para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_guia;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'guia_id', true);
DO $$ BEGIN ASSERT (SELECT count(*) FROM fn_mis_experiencias())=2; END $$;

/**
 * @brief Registrar una experiencia desde la cuenta del guía.
 *
 * @expected La nueva oferta aparece en fn_mis_experiencias().
 */
CALL sp_registrar_experiencia('Oferta del guía',CURRENT_DATE,CURRENT_DATE+2,'Ruta con servicio',
    10,4,0,NULL,'J-EXP','["RTN-EXP","LIC-EXP"]','["Test EXP","M","Ruta"]','[]','["J-EXP"]');
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_experiencias() e WHERE e->>'titulo'='Oferta del guía');

    /**
     * @brief Caso negativo: Se aceptó un guía ajeno.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_registrar_experiencia('Guía ajeno',CURRENT_DATE,CURRENT_DATE+1,'Prueba',
            5,1,0,NULL,'J-EXP','["RTN-OTRO","LIC-OTRA"]','["Test EXP","M","Ruta"]','[]','["J-EXP"]');
        RAISE EXCEPTION 'Se aceptó un guía ajeno';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Preparar una credencial que impida invalidar una reserva.
 *
 * @details EXP-01 ampara Visita guiada y tiene dos beneficiarios; se
 * reserva H1 y se asocia al guía validador.
 */
INSERT INTO credencial_digital VALUES ('EXP-01',CURRENT_DATE+1,12.50,2,'emitido');
INSERT INTO adquiere VALUES ('EXP-01','V-1');
INSERT INTO ampara VALUES ('EXP-01','Visita guiada',CURRENT_DATE);
INSERT INTO reserva_hito VALUES ('EXP-01','Test EXP','M','P','H1');
INSERT INTO valida VALUES ('EXP-01',:guia_id);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_comercio para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_comercio;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN

    /**
     * @brief Caso negativo: Otro comercio eliminó la experiencia.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_eliminar_experiencia('Oferta del guía',CURRENT_DATE);
        RAISE EXCEPTION 'Otro comercio eliminó la experiencia';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;

    /**
     * @brief Caso negativo: Otro comercio modificó la experiencia.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Otra',CURRENT_DATE,CURRENT_DATE+2,'Texto',14,3,10,NULL);
        RAISE EXCEPTION 'Otro comercio modificó la experiencia';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

/**
 * @brief Adoptar rol_guia para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_guia;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'guia_id', true);
DO $$ BEGIN

    /**
     * @brief Caso negativo: Se aceptó una clave duplicada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Paseo',CURRENT_DATE,CURRENT_DATE+2,'Texto',14,3,10,NULL);
        RAISE EXCEPTION 'Se aceptó una clave duplicada';
    EXCEPTION WHEN unique_violation THEN NULL; END;

    /**
     * @brief Caso negativo: Se redujo el cupo por debajo de los
     * beneficiarios.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Otra',CURRENT_DATE,CURRENT_DATE+2,'Texto',14,1,10,NULL);
        RAISE EXCEPTION 'Se redujo el cupo por debajo de los beneficiarios';
    EXCEPTION WHEN check_violation THEN NULL; END;

    /**
     * @brief Caso negativo: Se excluyó una reserva de la vigencia.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Otra',CURRENT_DATE+2,CURRENT_DATE+3,'Texto',14,2,10,NULL);
        RAISE EXCEPTION 'Se excluyó una reserva de la vigencia';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;

/**
 * @brief Modificar la clave y los atributos sin excluir la reserva.
 *
 * @expected El título y la fecha se propagan a ampara; se conserva la
 * credencial existente.
 */
CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Visita cultural',CURRENT_DATE-1,CURRENT_DATE+2,'Texto',14,3,10,'CULTURA');

/**
 * @brief Adoptar rol_comercio para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_comercio;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_experiencias() e WHERE e->>'titulo'='Visita cultural' AND e->>'codigo_promocional'='CULTURA');

    /**
     * @brief Caso negativo: Se eliminó una experiencia con credencial.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation.
     */
    BEGIN
        CALL sp_eliminar_experiencia('Visita cultural',CURRENT_DATE-1);
        RAISE EXCEPTION 'Se eliminó una experiencia con credencial';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL; END;
END $$;
CALL sp_eliminar_experiencia('Oferta del guía',CURRENT_DATE);
RESET ROLE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM ampara WHERE codigo_credencial='EXP-01' AND titulo='Visita cultural' AND fecha_activacion=CURRENT_DATE-1);
    ASSERT NOT EXISTS (SELECT FROM experiencia_turistica WHERE titulo='Oferta del guía');
END $$;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;
DELETE FROM credencial_digital WHERE codigo_credencial='EXP-01';
DELETE FROM experiencia_turistica WHERE titulo='Visita cultural';
SELECT id_cuenta AS visitante_id FROM cuenta_visitante WHERE cedula_pasaporte='V-1' \gset
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visitante_id', true);
DO $$ BEGIN
    ASSERT NOT has_function_privilege('fn_mis_experiencias()','EXECUTE');
    ASSERT EXISTS (SELECT FROM fn_rutas_para_promociones()
                   WHERE (nombre_estado,nombre_municipio,nombre_ruta)=('Test EXP','M','Ruta'));
    ASSERT NOT has_function_privilege('rol_comercio','fn_rutas_para_promociones()','EXECUTE');
    ASSERT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')
                   WHERE titulo='Paseo' AND precio_total=10 AND cupo_maximo=4 AND codigo_promocional IS NULL);
    ASSERT NOT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Otra'));
    ASSERT NOT has_table_privilege('experiencia_turistica','SELECT');
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;
SELECT CURRENT_DATE AS hoy_venezuela \gset

/**
 * @brief Ensayar el límite de vencimiento desde un huso adelantado.
 *
 * @details La fecha de Caracas se captura antes del cambio de huso;
 * Paseo debe seguir vigente el día de su vencimiento en Venezuela.
 */
SET LOCAL TIME ZONE 'Pacific/Kiritimati';
UPDATE experiencia_turistica SET fecha_activacion=:'hoy_venezuela'::date-1,fecha_vencimiento=:'hoy_venezuela'::date
WHERE titulo='Paseo' AND fecha_activacion=:'hoy_venezuela'::date;
DO $$ BEGIN ASSERT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')), 'Vigente el día de vencimiento en Venezuela'; END $$;

/**
 * @brief Ensayar el límite de activación desde un huso atrasado.
 *
 * @expected La fecha de activación en Venezuela se incluye aun cuando
 * cambie el huso de la sesión.
 */
SET LOCAL TIME ZONE 'Etc/GMT+12';
UPDATE experiencia_turistica SET fecha_activacion=:'hoy_venezuela'::date,fecha_vencimiento=:'hoy_venezuela'::date+1
WHERE titulo='Paseo' AND fecha_activacion=:'hoy_venezuela'::date-1;
DO $$ BEGIN ASSERT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')), 'Vigente el día de activación en Venezuela'; END $$;
SET LOCAL TIME ZONE 'America/Caracas';
UPDATE experiencia_turistica SET fecha_activacion=CURRENT_DATE-2, fecha_vencimiento=CURRENT_DATE
WHERE titulo='Paseo' AND fecha_activacion=CURRENT_DATE;
DO $$ BEGIN ASSERT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')); END $$;
UPDATE experiencia_turistica SET fecha_vencimiento=CURRENT_DATE-1
WHERE titulo='Paseo' AND fecha_activacion=CURRENT_DATE-2;
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')); END $$;
DO $$ BEGIN ASSERT EXISTS (SELECT FROM fn_rutas_para_promociones() WHERE nombre_estado='Test EXP'); END $$;
UPDATE experiencia_turistica SET fecha_activacion=CURRENT_DATE+1, fecha_vencimiento=CURRENT_DATE+2
WHERE titulo='Paseo' AND fecha_activacion=CURRENT_DATE-2;
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')); END $$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: HU-18 y HU-32, gestión, propiedad, reservas y vigencia de las promociones'