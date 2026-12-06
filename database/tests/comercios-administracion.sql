-- ============================================================
/**
 * @file database/tests/comercios-administracion.sql
 * @brief Operaciones de administración de comercios.
 * @spec SDD-AC-02
 * @test Operaciones de administración de comercios.
 * @scenario Ejecuta los casos y las comprobaciones definidos en el script.
 * @expected Las operaciones autorizadas conservan las relaciones requeridas y las aserciones
 * detectan resultados inválidos.
 * @fixture fixtures/experiencias-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 10 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- HU-30. Las operaciones se ejecutan con la misma cuenta técnica que usa la aplicación.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
\ir fixtures/experiencias-prueba.sql
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('ADMIN-30','admin@example.test');
INSERT INTO cuenta_administrador VALUES ('ADMIN-30',:admin_id);
INSERT INTO credencial_digital VALUES ('C-30',timestamp '2026-12-08 10:00',10,2,'emitido');
INSERT INTO adquiere VALUES ('C-30','V-1');
INSERT INTO reserva_comercio VALUES ('C-30','J-EXP');
INSERT INTO valida VALUES ('C-30',:comercio_id);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
SELECT gen_random_uuid()::text AS clave \gset
CALL sp_guardar_comercio(NULL,'J-30','Café Sur','gastronómico',20,'Permiso A','Banco A',
    10.123456,-66.654321,521.12,'[{"day":"martes","opens":"09:00","closes":"12:00"}]',:'clave');
SELECT id_cuenta AS nuevo FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-30' \gset
DO $$ DECLARE id integer;
BEGIN
    SELECT id_cuenta INTO STRICT id FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-30';
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(id) WHERE latitud=10.123456 AND elevacion=521.12
        AND permiso_sanitario='Permiso A' AND cuenta_bancaria='Banco A' AND jsonb_array_length(horarios)=1);
    BEGIN
        CALL sp_guardar_comercio(id,'J-EXP','Nombre libre','sanitario',10,'P','B',0,0,0,NULL,NULL);
        RAISE EXCEPTION 'Se admitió un RIF repetido';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_guardar_comercio(id,'J-30','Comercio EXP','sanitario',10,'P','B',0,0,0,NULL,NULL);
        RAISE EXCEPTION 'Se admitió una razón social repetida';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_guardar_comercio(id,'J-30','Otro','sanitario',10,'P','B',0,0,0,
          '[{"day":"lunes","opens":"08:00","closes":"10:00"},{"day":"lunes","opens":"09:00","closes":"11:00"}]',NULL);
        RAISE EXCEPTION 'Se admitieron dos franjas cruzadas';
    EXCEPTION WHEN check_violation THEN NULL; END;
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(id) WHERE razon_social='Café Sur' AND elevacion=521.12);
END $$;
CALL sp_guardar_comercio(:nuevo,'J-30A','Café Norte','alquiler de equipos',28,'Permiso B','Banco B',0,0,0,
    '[{"day":"lunes","opens":"09:00","closes":"12:00"},{"day":"lunes","opens":"12:00","closes":"15:00"}]',NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT EXISTS (SELECT FROM fn_iniciar_sesion('comercio','J-30A',:'clave') WHERE id_cuenta=:nuevo) AS acceso \gset
\if :acceso
\else
    DO $$ BEGIN RAISE EXCEPTION 'El RIF actualizado no abre la misma cuenta'; END $$;
\endif
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
CALL sp_eliminar_comercio(:nuevo);
CALL sp_guardar_comercio(NULL,'J-VALIDA','Aliado de prueba','sanitario',10,'P','B',0,0,0,
    '[{"day":"domingo","opens":"08:01:02.123456","closes":"24:00"}]',:'clave');
SELECT id_cuenta AS validador FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-VALIDA' \gset
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-VALIDA'
        AND horarios->0->>'opens'='08:01:02.123456' AND horarios->0->>'closes'='24:00:00');
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
INSERT INTO credencial_digital VALUES ('C-30-H',CURRENT_DATE+1,10,2,'emitido');
INSERT INTO adquiere VALUES ('C-30-H','V-1');
INSERT INTO reserva_hito VALUES ('C-30-H','Test EXP','M','P','H1');
INSERT INTO valida VALUES ('C-30-H',:validador);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
DO $$ DECLARE id integer; fallo text; BEGIN
    SELECT id_cuenta INTO STRICT id FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-VALIDA';
    BEGIN CALL sp_eliminar_comercio(id); RAISE EXCEPTION 'Se borró al validador de una credencial de hito';
    EXCEPTION WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS fallo=CONSTRAINT_NAME;
        ASSERT fallo='fk_valida_cuenta';
    END;
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(id) WHERE rif_juridico='J-VALIDA');
END $$;
CALL sp_guardar_comercio(:comercio_id,'J-REN','Comercio EXP','gastronómico',12,'Permiso','Banco',0,0,0,NULL,NULL);
DO $$ DECLARE id integer;
BEGIN
    SELECT id_cuenta INTO STRICT id FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-REN';
    BEGIN
        CALL sp_guardar_comercio(id,'J-REN','Comercio EXP','gastronómico',12,'P','B',0,0,0,
            '[{"day":"martes","opens":"11:00","closes":"14:00"}]',NULL);
        RAISE EXCEPTION 'Se perdió el horario de una reserva';
    EXCEPTION WHEN check_violation THEN ASSERT SQLERRM LIKE '%reserva%'; END;
    BEGIN CALL sp_eliminar_comercio(id); RAISE EXCEPTION 'Se eliminó un comercio reservado';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
SELECT NOT EXISTS (SELECT FROM cuenta WHERE id_cuenta=:nuevo) AS borrada \gset
\if :borrada
\else
    DO $$ BEGIN RAISE EXCEPTION 'Quedó la cuenta sin comercio'; END $$;
\endif
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM reserva_comercio WHERE codigo_credencial='C-30' AND rif_juridico='J-REN');
    ASSERT EXISTS (SELECT FROM disponible WHERE rif_juridico='J-REN' AND hora_apertura='09:00');
    ASSERT EXISTS (SELECT FROM registra WHERE (latitud,longitud,elevacion)=(0,0,0));
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;
DO $$ BEGIN ASSERT NOT has_function_privilege(current_user,'fn_comercios_admin(integer)','EXECUTE'); END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_comercios_admin(NULL); RAISE EXCEPTION 'La cuenta de comercio pudo consultar los datos administrativos';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
ROLLBACK;
