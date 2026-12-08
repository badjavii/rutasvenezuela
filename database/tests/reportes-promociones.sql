-- ============================================================
/**
 * @file database/tests/reportes-promociones.sql
 *
 * @brief Comprueba los indicadores por edición y el alcance de RP-2.
 *
 * @spec SDD-AC-06
 *
 * @test Comprueba los indicadores por edición y el alcance de RP-2.
 *
 * @scenario Prepara dos ediciones de Paseo, cinco credenciales de las
 * cuales cuatro amparan la edición reciente, y actores adicionales sin
 * participación en ellas. Consulta bajo comercio, guía y visitante.
 *
 * @expected La edición reciente muestra una credencial por cada estado
 * comprobado, tres cupos canjeados y monto abonado 39.50; la edición
 * anterior muestra ceros. Se excluyen las experiencias de otros
 * actores.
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
 * @note El monto esperado suma 12.50, 18.75 y 8.25; excluye la
 * cancelada y la credencial sin vínculo ampara. La prueba no verifica
 * la interfaz ni todos los posibles filtros.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/actors-commerce/reportes-promociones/spec.md
 *
 * @see database/03_reglas/reportes-promociones.sql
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
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_id \gset
INSERT INTO comercio VALUES ('J-OTRO','Otro comercio','gastronómico',10,'permiso','cuenta');
INSERT INTO cuenta_comercio VALUES ('J-OTRO',:otro_id);
INSERT INTO ubicado VALUES ('J-OTRO',0,0,0);
INSERT INTO disponible VALUES ('J-OTRO','martes','09:00','12:00');
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_guia_id \gset
INSERT INTO guia VALUES ('RTN-EXP','LIC-OTRA','vigente',1,10);
INSERT INTO cuenta_guia VALUES ('RTN-EXP','LIC-OTRA',:otro_guia_id);
INSERT INTO guia_idioma VALUES ('RTN-EXP','LIC-OTRA','español');
INSERT INTO guia_especialidad VALUES ('RTN-EXP','LIC-OTRA','patrimonio');
INSERT INTO trabaja VALUES ('RTN-EXP','LIC-OTRA','Test EXP','M');
INSERT INTO experiencia_turistica VALUES
    ('Paseo',CURRENT_DATE-4,'Primera edición',10,8,0,CURRENT_DATE+5,NULL),
    ('Paseo',CURRENT_DATE-15,'Edición anterior',10,7,0,CURRENT_DATE-10,NULL);
INSERT INTO promueve SELECT titulo,fecha_activacion,'J-EXP' FROM experiencia_turistica WHERE titulo='Paseo' AND fecha_activacion IN (CURRENT_DATE-4,CURRENT_DATE-15);
INSERT INTO dirige SELECT titulo,fecha_activacion,'RTN-EXP','LIC-EXP' FROM experiencia_turistica WHERE titulo='Paseo' AND fecha_activacion IN (CURRENT_DATE-4,CURRENT_DATE-15);
INSERT INTO transcurre SELECT titulo,fecha_activacion,'Test EXP','M','Ruta' FROM experiencia_turistica WHERE titulo='Paseo' AND fecha_activacion IN (CURRENT_DATE-4,CURRENT_DATE-15);
INSERT INTO incluye SELECT titulo,fecha_activacion,'Test EXP','M','P','H1' FROM experiencia_turistica WHERE titulo='Paseo' AND fecha_activacion IN (CURRENT_DATE-4,CURRENT_DATE-15);

/**
 * @brief Preparar estados y montos diferenciados para RP-2.
 *
 * @details RP2-4 está emitida con fecha pasada; RP2-5 carece de vínculo
 * ampara. La cancelada no contribuye al monto abonado esperado.
 */
INSERT INTO credencial_digital VALUES
    ('RP2-1',CURRENT_DATE+1,12.50,2,'emitido'),
    ('RP2-2',CURRENT_DATE-1,18.75,3,'canjeado'),
    ('RP2-3',CURRENT_DATE+1,99.99,2,'cancelado'),
    ('RP2-4',CURRENT_DATE-2,8.25,1,'emitido'),
    ('RP2-5',CURRENT_DATE+1,99.99,3,'emitido');
INSERT INTO adquiere SELECT codigo_credencial,'V-1' FROM credencial_digital WHERE codigo_credencial IN ('RP2-1','RP2-2','RP2-3','RP2-4','RP2-5');
INSERT INTO reserva_hito SELECT codigo_credencial,'Test EXP','M','P','H1' FROM credencial_digital WHERE codigo_credencial IN ('RP2-1','RP2-2','RP2-3','RP2-4','RP2-5');
INSERT INTO valida SELECT codigo_credencial,:guia_id FROM credencial_digital WHERE codigo_credencial IN ('RP2-1','RP2-2','RP2-3','RP2-4','RP2-5');
INSERT INTO ampara SELECT codigo_credencial,'Paseo',CURRENT_DATE-4 FROM credencial_digital
    WHERE codigo_credencial IN ('RP2-1','RP2-2','RP2-3','RP2-4');

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;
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
SELECT set_config('app.id_cuenta', :'comercio_id', true);

/**
 * @brief Contrastar los indicadores de las dos ediciones.
 *
 * @expected La edición reciente suma 39.50 y tres cupos canjeados; la
 * anterior conserva el cupo 7 y los agregados en cero.
 */
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_desempeno_experiencias()) = 2;
    ASSERT EXISTS (SELECT FROM fn_desempeno_experiencias()
        WHERE fecha_activacion=CURRENT_DATE-4 AND cupo_maximo=8 AND dias_restantes=5
          AND emitidas=1 AND canjeadas=1 AND canceladas=1 AND vencidas=1
          AND cupos_canjeados=3 AND monto_abonado=39.50);
    ASSERT EXISTS (SELECT FROM fn_desempeno_experiencias()
        WHERE fecha_activacion=CURRENT_DATE-15 AND dias_restantes=0 AND cupo_maximo=7
          AND (emitidas,canjeadas,canceladas,vencidas,cupos_canjeados,monto_abonado)=(0,0,0,0,0,0));
END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_desempeno_experiencias()); END $$;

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
DO $$ BEGIN ASSERT (SELECT count(*) FROM fn_desempeno_experiencias())=2; END $$;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'otro_guia_id', true);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_desempeno_experiencias()); END $$;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;
DO $$ BEGIN

    /**
     * @brief Caso negativo: Un visitante pudo consultar el reporte.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM * FROM fn_desempeno_experiencias();
        RAISE EXCEPTION 'Un visitante pudo consultar el reporte';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;