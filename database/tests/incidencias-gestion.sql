-- ============================================================
/**
 * @file database/tests/incidencias-gestion.sql
 *
 * @author Javier Otero
 *
 * @brief Verifica las restricciones de incidencias y las transiciones
 * temporales de RR-91.
 *
 * @spec SDD-TP-02
 *
 * @test Verifica las restricciones de incidencias y las transiciones
 * temporales de RR-91.
 *
 * @scenario Construye un hito en el municipio A y un funcionario de una
 * institución inicialmente competente en B. Prueba autoría,
 * verificación y cierre; simula fechas límite, prórrogas y reactivación
 * mediante fn_actualizar_vencimientos. Finalmente habilita competencia
 * en A y cierra el reporte.
 *
 * @expected Las infracciones producen check_violation con el prefijo de
 * regla esperado. Una incidencia activa conserva vigencia hasta el día
 * límite; la prórroga extiende o reactiva, y los estados preliminar y
 * resuelta quedan fuera de la sincronización.
 *
 * @restriction RR-86, RR-87, RR-88, RR-90, RR-91
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres.
 *
 * @details Los casos negativos se aíslan mediante bloques EXCEPTION. Se
 * comprueba el tipo de error, su mensaje o la restricción según el
 * manejador original; una excepción de ensayo indica que una operación
 * indebida no fue rechazada.
 *
 * @transaction Los bloques BEGIN y ROLLBACK delimitan el ensayo. SET
 * CONSTRAINTS ALL IMMEDIATE comprueba las restricciones diferidas en
 * los puntos explícitos; ROLLBACK no equivale a confirmar la
 * transacción.
 *
 * @security Los datos de ensayo son ficticios. La preparación directa
 * bajo rv_owner y las llamadas bajo roles funcionales, cuando existen,
 * son contextos distintos; no se conceden permisos permanentes.
 *
 * @note Las fechas de enero de 2026 son entradas deterministas de la
 * rutina de ensayo. La función actualiza las incidencias elegibles de
 * toda la base, no solo las tres creadas; el ROLLBACK revierte esas
 * modificaciones. No instala ni prueba el job pg_cron.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see database/jobs/incidencias-vencimientos.sql
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Delimita el contexto de prueba y permite revertirlo al final
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario de la base de datos.
 *
 * @security La preparación e inspección inicial se realizan con
 * rv_owner, no con los privilegios de los actores de aplicación.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y conserva el orden de los demás esquemas
 * de la sentencia. El ajuste LOCAL termina con la transacción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_visitante INTEGER;
    v_ente INTEGER;
    v_func INTEGER;
    v_id INTEGER;
    v_id2 INTEGER;
    v_id3 INTEGER;
BEGIN

    /**
     * @brief Preparar un escenario de competencia territorial desigual.
     *
     * @details El hito H está en A; el ente y su funcionario están
     * asociados a la competencia B. Las tres cuentas son independientes
     * y las restricciones iniciales se fuerzan antes de crear los
     * reportes.
     */
    INSERT INTO estado VALUES ('Test RR91');
    INSERT INTO municipio VALUES ('Test RR91','A'),('Test RR91','B');
    INSERT INTO parroquia VALUES ('Test RR91','A','P');
    INSERT INTO hito VALUES ('Test RR91','A','P','H','Prueba',true,'disponible',NULL);
    INSERT INTO categoria VALUES ('Cat RR91');
    INSERT INTO clasifica VALUES ('Test RR91','A','P','H','Cat RR91');
    INSERT INTO ubicacion_geografica VALUES (10,-66,100);
    INSERT INTO registra VALUES ('Test RR91','A','P','H',10,-66,100);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_visitante;
    INSERT INTO visitante VALUES ('TEST-RR91-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES ('TEST-RR91-V',v_visitante);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_ente;
    INSERT INTO ente_publico VALUES ('TEST-RR91-E','Ente RR91','municipal','Enlace','Decreto');
    INSERT INTO competencia VALUES ('TEST-RR91-E','Test RR91','B');
    INSERT INTO cuenta_ente_publico VALUES ('TEST-RR91-E',v_ente);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO v_func;
    INSERT INTO funcionario VALUES ('TEST-RR91-F','Funcionario','Cargo');
    INSERT INTO cuenta_funcionario VALUES ('TEST-RR91-F',v_func);
    INSERT INTO pertenece_a VALUES ('TEST-RR91-F','TEST-RR91-E');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Registrar el reporte preliminar del visitante.
     *
     * @details Se fija detección el 1 de enero y plazo el 10 de enero
     * de 2026. El reporte se vincula con su generador y el hito H; se
     * comprueba la integridad antes de los casos negativos.
     */
    INSERT INTO incidencia (fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
        VALUES ('2026-01-01','medio','Prueba','preliminar','2026-01-10') RETURNING numero_reporte INTO v_id;
    INSERT INTO genera VALUES (v_id,v_visitante);
    INSERT INTO afecta_hito VALUES (v_id,'Test RR91','A','P','H');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo:
     * «RR-86 permitió un ente generador».
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-86:%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        UPDATE genera SET id_cuenta=v_ente WHERE numero_reporte=v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-86 permitió un ente generador';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-86:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo:
     * «RR-87 permitió preliminar de funcionario».
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-87:%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        UPDATE genera SET id_cuenta=v_func WHERE numero_reporte=v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-87 permitió preliminar de funcionario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-87:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo:
     * «RR-88 permitió activar reporte de visitante sin verificación».
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-88:%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        UPDATE incidencia SET estado_operativo='activa' WHERE numero_reporte=v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-88 permitió activar reporte de visitante sin verificación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-88:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Activar el reporte con su verificación.
     *
     * @details Una vez rechazado el cambio sin verificador, se añade la
     * asociación verifica con TEST-RR91-F y se fuerzan las
     * restricciones.
     *
     * @expected La activación es aceptada con verificación.
     */
    UPDATE incidencia SET estado_operativo='activa' WHERE numero_reporte=v_id;
    INSERT INTO verifica VALUES (v_id,'TEST-RR91-F');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo:
     * «RR-90 permitió cerrar sin competencia».
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-90:%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        UPDATE incidencia SET estado_operativo='resuelta',fecha_cierre='2026-01-11' WHERE numero_reporte=v_id;
        INSERT INTO cierra VALUES (v_id,'TEST-RR91-F');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-90 permitió cerrar sin competencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-90:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Preparar el reporte activo prorrogado y el preliminar de
     * control.
     *
     * @details v_id2 pertenece al funcionario y tiene una prórroga
     * hasta el 15 de enero; v_id3 pertenece al visitante y permanece
     * preliminar.
     *
     * @expected Ambos escenarios cumplen las restricciones.
     */
    INSERT INTO incidencia (fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
        VALUES ('2026-01-01','medio','Prueba','activa','2026-01-10') RETURNING numero_reporte INTO v_id2;
    INSERT INTO genera VALUES (v_id2,v_func);
    INSERT INTO afecta_hito VALUES (v_id2,'Test RR91','A','P','H');
    INSERT INTO prorroga VALUES (v_id2,'2026-01-15','Prórroga vigente');
    INSERT INTO incidencia (fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
        VALUES ('2026-01-01','medio','Prueba','preliminar','2026-01-10') RETURNING numero_reporte INTO v_id3;
    INSERT INTO genera VALUES (v_id3,v_visitante);
    INSERT INTO afecta_hito VALUES (v_id3,'Test RR91','A','P','H');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Verificar el límite inclusivo de vigencia.
     *
     * @details La fecha de evaluación coincide con el plazo original;
     * se consulta el estado almacenado de v_id.
     *
     * @expected activa durante el día límite.
     */
    PERFORM fn_actualizar_vencimientos('2026-01-10');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'activa' THEN
        RAISE EXCEPTION 'RR-91 venció antes del final del día límite';
    END IF;

    /**
     * @brief Verificar el vencimiento y sus exclusiones.
     *
     * @details El día posterior al plazo vence v_id; la prórroga de
     * v_id2 mantiene su vigencia y el estado preliminar de v_id3 no
     * cambia.
     *
     * @expected vencida, activa y preliminar respectivamente.
     */
    PERFORM fn_actualizar_vencimientos('2026-01-11');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'vencida'
       OR (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id2) <> 'activa'
       OR (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id3) <> 'preliminar' THEN
        RAISE EXCEPTION 'RR-91 incumple vencimiento, prórroga o exclusión';
    END IF;

    /**
     * @brief Reactivar un reporte mediante prórroga.
     *
     * @details La extensión hasta el 20 de enero vuelve a hacer vigente
     * el plazo para la fecha de evaluación del 11 de enero.
     *
     * @expected v_id retorna a activa.
     */
    INSERT INTO prorroga VALUES (v_id,'2026-01-20','Nueva fecha');
    PERFORM fn_actualizar_vencimientos('2026-01-11');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'activa' THEN
        RAISE EXCEPTION 'RR-91 no reactivó incidencia prorrogada';
    END IF;

    /**
     * @brief Verificar idempotencia con la misma fecha.
     *
     * @details Se repite la sincronización sin modificar los plazos. El
     * contador de cambios debe ser cero.
     *
     * @expected 0 incidencias modificadas.
     */
    IF fn_actualizar_vencimientos('2026-01-11') <> 0 THEN
        RAISE EXCEPTION 'RR-91 no es idempotente';
    END IF;

    /**
     * @brief Superar ambas fechas prorrogadas.
     *
     * @details La fecha de evaluación es posterior al 15 y al 20 de
     * enero. Se comprueba que los dos reportes activos o vencidos
     * quedan vencidos.
     *
     * @expected v_id y v_id2 en vencida.
     */
    PERFORM fn_actualizar_vencimientos('2026-01-21');
    IF EXISTS (SELECT 1 FROM incidencia WHERE numero_reporte IN (v_id,v_id2) AND estado_operativo <> 'vencida') THEN
        RAISE EXCEPTION 'RR-91 no venció todas las fechas superadas';
    END IF;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo:
     * «RR-88 permitió verificar reporte de funcionario».
     *
     * @expected check_violation. El mensaje debe coincidir con el
     * patrón RR-88:%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        INSERT INTO verifica VALUES (v_id2,'TEST-RR91-F');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-88 permitió verificar reporte de funcionario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-88:%' THEN RAISE; END IF;
    END;

    /**
     * @brief Habilitar competencia y cerrar el reporte.
     *
     * @details Se traslada la competencia del ente a A, se registra
     * fecha de cierre y responsable. Las restricciones se fuerzan y se
     * ejecuta la sincronización al día siguiente.
     *
     * @expected El reporte resuelto permanece resuelto.
     */
    UPDATE competencia SET nombre_municipio='A' WHERE rif_institucional='TEST-RR91-E';
    UPDATE incidencia SET estado_operativo='resuelta',fecha_cierre='2026-01-21' WHERE numero_reporte=v_id;
    INSERT INTO cierra VALUES (v_id,'TEST-RR91-F');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    PERFORM fn_actualizar_vencimientos('2026-01-22');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'resuelta' THEN
        RAISE EXCEPTION 'RR-91 cambió una incidencia resuelta';
    END IF;
    SET CONSTRAINTS ALL IMMEDIATE;
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;
\echo 'OK: RR-86 a RR-91'