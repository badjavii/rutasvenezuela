/**
 * @file database/tests/rls-selectivo.sql
 * @brief Aislamiento territorial y permisos del lector interno.
 * @spec SDD-SEG
 * @test Aislamiento territorial y permisos del lector interno.
 * @scenario Dos instituciones con funcionarios y municipios diferentes; comprobar las
 * políticas bajo el rol lector y las consultas de los actores.
 * @expected Las políticas y consultas excluyen registros ajenos y el rol lector conserva sus
 * restricciones.
 * @fixture fixtures/hitos-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- RLS selectivo: se comprueba la política con el rol interno y las API con actores.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM pg_roles WHERE rolname='rv_reader' AND NOT rolcanlogin AND NOT rolbypassrls AND NOT rolsuper);
    ASSERT (SELECT count(*) FROM pg_class WHERE oid IN ('incidencia'::regclass,'competencia'::regclass) AND relrowsecurity AND NOT relforcerowsecurity)=2;
    ASSERT (SELECT count(*) FROM pg_proc WHERE oid IN ('fn_consultar_incidencias()'::regprocedure,'fn_detalle_incidencias_gestion()'::regprocedure,'fn_reporte_conservacion(varchar,varchar)'::regprocedure,'fn_consultar_territorio_conservacion()'::regprocedure) AND proowner='rv_reader'::regrole AND prosecdef)=4;
    ASSERT NOT pg_has_role('app_rv','rv_reader','MEMBER');
    ASSERT NOT has_table_privilege('rol_funcionario','incidencia','SELECT');
    ASSERT NOT has_table_privilege('rol_ente','competencia','SELECT');
    ASSERT NOT has_table_privilege('rv_reader','cuenta','SELECT');
    ASSERT NOT has_table_privilege('rv_reader','incidencia','UPDATE');
END $$;

INSERT INTO estado VALUES ('TEST RLS');
INSERT INTO municipio VALUES ('TEST RLS','A'),('TEST RLS','B');
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('TEST RLS','A','P','H1','H2');
SELECT pg_temp.crear_hitos('TEST RLS','B','P','H3');
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS ea \gset
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS eb \gset
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS fa \gset
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS fb \gset
INSERT INTO ente_publico VALUES ('TEST-RLS-EA','Ente A','municipal','Enlace','Decreto'),('TEST-RLS-EB','Ente B','municipal','Enlace','Decreto');
INSERT INTO cuenta_ente_publico VALUES ('TEST-RLS-EA',:ea),('TEST-RLS-EB',:eb);
INSERT INTO competencia VALUES ('TEST-RLS-EA','TEST RLS','A'),('TEST-RLS-EB','TEST RLS','B');
INSERT INTO funcionario VALUES ('TEST-RLS-FA','Funcionario A','Cargo'),('TEST-RLS-FB','Funcionario B','Cargo');
INSERT INTO cuenta_funcionario VALUES ('TEST-RLS-FA',:fa),('TEST-RLS-FB',:fb);
INSERT INTO pertenece_a VALUES ('TEST-RLS-FA','TEST-RLS-EA'),('TEST-RLS-FB','TEST-RLS-EB');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_funcionario;
SELECT set_config('app.id_cuenta', :'fa', true);
CALL sp_reportar_incidencia((statement_timestamp() AT TIME ZONE 'America/Caracas')::timestamp, (statement_timestamp() AT TIME ZONE 'America/Caracas')::date+3,'crítico','RLS A','{"nombre_estado":"TEST RLS","nombre_municipio":"A","nombre_parroquia":"P","nombre_hito":"H1"}','[]',NULL) \gset
SELECT set_config('test.rls_a', :'p_reporte', true);
SELECT set_config('app.id_cuenta', :'fb', true);
CALL sp_reportar_incidencia((statement_timestamp() AT TIME ZONE 'America/Caracas')::timestamp, (statement_timestamp() AT TIME ZONE 'America/Caracas')::date+3,'crítico','RLS B','{"nombre_estado":"TEST RLS","nombre_municipio":"B","nombre_parroquia":"P","nombre_hito":"H3"}','[]',NULL) \gset
SELECT set_config('test.rls_b', :'p_reporte', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_b')::integer);
    ASSERT NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT NOT EXISTS (SELECT FROM jsonb_array_elements(fn_detalle_incidencias_gestion()) x WHERE (x->>'numero_reporte')::integer=current_setting('test.rls_a')::integer);
END $$;
SELECT set_config('app.id_cuenta', :'fa', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT NOT EXISTS (SELECT FROM fn_consultar_incidencias() WHERE numero_reporte=current_setting('test.rls_b')::integer);
END $$;
SET LOCAL ROLE rol_ente;
SELECT set_config('app.id_cuenta', :'ea', true);
DO $$
BEGIN
    ASSERT fn_consultar_territorio_conservacion()='[{"nombre_estado":"TEST RLS","nombre_municipio":"A"}]'::jsonb;
    ASSERT (fn_reporte_conservacion('TEST RLS','B')->>'disponibles')::integer=0;
END $$;
SELECT set_config('app.id_cuenta', :'eb', true);
DO $$
BEGIN
    ASSERT fn_consultar_territorio_conservacion()='[{"nombre_estado":"TEST RLS","nombre_municipio":"B"}]'::jsonb;
    ASSERT (fn_reporte_conservacion('TEST RLS','A')->>'disponibles')::integer=0;
END $$;
SELECT set_config('app.id_cuenta', '', true);
DO $$
BEGIN
    BEGIN
        PERFORM fn_consultar_territorio_conservacion();
        RAISE EXCEPTION 'Consulta sin identidad aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_reader;
SELECT set_config('app.id_cuenta', :'fa', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT NOT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_b')::integer);
    ASSERT (SELECT count(*) FROM competencia)=1;
END $$;
SELECT set_config('app.id_cuenta', :'fb', true);
DO $$
BEGIN
    ASSERT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_b')::integer);
    ASSERT NOT EXISTS (SELECT FROM incidencia WHERE numero_reporte=current_setting('test.rls_a')::integer);
    ASSERT (SELECT count(*) FROM competencia)=1;
END $$;
RESET ROLE;
ROLLBACK;
\echo 'OK: RLS selectivo'
