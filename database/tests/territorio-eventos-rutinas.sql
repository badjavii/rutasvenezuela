-- ============================================================
/**
 * @file database/tests/territorio-eventos-rutinas.sql
 * @brief Rutinas de gestión territorial y eventos.
 * @spec SDD-TP-07, SDD-TP-05
 * @test Rutinas de gestión territorial y eventos.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las operaciones y excepciones cumplen los contratos comprobados.
 * @fixture fixtures/hitos-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- HU-12, HU-33, HU-34 y HU-24: contrato de operaciones y seguridad.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
INSERT INTO cuenta(contrasena) VALUES ('hash-test-rutinas') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-RUT-ADMIN','rutinas@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-RUT-ADMIN', :admin_id);
INSERT INTO cuenta(contrasena) VALUES ('hash-test-visitante') RETURNING id_cuenta AS visit_id \gset
INSERT INTO visitante VALUES ('TEST-RUT-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-RUT-V', :visit_id);
INSERT INTO estado VALUES ('Test eventos API');
INSERT INTO municipio VALUES ('Test eventos API','M');
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('Test eventos API','M','P','H1','H2');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
-- Preparar el contexto de permisos de prueba: rol_administrador.
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
DO $$
BEGIN
    -- La identidad administrativa se verifica mediante las rutinas públicas.
    CALL sp_registrar_estado('Test API A');
    CALL sp_registrar_estado('Test API B');
    CALL sp_registrar_municipio('Test API A','M');
    CALL sp_registrar_municipio('Test API B','M');
    CALL sp_registrar_parroquia('Test API A','M','P');
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_estados() WHERE nombre_estado='Test API A')
        OR NOT EXISTS (SELECT 1 FROM fn_consultar_municipios('Test API A') WHERE nombre_municipio='M')
        OR NOT EXISTS (SELECT 1 FROM fn_consultar_parroquias('Test API A','M') WHERE nombre_parroquia='P') THEN
        RAISE EXCEPTION 'Faltan registros del catálogo';
    END IF;
    BEGIN
        CALL sp_registrar_estado('Test API A');
        RAISE EXCEPTION 'Aceptó estado repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        CALL sp_eliminar_estado('Test API A');
        RAISE EXCEPTION 'Eliminó estado con dependencias';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    CALL sp_modificar_estado('Test API A','Test API C');
    CALL sp_modificar_municipio('Test API C','M','Test API C','M2');
    CALL sp_modificar_parroquia('Test API C','M2','P','Test API B','M','P2');
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_parroquias('Test API B','M') WHERE nombre_parroquia='P2') THEN
        RAISE EXCEPTION 'No se trasladó parroquia';
    END IF;
    CALL sp_eliminar_parroquia('Test API B','M','P2');
    CALL sp_eliminar_municipio('Test API B','M');
    CALL sp_eliminar_municipio('Test API C','M2');
    CALL sp_eliminar_estado('Test API B');
    CALL sp_eliminar_estado('Test API C');
    CALL sp_registrar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-05');
    CALL sp_registrar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-06');
    CALL sp_registrar_evento('Test eventos API','M','P','H2','Fiesta','2026-12-05');
    BEGIN
        CALL sp_registrar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-05');
        RAISE EXCEPTION 'Aceptó evento repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    CALL sp_modificar_evento('Test eventos API','M','P','H1','Fiesta','2026-12-05','Festival','2026-12-07');
    IF (SELECT count(*) FROM fn_consultar_eventos('Test eventos API','M','P','H1')) <> 2 THEN
        RAISE EXCEPTION 'Cronograma incorrecto';
    END IF;
    CALL sp_eliminar_evento('Test eventos API','M','P','H1','Festival','2026-12-07');
    IF (SELECT count(*) FROM fn_consultar_eventos('Test eventos API','M','P','H1')) <> 1 THEN
        RAISE EXCEPTION 'No se eliminó evento';
    END IF;
    BEGIN
        PERFORM 1 FROM estado LIMIT 1;
        RAISE EXCEPTION 'Acceso directo a tabla';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta', :'visit_id', true);
DO $$
BEGIN
    BEGIN
        CALL sp_registrar_estado('Test acceso falso');
        RAISE EXCEPTION 'Aceptó cuenta visitante como administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta', '', true);
DO $$
BEGIN
    BEGIN
        PERFORM fn_consultar_estados();
        RAISE EXCEPTION 'Aceptó contexto vacío';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
-- Preparar el contexto de permisos de prueba: rol_visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visit_id', true);
DO $$
BEGIN
    BEGIN
        CALL sp_registrar_estado('Test acceso falso');
        RAISE EXCEPTION 'Concedió rutina administrativa a visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
    BEGIN
        PERFORM fn_consultar_eventos('Test eventos API','M','P','H1');
        RAISE EXCEPTION 'Concedió consulta administrativa a visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: rutinas de territorio y eventos, permisos y contexto'
