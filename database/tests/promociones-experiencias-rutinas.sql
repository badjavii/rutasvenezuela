/**
 * @file database/tests/promociones-experiencias-rutinas.sql
 * @brief Operaciones y consultas de promociones y experiencias.
 * @spec SDD-AC-04
 * @test Operaciones y consultas de promociones y experiencias.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Los casos de gestión cumplen los resultados y errores esperados.
 * @fixture fixtures/experiencias-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- HU-18 y HU-32: escenario completo dentro de una transacción desechable.
BEGIN;
SET LOCAL TIME ZONE 'America/Caracas';
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
\ir fixtures/experiencias-prueba.sql

INSERT INTO experiencia_turistica VALUES ('Paseo', CURRENT_DATE,'Recorrido cultural',10,4,0,CURRENT_DATE+1,NULL);
INSERT INTO promueve VALUES ('Paseo',CURRENT_DATE,'J-EXP');
INSERT INTO dirige VALUES ('Paseo',CURRENT_DATE,'RTN-EXP','LIC-EXP');
INSERT INTO transcurre VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','Ruta');
INSERT INTO incluye VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','P','H1');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- HU-18. Registrar con la identidad de comercio y consultar desde las dos partes.
INSERT INTO cuenta(contrasena) VALUES ('hash-otro') RETURNING id_cuenta AS otro_id \gset
INSERT INTO comercio VALUES ('J-OTRO','Segundo comercio EXP','gastronómico',12,'permiso','cuenta');
INSERT INTO cuenta_comercio VALUES ('J-OTRO',:otro_id);
INSERT INTO ubicado VALUES ('J-OTRO',0,0,0);
INSERT INTO disponible VALUES ('J-OTRO','martes','09:00','12:00');
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_mis_experiencias()); END $$;
SELECT set_config('app.id_cuenta', :'comercio_id', true);
CALL sp_registrar_experiencia('Visita guiada',CURRENT_DATE,CURRENT_DATE+1,'Museo y merienda',
    12.50,8,15,NULL,'J-EXP','["RTN-EXP","LIC-EXP"]','["Test EXP","M","Ruta"]',
    '[["Test EXP","M","P","H1"]]','["J-EXP"]');
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_mis_experiencias())=2;
    ASSERT NOT has_table_privilege('experiencia_turistica','INSERT');
    BEGIN
        CALL sp_registrar_experiencia('Inválida',CURRENT_DATE,CURRENT_DATE+1,'Otro comercio',
            5,1,0,NULL,'OTRO','["RTN-EXP","LIC-EXP"]','["Test EXP","M","Ruta"]','[]','["J-EXP"]');
        RAISE EXCEPTION 'Se aceptó un promotor ajeno';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia_id', true);
DO $$ BEGIN ASSERT (SELECT count(*) FROM fn_mis_experiencias())=2; END $$;
CALL sp_registrar_experiencia('Oferta del guía',CURRENT_DATE,CURRENT_DATE+2,'Ruta con servicio',
    10,4,0,NULL,'J-EXP','["RTN-EXP","LIC-EXP"]','["Test EXP","M","Ruta"]','[]','["J-EXP"]');
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_experiencias() e WHERE e->>'titulo'='Oferta del guía');
    BEGIN
        CALL sp_registrar_experiencia('Guía ajeno',CURRENT_DATE,CURRENT_DATE+1,'Prueba',
            5,1,0,NULL,'J-EXP','["RTN-OTRO","LIC-OTRA"]','["Test EXP","M","Ruta"]','[]','["J-EXP"]');
        RAISE EXCEPTION 'Se aceptó un guía ajeno';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
-- HU-18.3/4. Usar la misma credencial adquirida antes y después de un cambio de clave.
INSERT INTO credencial_digital VALUES ('EXP-01',CURRENT_DATE+1,12.50,2,'emitido');
INSERT INTO adquiere VALUES ('EXP-01','V-1');
INSERT INTO ampara VALUES ('EXP-01','Visita guiada',CURRENT_DATE);
INSERT INTO reserva_hito VALUES ('EXP-01','Test EXP','M','P','H1');
INSERT INTO valida VALUES ('EXP-01',:guia_id);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'otro_id', true);
DO $$ BEGIN
    BEGIN
        CALL sp_eliminar_experiencia('Oferta del guía',CURRENT_DATE);
        RAISE EXCEPTION 'Otro comercio eliminó la experiencia';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Otra',CURRENT_DATE,CURRENT_DATE+2,'Texto',14,3,10,NULL);
        RAISE EXCEPTION 'Otro comercio modificó la experiencia';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET LOCAL ROLE rol_guia;
SELECT set_config('app.id_cuenta', :'guia_id', true);
DO $$ BEGIN
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Paseo',CURRENT_DATE,CURRENT_DATE+2,'Texto',14,3,10,NULL);
        RAISE EXCEPTION 'Se aceptó una clave duplicada';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Otra',CURRENT_DATE,CURRENT_DATE+2,'Texto',14,1,10,NULL);
        RAISE EXCEPTION 'Se redujo el cupo por debajo de los beneficiarios';
    EXCEPTION WHEN check_violation THEN NULL; END;
    BEGIN
        CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Otra',CURRENT_DATE+2,CURRENT_DATE+3,'Texto',14,2,10,NULL);
        RAISE EXCEPTION 'Se excluyó una reserva de la vigencia';
    EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
CALL sp_modificar_experiencia('Visita guiada',CURRENT_DATE,'Visita cultural',CURRENT_DATE-1,CURRENT_DATE+2,'Texto',14,3,10,'CULTURA');
SET LOCAL ROLE rol_comercio;
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_mis_experiencias() e WHERE e->>'titulo'='Visita cultural' AND e->>'codigo_promocional'='CULTURA');
    BEGIN
        CALL sp_eliminar_experiencia('Visita cultural',CURRENT_DATE-1);
        RAISE EXCEPTION 'Se eliminó una experiencia con credencial';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL; END;
END $$;
CALL sp_eliminar_experiencia('Oferta del guía',CURRENT_DATE);
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM ampara WHERE codigo_credencial='EXP-01' AND titulo='Visita cultural' AND fecha_activacion=CURRENT_DATE-1);
    ASSERT NOT EXISTS (SELECT FROM experiencia_turistica WHERE titulo='Oferta del guía');
END $$;
SET CONSTRAINTS ALL DEFERRED;
DELETE FROM credencial_digital WHERE codigo_credencial='EXP-01';
DELETE FROM experiencia_turistica WHERE titulo='Visita cultural';
-- HU-32. La aplicación ejecuta la consulta con una cuenta real de visitante.
SELECT id_cuenta AS visitante_id FROM cuenta_visitante WHERE cedula_pasaporte='V-1' \gset
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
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
SET LOCAL ROLE rv_owner;
-- HU-32. Comprobar ambos límites aunque el servidor use otro huso horario.
SELECT CURRENT_DATE AS hoy_venezuela \gset
SET LOCAL TIME ZONE 'Pacific/Kiritimati';
UPDATE experiencia_turistica SET fecha_activacion=:'hoy_venezuela'::date-1,fecha_vencimiento=:'hoy_venezuela'::date
WHERE titulo='Paseo' AND fecha_activacion=:'hoy_venezuela'::date;
DO $$ BEGIN ASSERT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')), 'Vigente el día de vencimiento en Venezuela'; END $$;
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
-- Se puede seleccionar una ruta pública aunque hoy no tenga promociones.
DO $$ BEGIN ASSERT EXISTS (SELECT FROM fn_rutas_para_promociones() WHERE nombre_estado='Test EXP'); END $$;
UPDATE experiencia_turistica SET fecha_activacion=CURRENT_DATE+1, fecha_vencimiento=CURRENT_DATE+2
WHERE titulo='Paseo' AND fecha_activacion=CURRENT_DATE-2;
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_experiencias_vigentes('Test EXP','M','Ruta')); END $$;
ROLLBACK;
\echo 'OK: HU-18 y HU-32, gestión, propiedad, reservas y vigencia de las promociones'
