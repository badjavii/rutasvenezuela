-- ============================================================
/**
 * @file database/05_datos/demo-dependencias-javier.sql
 * @author Javier Otero
 * @brief Fixtures mínimos de apoyo a incidencias y evaluaciones propias.
 * @note NO son la entrega de identidad ni de movilidad de los compañeros.
 * No se modifican sus tablas, funciones ni privilegios. Claves DEMO-J reservadas.
 * @security Contraseñas aleatorias desconocidas; sin credenciales de acceso compartidas.
 */
-- ============================================================
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- Preparar visitante y funcionario ficticios, usando el modelo ya integrado.
DO $$
DECLARE
    v_cuenta INTEGER;
    v_viaje INTEGER;
    v_inicio TIMESTAMP;
    v_numero INTEGER;
BEGIN
    INSERT INTO cuenta(contrasena) VALUES(fn_hash_contrasena_ente(gen_random_uuid()::text)) RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO visitante VALUES('DEMO-J-V','Visitante','Demostración','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES('DEMO-J-V',v_cuenta);

    INSERT INTO cuenta(contrasena) VALUES(fn_hash_contrasena_ente(gen_random_uuid()::text)) RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO funcionario VALUES('DEMO-J-F','Funcionario de demostración','Inspector ficticio');
    INSERT INTO cuenta_funcionario VALUES('DEMO-J-F',v_cuenta);
    INSERT INTO pertenece_a VALUES('DEMO-J-F','DEMO-J-002');

    -- Ruta de apoyo con dos hitos existentes y origen en su municipio.
    INSERT INTO ruta_turistica VALUES('Distrito Capital','Libertador','DEMO-J Ruta patrimonial',60,'08:00','baja');
    INSERT INTO ruta_fija VALUES('Distrito Capital','Libertador','DEMO-J Ruta patrimonial');
    INSERT INTO conforma VALUES
      ('Distrito Capital','Libertador','DEMO-J Ruta patrimonial','Distrito Capital','Libertador','Catedral','Centro histórico de demostración',1),
      ('Distrito Capital','Libertador','DEMO-J Ruta patrimonial','Miranda','Chacao','Chacao','Galería cultural de demostración',2);

    -- Dos viajes completos y uno abandonado; fechas relativas a la carga.
    FOR v_numero IN 1..3 LOOP
        v_inicio := ((statement_timestamp() AT TIME ZONE 'America/Caracas')::date - (5-v_numero)) + time '08:00';
        INSERT INTO recorrido(fecha_hora_inicio) VALUES(v_inicio) RETURNING id_recorrido INTO v_viaje;
        INSERT INTO realiza VALUES(v_viaje,'DEMO-J-V');
        INSERT INTO sobre VALUES(v_viaje,'Distrito Capital','Libertador','DEMO-J Ruta patrimonial');
        INSERT INTO transita VALUES(v_viaje,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración',v_inicio+interval '15 minutes');
        IF v_numero < 3 THEN
            INSERT INTO transita VALUES(v_viaje,'Miranda','Chacao','Chacao','Galería cultural de demostración',v_inicio+interval '30 minutes');
            UPDATE recorrido SET fecha_hora_fin=v_inicio+interval '60 minutes',estado_recorrido='completado' WHERE id_recorrido=v_viaje;
        ELSE
            UPDATE recorrido SET fecha_hora_fin=v_inicio+interval '60 minutes',estado_recorrido='abandonado' WHERE id_recorrido=v_viaje;
        END IF;
    END LOOP;
END;
$$;
