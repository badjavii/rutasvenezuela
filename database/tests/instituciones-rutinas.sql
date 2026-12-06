-- ============================================================
/**
 * @file database/tests/instituciones-rutinas.sql
 * @author Javier Otero
 * @brief Rutinas de gestión de entes públicos y competencia.
 * @spec SDD-TP-03
 * @test Rutinas de gestión de entes públicos y competencia.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected Las operaciones válidas y los rechazos esperados respetan las reglas
 * institucionales.
 * @restriction RR-4, RR-12, RR-82, RR-16
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- HU-31.1 a HU-31.4, RR-4/12/16/17/82: operaciones protegidas de entes.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
INSERT INTO cuenta(contrasena) VALUES ('hash-fixture') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-ENTE-ADMIN','ente@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-ENTE-ADMIN',:admin_id);
INSERT INTO estado VALUES ('Test ente API'),('Test ente API B');
INSERT INTO municipio VALUES ('Test ente API','A'),('Test ente API','B'),('Test ente API B','C');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
-- Preparar el contexto de permisos de prueba: app_rv.
-- Preparar el contexto de permisos de prueba: rol_administrador.
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
DO $$
DECLARE
    v_zonas JSONB := '[{"nombre_estado":"Test ente API","nombre_municipio":"A"}]';
    v_dos JSONB := '[{"nombre_estado":"Test ente API","nombre_municipio":"A"},{"nombre_estado":"Test ente API","nombre_municipio":"B"}]';
BEGIN
    CALL sp_registrar_ente('TEST-E-API','Ente API','municipal','Enlace','Decreto','clave-prueba',v_zonas);
    CALL sp_registrar_ente('TEST-E-API2','Ente API 2','estadal','Enlace','Decreto','clave-prueba',v_dos);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_entes() WHERE rif_institucional='TEST-E-API')
       OR (SELECT count(*) FROM fn_consultar_competencias('TEST-E-API2'))<>2 THEN
        RAISE EXCEPTION 'HU-31.2: faltan datos de consulta';
    END IF;
    BEGIN
        CALL sp_registrar_ente('TEST-E-API','Duplicado','municipal','Enlace','Decreto','clave-prueba',v_zonas);
        RAISE EXCEPTION 'HU-31.1: aceptó RIF repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_ente('TEST-E-DEN','Ente API','municipal','Enlace','Decreto','clave-prueba',v_zonas);
        RAISE EXCEPTION 'RR-12: aceptó denominación repetida';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_ente('TEST-E-RR82','Ente inválido','municipal','Enlace','Decreto','clave-prueba',v_dos);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Aceptó competencia municipal múltiple';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-82:%' THEN RAISE; END IF;
    END;
    BEGIN
        CALL sp_registrar_ente('TEST-E-RR16','Ente vacío','nacional','Enlace','Decreto','clave-prueba','[]');
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Aceptó ente sin competencia';
    EXCEPTION WHEN check_violation THEN
        IF SQLERRM NOT LIKE 'RR-16:%' THEN RAISE; END IF;
    END;
    CALL sp_modificar_ente('TEST-E-API','TEST-E-API3','Ente actualizado','estadal','Enlace 2','Decreto 2','nueva-clave',v_dos);
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    IF NOT EXISTS (SELECT 1 FROM fn_consultar_entes() WHERE rif_institucional='TEST-E-API3' AND denominacion='Ente actualizado')
       OR (SELECT count(*) FROM fn_consultar_competencias('TEST-E-API3'))<>2 THEN
        RAISE EXCEPTION 'HU-31.3: no actualizó ente y competencia';
    END IF;
    BEGIN
        CALL sp_modificar_ente('TEST-E-API3','TEST-E-API2','Ente actualizado','estadal','Enlace','Decreto',NULL,v_dos);
        RAISE EXCEPTION 'Aceptó cambio de RIF repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        PERFORM contrasena FROM cuenta;
        RAISE EXCEPTION 'Expuso contraseñas directamente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
DO $$
DECLARE
    v_hash TEXT;
    v_func INTEGER;
BEGIN
    SELECT c.contrasena INTO v_hash FROM cuenta c JOIN cuenta_ente_publico ce USING(id_cuenta)
        WHERE ce.rif_institucional='TEST-E-API3';
    IF v_hash IS NULL OR v_hash='nueva-clave' OR extensions.crypt('nueva-clave',v_hash)<>v_hash THEN
        RAISE EXCEPTION 'No almacenó hash verificable de contraseña';
    END IF;
    INSERT INTO cuenta(contrasena) VALUES ('hash-fixture-f') RETURNING id_cuenta INTO v_func;
    INSERT INTO funcionario VALUES ('TEST-E-F','Funcionario','Cargo');
    INSERT INTO cuenta_funcionario VALUES ('TEST-E-F',v_func);
    INSERT INTO pertenece_a VALUES ('TEST-E-F','TEST-E-API3');
END $$;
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
    BEGIN
        CALL sp_eliminar_ente('TEST-E-API3');
        RAISE EXCEPTION 'HU-31.4: eliminó ente con funcionario';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN NULL;
    END;
    CALL sp_eliminar_ente('TEST-E-API2');
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
    IF EXISTS (SELECT 1 FROM fn_consultar_entes() WHERE rif_institucional='TEST-E-API2') THEN
        RAISE EXCEPTION 'HU-31.4: no eliminó ente libre';
    END IF;
END $$;
-- Preparar el contexto de permisos de prueba: rol_visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    BEGIN
        PERFORM fn_consultar_entes();
        RAISE EXCEPTION 'Concedió consulta de entes al visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: rutinas protegidas de instituciones'
