-- ============================================================
/**
 * @file database/05_datos/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Carga cinco incidencias ficticias con estados distintos.
 * @spec SDD-TP-02
 * @dataset Preliminar, activa, descartada, vencida y resuelta; fechas relativas a Caracas.
 * @dependencies demo-dependencias-javier, patrimonio-hitos, instituciones-entes.
 * @tables incidencia, genera, afecta_hito, verifica, cierra, prorroga
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @note Fechas relativas a Caracas; se conservan todas las restricciones.
 */
-- ============================================================

SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_hoy DATE := (statement_timestamp() AT TIME ZONE 'America/Caracas')::date;
    v_visitante INTEGER;
    v_funcionario INTEGER;
    v_numero INTEGER;
    v_fila RECORD;
BEGIN
    SELECT id_cuenta INTO STRICT v_visitante FROM cuenta_visitante WHERE cedula_pasaporte='DEMO-J-V';
    SELECT id_cuenta INTO STRICT v_funcionario FROM cuenta_funcionario WHERE cedula_funcionario='DEMO-J-F';

    -- Generar cada reporte con su cuenta, objetivo y verificaciones coherentes.
    FOR v_fila IN SELECT * FROM (VALUES
        ('preliminar','medio','Acceso obstruido',2,5,true),
        ('activa','crítico','Deterioro de la entrada',2,3,false),
        ('descartada','bajo','Aviso no confirmado',3,1,true),
        ('vencida','medio','Señalización deteriorada',8,-2,false),
        ('resuelta','bajo','Limpieza completada',5,1,true)
    ) AS x(estado,severidad,narrativa,antiguedad,plazo,visitante)
    LOOP
        INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion,fecha_cierre)
        VALUES((v_hoy-v_fila.antiguedad)+time '09:00',v_fila.severidad,'DEMO-J: '||v_fila.narrativa,v_fila.estado,v_hoy+v_fila.plazo,
            CASE WHEN v_fila.estado='resuelta' THEN v_hoy-1 END)
        RETURNING numero_reporte INTO v_numero;
        INSERT INTO genera VALUES(v_numero,CASE WHEN v_fila.visitante THEN v_visitante ELSE v_funcionario END);
        INSERT INTO afecta_hito VALUES(v_numero,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración');
        IF v_fila.visitante AND v_fila.estado <> 'preliminar' THEN
            INSERT INTO verifica VALUES(v_numero,'DEMO-J-F');
        END IF;
        IF v_fila.estado='resuelta' THEN
            INSERT INTO cierra VALUES(v_numero,'DEMO-J-F');
        END IF;
        IF v_fila.estado='activa' THEN
            INSERT INTO prorroga VALUES(v_numero,v_hoy+7,'Prórroga ficticia de demostración');
        END IF;
    END LOOP;
END;
$$;
