-- ============================================================
/**
 * @file database/tests/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Restricciones y transiciones de incidencias.
 * @spec SDD-TP-02
 * @test Restricciones y transiciones de incidencias.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected Las relaciones, estados, verificaciones y cierres satisfacen los casos de
 * integridad.
 * @restriction RR-86, RR-91, RR-87, RR-88, RR-90
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- RR-86 a RR-91: identidades reales, competencia y vencimiento.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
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
    INSERT INTO incidencia (fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
        VALUES ('2026-01-01','medio','Prueba','preliminar','2026-01-10') RETURNING numero_reporte INTO v_id;
    INSERT INTO genera VALUES (v_id,v_visitante);
    INSERT INTO afecta_hito VALUES (v_id,'Test RR91','A','P','H');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        UPDATE genera SET id_cuenta=v_ente WHERE numero_reporte=v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-86 permitió un ente generador';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-86:%' THEN RAISE; END IF;
    END;
    BEGIN
        UPDATE genera SET id_cuenta=v_func WHERE numero_reporte=v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-87 permitió preliminar de funcionario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-87:%' THEN RAISE; END IF;
    END;
    BEGIN
        UPDATE incidencia SET estado_operativo='activa' WHERE numero_reporte=v_id;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-88 permitió activar reporte de visitante sin verificación';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-88:%' THEN RAISE; END IF;
    END;
    UPDATE incidencia SET estado_operativo='activa' WHERE numero_reporte=v_id;
    INSERT INTO verifica VALUES (v_id,'TEST-RR91-F');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        UPDATE incidencia SET estado_operativo='resuelta',fecha_cierre='2026-01-11' WHERE numero_reporte=v_id;
        INSERT INTO cierra VALUES (v_id,'TEST-RR91-F');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-90 permitió cerrar sin competencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-90:%' THEN RAISE; END IF;
    END;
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
    PERFORM fn_actualizar_vencimientos('2026-01-10');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'activa' THEN
        RAISE EXCEPTION 'RR-91 venció antes del final del día límite';
    END IF;
    PERFORM fn_actualizar_vencimientos('2026-01-11');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'vencida'
       OR (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id2) <> 'activa'
       OR (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id3) <> 'preliminar' THEN
        RAISE EXCEPTION 'RR-91 incumple vencimiento, prórroga o exclusión';
    END IF;
    INSERT INTO prorroga VALUES (v_id,'2026-01-20','Nueva fecha');
    PERFORM fn_actualizar_vencimientos('2026-01-11');
    IF (SELECT estado_operativo FROM incidencia WHERE numero_reporte=v_id) <> 'activa' THEN
        RAISE EXCEPTION 'RR-91 no reactivó incidencia prorrogada';
    END IF;
    IF fn_actualizar_vencimientos('2026-01-11') <> 0 THEN
        RAISE EXCEPTION 'RR-91 no es idempotente';
    END IF;
    PERFORM fn_actualizar_vencimientos('2026-01-21');
    IF EXISTS (SELECT 1 FROM incidencia WHERE numero_reporte IN (v_id,v_id2) AND estado_operativo <> 'vencida') THEN
        RAISE EXCEPTION 'RR-91 no venció todas las fechas superadas';
    END IF;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    BEGIN
        INSERT INTO verifica VALUES (v_id2,'TEST-RR91-F');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'RR-88 permitió verificar reporte de funcionario';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-88:%' THEN RAISE; END IF;
    END;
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
ROLLBACK;
\echo 'OK: RR-86 a RR-91'
