/**
 * @file database/tests/funcionarios-administracion.sql
 * @brief Comprueba operaciones administrativas de funcionarios.
 * @spec SDD-AC-01, SDD-TP-03
 * @test Comprueba operaciones administrativas de funcionarios.
 * @scenario Ejecuta los casos y comprobaciones descritos en los comentarios del script.
 * @expected Los casos de gestión y adscripción cumplen las aserciones y errores esperados.
 * @dependencies fixtures/visitantes-prueba.sql, fixtures/hitos-prueba.sql,
 * fixtures/funcionarios-incidencias-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- HU-26.1 a HU-26.4. El administrador trabaja con la identidad real de su sesión.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
\ir fixtures/visitantes-prueba.sql
\ir fixtures/hitos-prueba.sql
INSERT INTO estado VALUES ('Test EXP');
INSERT INTO municipio VALUES ('Test EXP','M');
SELECT pg_temp.crear_hitos('Test EXP','M','P','H1');
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('ADMIN-26','admin@example.test');
INSERT INTO cuenta_administrador VALUES ('ADMIN-26',:admin_id);
INSERT INTO municipio VALUES ('Test EXP','N');
INSERT INTO ente_publico VALUES ('G-26A','Oficina A','municipal','Enlace','Decreto'),
    ('G-26B','Oficina B','municipal','Enlace','Decreto');
INSERT INTO competencia VALUES ('G-26A','Test EXP','M'),('G-26B','Test EXP','N');
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS ente_a \gset
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS ente_b \gset
INSERT INTO cuenta_ente_publico VALUES ('G-26A',:ente_a),('G-26B',:ente_b);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
SELECT gen_random_uuid()::text AS clave \gset
CALL sp_guardar_funcionario(NULL,'V-1','Ana Gil','Inspectora','G-26A',:'clave');
SELECT id_cuenta AS elegido FROM fn_funcionarios_admin('G-26A') WHERE cedula_funcionario='V-1' \gset
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_instituciones_para_funcionarios() WHERE rif_institucional IN ('G-26A','G-26B'))=2;
    ASSERT NOT EXISTS (SELECT FROM fn_funcionarios_admin('G-26B'));
    BEGIN
        CALL sp_guardar_funcionario(NULL,'V-1','Ana','Inspectora','G-26B',gen_random_uuid()::text);
        RAISE EXCEPTION 'Se aceptó una cédula duplicada';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_guardar_funcionario(NULL,'F-INV','Ana','Inspectora','G-INVALIDO',gen_random_uuid()::text);
        RAISE EXCEPTION 'Se aceptó una institución inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
END $$;
CALL sp_guardar_funcionario(:elegido,'F-NUEVA','Ana Gil','Coordinadora','G-26B',NULL);
DO $$ BEGIN
    ASSERT NOT EXISTS (SELECT FROM fn_funcionarios_admin('G-26A'));
    ASSERT EXISTS (SELECT FROM fn_funcionarios_admin('G-26B') WHERE cedula_funcionario='F-NUEVA' AND cargo='Coordinadora');
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT id_sesion AS sesion_funcionario FROM fn_iniciar_sesion('funcionario','F-NUEVA',:'clave')
WHERE id_cuenta=:elegido AND rol='rol_funcionario' \gset
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
CALL sp_eliminar_funcionario(:elegido);
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM fn_funcionarios_admin('G-26B') WHERE cedula_funcionario='F-NUEVA'); END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT NOT EXISTS (SELECT FROM fn_validar_sesion(:'sesion_funcionario')) AS sesion_eliminada \gset
\if :sesion_eliminada
\else
    DO $$ BEGIN RAISE EXCEPTION 'La sesión de la cuenta eliminada sigue vigente'; END $$;
\endif
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
\ir fixtures/funcionarios-incidencias-prueba.sql
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
DO $$
DECLARE protegido record;
BEGIN
    FOR protegido IN SELECT * FROM fn_funcionarios_admin('G-26A') LOOP
        BEGIN
            CALL sp_eliminar_funcionario(protegido.id_cuenta);
            RAISE EXCEPTION 'Se eliminó un funcionario con incidencias';
        EXCEPTION WHEN foreign_key_violation THEN
            IF protegido.cedula_funcionario IN ('F-VER','F-CIE') THEN
                ASSERT SQLERRM LIKE '%verificó o cerró%';
            END IF;
        END;
    END LOOP;
    ASSERT (SELECT count(*) FROM fn_funcionarios_admin('G-26A'))=3;
END $$;
CALL sp_guardar_funcionario(:cierre,'F-CAMBIO','Funcionario de cierre','Supervisor','G-26A',NULL);
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ DECLARE cuenta_cierre integer; BEGIN
    SELECT id_cuenta INTO STRICT cuenta_cierre FROM fn_funcionarios_admin(NULL) WHERE cedula_funcionario='F-CAMBIO';
    BEGIN
        CALL sp_guardar_funcionario(cuenta_cierre,'F-CAMBIO','Funcionario de cierre','Supervisor','G-26B',NULL);
        RAISE EXCEPTION 'Se perdió la competencia de un cierre';
    EXCEPTION WHEN check_violation THEN ASSERT SQLERRM LIKE 'RR-90:%'; END;
    ASSERT EXISTS (SELECT FROM fn_funcionarios_admin('G-26A') WHERE id_cuenta=cuenta_cierre);
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_funcionario;
DO $$ BEGIN
    ASSERT NOT has_function_privilege(current_user,'fn_funcionarios_admin(text)','EXECUTE');
    ASSERT NOT has_function_privilege(current_user,'sp_eliminar_funcionario(integer)','EXECUTE');
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'ente_a', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_instituciones_para_funcionarios(); RAISE EXCEPTION 'Se aceptó una cuenta ajena';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
