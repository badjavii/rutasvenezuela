/**
 * @file database/tests/evaluaciones-consulta.sql
 * @brief Consulta de valoraciones de rutas.
 * @spec SDD-AC-05
 * @test Consulta de valoraciones de rutas.
 * @scenario Ejecuta los casos y comprobaciones descritos en los comentarios del script.
 * @expected Los resultados y las restricciones de visibilidad satisfacen las aserciones.
 * @dependencies fixtures/rutas-valoraciones-base.sql, fixtures/valoraciones-ruta-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- HU-06 C1–C4. Los datos se validan con las restricciones reales antes de la consulta.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
\ir fixtures/rutas-valoraciones-base.sql
\ir fixtures/valoraciones-ruta-prueba.sql
INSERT INTO municipio VALUES ('Test EXP','Otro');
SELECT pg_temp.crear_hitos('Test EXP','Otro','P','H1','H2');
INSERT INTO ruta_turistica VALUES ('Test EXP','Otro','Ruta',50,'09:00','baja');
INSERT INTO ruta_fija VALUES ('Test EXP','Otro','Ruta');
INSERT INTO conforma SELECT estado_ruta,'Otro',nombre_ruta,estado_hito,'Otro',parroquia_hito,nombre_hito,orden
    FROM conforma WHERE municipio_ruta='M';
SET CONSTRAINTS ALL IMMEDIATE;
SELECT id_cuenta AS lector FROM cuenta_visitante WHERE cedula_pasaporte='V-2' \gset
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'lector', true);
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_valoraciones_ruta('Test EXP','M','Ruta'))=2;
    ASSERT (SELECT count(DISTINCT autor) FROM fn_valoraciones_ruta('Test EXP','M','Ruta'))=1;
    ASSERT EXISTS (SELECT FROM fn_valoraciones_ruta('Test EXP','M','Ruta') WHERE calificacion=5
        AND indice_seguridad=4 AND fecha_emision=CURRENT_DATE-1 AND recorrido_verificado
        AND opinion_textual='En mi segunda visita encontré mejor señalización.');
    ASSERT NOT EXISTS (SELECT FROM fn_valoraciones_ruta('Test EXP','Otro','Ruta'));
    BEGIN PERFORM * FROM fn_valoraciones_ruta('Estado inexistente','M','Ruta');
        RAISE EXCEPTION 'Se aceptó una ruta inexistente';
    EXCEPTION WHEN no_data_found THEN NULL; END;
END $$;
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_valoraciones_ruta('Test EXP','M','Ruta'); RAISE EXCEPTION 'Identidad ajena aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET LOCAL ROLE rol_comercio;
DO $$ BEGIN ASSERT NOT has_function_privilege(current_user,'fn_valoraciones_ruta(varchar,varchar,varchar)','EXECUTE'); END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
UPDATE ruta_dinamica SET visibilidad='privada' WHERE nombre_estado='Test EXP' AND nombre_municipio='M' AND nombre_ruta='Ruta';
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'lector', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_valoraciones_ruta('Test EXP','M','Ruta'); RAISE EXCEPTION 'Se mostraron valoraciones privadas';
    EXCEPTION WHEN no_data_found THEN NULL; END;
END $$;
ROLLBACK;
