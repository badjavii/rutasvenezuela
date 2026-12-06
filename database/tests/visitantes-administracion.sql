/**
 * @file database/tests/visitantes-administracion.sql
 * @author Valeria Loreto
 * @brief Operaciones administrativas de visitantes.
 * @spec SDD-AC-01
 * @test Operaciones administrativas de visitantes.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las consultas, registro, modificación y eliminación satisfacen las aserciones.
 * @fixture fixtures/experiencias-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- HU-09.1 a HU-09.4. Los documentos y las cuentas de ensayo se revierten.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
\ir fixtures/experiencias-prueba.sql
INSERT INTO ruta_turistica VALUES ('Test EXP','M','Ruta fija',90,'08:00','baja');
INSERT INTO ruta_fija VALUES ('Test EXP','M','Ruta fija');
INSERT INTO conforma SELECT estado_ruta,municipio_ruta,'Ruta fija',estado_hito,municipio_hito,
    parroquia_hito,nombre_hito,orden FROM conforma WHERE nombre_ruta='Ruta';
INSERT INTO sirve VALUES ('RTN-EXP','LIC-EXP','Test EXP','M','Ruta fija');
INSERT INTO contratacion(fecha_contratacion) VALUES (CURRENT_DATE) RETURNING nro_contratacion AS contrato \gset
INSERT INTO contrata_visitante VALUES (:contrato,'V-1');
INSERT INTO contrata_guia VALUES (:contrato,'RTN-EXP','LIC-EXP');
INSERT INTO contrata_ruta VALUES (:contrato,'Test EXP','M','Ruta fija');
INSERT INTO credencial_digital VALUES ('V18-TEST',CURRENT_DATE+1,10,1,'emitido');
INSERT INTO adquiere VALUES ('V18-TEST','V-1');
INSERT INTO reserva_hito VALUES ('V18-TEST','Test EXP','M','P','H1');
INSERT INTO valida VALUES ('V18-TEST',:guia_id);
INSERT INTO recorrido(fecha_hora_inicio) VALUES (CURRENT_DATE-1) RETURNING id_recorrido AS recorrido_id \gset
INSERT INTO realiza VALUES (:recorrido_id,'V-1');
INSERT INTO sobre VALUES (:recorrido_id,'Test EXP','M','Ruta');
INSERT INTO transita VALUES (:recorrido_id,'Test EXP','M','P','H1',CURRENT_DATE-1+time '08:00'),
    (:recorrido_id,'Test EXP','M','P','H2',CURRENT_DATE-1+time '09:00');
UPDATE recorrido SET fecha_hora_fin=CURRENT_DATE-1+time '10:00',estado_recorrido='completado' WHERE id_recorrido=:recorrido_id;
INSERT INTO evaluacion_experiencia VALUES ('EV-V18',4,4,'Buen paseo',CURRENT_DATE,true);
INSERT INTO respaldada_por VALUES ('EV-V18',:recorrido_id);
INSERT INTO evalua_ruta VALUES ('EV-V18','Test EXP','M','Ruta');
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('V-NUEVO','prueba@example.test');
INSERT INTO cuenta_administrador VALUES ('V-NUEVO',:admin_id);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
DO $$
DECLARE
    nueva integer;
    con_ruta integer;
    clave text := gen_random_uuid()::text;
BEGIN
    CALL sp_guardar_visitante(NULL,'V-NUEVO','Ana','Paz','Venezuela','español','000','A+','Ninguna',clave);
    SELECT id_cuenta INTO STRICT nueva FROM fn_visitantes_admin() WHERE cedula_pasaporte='V-NUEVO';
    ASSERT EXISTS (SELECT FROM fn_visitantes_admin() WHERE id_cuenta=nueva AND nombres='Ana' AND grupo_sanguineo='A+');
    BEGIN
        CALL sp_guardar_visitante(NULL,'V-NUEVO','Ana','Paz','Venezuela','español','000','A+','Ninguna',clave);
        RAISE EXCEPTION 'Se aceptó un registro duplicado';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_guardar_visitante(nueva,'V-1','Ana','Paz','Venezuela','español','000','A+','Ninguna',NULL);
        RAISE EXCEPTION 'Se aceptó un documento duplicado en la edición';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    SELECT id_cuenta INTO STRICT con_ruta FROM fn_visitantes_admin() WHERE cedula_pasaporte='V-1';
    BEGIN
        CALL sp_eliminar_visitante(con_ruta);
        RAISE EXCEPTION 'Se eliminó al dueño de una ruta';
    EXCEPTION WHEN foreign_key_violation THEN
        ASSERT SQLERRM LIKE '%recorridos%evaluaciones%credenciales%rutas propias%contrataciones de guía%';
    END;
    CALL sp_guardar_visitante(con_ruta,'V-RENOMBRADO','Nuevo','Apellido','Venezuela','español','000','A+','Ninguna',NULL);
    CALL sp_guardar_visitante(nueva,'P-EDIT','Ana María','Paz','Perú','español','111','AB-','Rampa',NULL);
    ASSERT EXISTS (SELECT FROM fn_visitantes_admin() WHERE id_cuenta=nueva AND cedula_pasaporte='P-EDIT'
        AND pais_origen='Perú' AND telefono_emergencia='111' AND accesibilidad='Rampa');
    CALL sp_eliminar_visitante(nueva);
    ASSERT NOT EXISTS (SELECT FROM fn_visitantes_admin() WHERE id_cuenta=nueva);
    ASSERT NOT has_table_privilege('visitante','SELECT');
END $$;
-- Una edición sin clave conserva el acceso; una rotación invalida la clave anterior en V01.
SELECT gen_random_uuid()::text AS primera, gen_random_uuid()::text AS segunda \gset
CALL sp_guardar_visitante(NULL,'V-CLAVE','Alba','Luna','Venezuela','español','000','AB+','Rampa',:'primera');
SELECT id_cuenta AS rotada_id FROM fn_visitantes_admin() WHERE cedula_pasaporte='V-CLAVE' \gset
CALL sp_guardar_visitante(:rotada_id,'V-CLAVE','Alba','Luna','Venezuela','español','000','AB+','Rampa',NULL);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT id_sesion AS sesion_previa FROM fn_iniciar_sesion('visitante','V-CLAVE',:'primera') \gset
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
CALL sp_guardar_visitante(:rotada_id,'V-CLAVE','Alba','Luna','Venezuela','español','000','AB+','Rampa',:'segunda');
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
CREATE FUNCTION pg_temp.comprobar_clave_anterior(p_clave text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    PERFORM * FROM fn_iniciar_sesion('visitante','V-CLAVE',p_clave);
    RAISE EXCEPTION 'Se aceptó la contraseña anterior';
EXCEPTION WHEN invalid_password THEN NULL;
END;
$$;
SELECT pg_temp.comprobar_clave_anterior(:'primera');
SELECT EXISTS (SELECT FROM fn_iniciar_sesion('visitante','V-CLAVE',:'segunda')
                WHERE id_cuenta=:rotada_id AND rol='rol_visitante') AS acceso_correcto \gset
\if :acceso_correcto
\else
  DO $$ BEGIN RAISE EXCEPTION 'Falló la verificación de contraseña del visitante'; END $$;
\endif
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
CALL sp_eliminar_visitante(:rotada_id);
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT NOT EXISTS (SELECT FROM fn_validar_sesion(:'sesion_previa')) AS sesion_eliminada \gset
\if :sesion_eliminada
\else
  DO $$ BEGIN RAISE EXCEPTION 'Una sesión de la cuenta eliminada sigue siendo válida'; END $$;
\endif
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM crea WHERE cedula_pasaporte='V-RENOMBRADO');
    ASSERT EXISTS (SELECT FROM adquiere WHERE cedula_pasaporte='V-RENOMBRADO');
    ASSERT EXISTS (SELECT FROM realiza WHERE cedula_pasaporte='V-RENOMBRADO');
    ASSERT EXISTS (SELECT FROM contrata_visitante WHERE cedula_pasaporte='V-RENOMBRADO');
END $$;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_visitantes_admin(); RAISE EXCEPTION 'Identidad ajena aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$ BEGIN
    ASSERT NOT has_function_privilege(current_user,'sp_eliminar_visitante(integer)','EXECUTE');
    ASSERT NOT has_function_privilege(current_user,'fn_visitantes_admin()','EXECUTE');
END $$;
ROLLBACK;
