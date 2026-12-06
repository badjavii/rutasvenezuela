/**
 * @file database/tests/reportes-promociones.sql
 * @brief Indicadores de desempeño de experiencias.
 * @spec SDD-AC-06
 * @test Indicadores de desempeño de experiencias.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Los agregados por edición y actor cumplen las comprobaciones.
 * @fixture fixtures/experiencias-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- RP-2 no añade RR. Verifica los tres criterios con los roles de la aplicación.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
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
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'comercio_id', true);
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
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_desempeno_experiencias()); END $$;
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia_id', true);
DO $$ BEGIN ASSERT (SELECT count(*) FROM fn_desempeno_experiencias())=2; END $$;
SELECT set_config('app.id_cuenta', :'otro_guia_id', true);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_desempeno_experiencias()); END $$;
SET LOCAL ROLE rol_visitante;
DO $$ BEGIN
    BEGIN
        PERFORM * FROM fn_desempeno_experiencias();
        RAISE EXCEPTION 'Un visitante pudo consultar el reporte';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
ROLLBACK;
