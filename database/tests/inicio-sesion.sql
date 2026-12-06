-- ============================================================
/**
 * @file database/tests/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Autenticación y ciclo de vida de sesiones.
 * @spec SDD-AC-01, SDD-SEG
 * @test Autenticación y ciclo de vida de sesiones.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected Las sesiones válidas, rechazos, vencimientos y revocaciones cumplen las
 * aserciones.
 * @restriction RR-61
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Spec: specs/actors-commerce/actores-identidades/spec.md (sección 8, inicio de sesión).
-- Acuerdos de login y sesión del 02/12/2026 (docs/development/security.md): el rol se
-- deriva de la cuenta; la ambigüedad se rechaza; 30 minutos; cerrar una sesión no
-- cierra las otras. Todo se revierte al final.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------
-- Fixture. Las contraseñas se guardan con bcrypt, como en el resto del esquema.
CREATE FUNCTION pg_temp.cuenta(p_clave text) RETURNS integer
LANGUAGE sql AS $$
    INSERT INTO rutasvzla.cuenta (contrasena)
    VALUES (extensions.crypt(p_clave, extensions.gen_salt('bf', 4))) RETURNING id_cuenta;
$$;

-- Una persona con dos roles: la misma cédula es visitante y funcionario, con dos
-- cuentas distintas (RR-61) y contraseñas distintas.
SELECT pg_temp.cuenta('clave-visitante') AS visitante_id \gset
INSERT INTO visitante VALUES ('X-SES', 'Ana', 'Prueba', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('X-SES', :visitante_id);
SELECT pg_temp.cuenta('clave-funcionario') AS funcionario_id \gset
INSERT INTO funcionario VALUES ('X-SES', 'Ana Prueba', 'Inspectora');
INSERT INTO cuenta_funcionario VALUES ('X-SES', :funcionario_id);

-- Un guía con dos licencias del mismo RTN, cada una con su cuenta.
SELECT pg_temp.cuenta('clave-licencia-1') AS guia1_id \gset
SELECT pg_temp.cuenta('clave-licencia-2') AS guia2_id \gset
INSERT INTO guia VALUES ('RTN-SES', 'LIC-1', 'Guía de prueba', 3, 10), ('RTN-SES', 'LIC-2', 'Guía de prueba', 3, 10);
INSERT INTO cuenta_guia VALUES ('RTN-SES', 'LIC-1', :guia1_id), ('RTN-SES', 'LIC-2', :guia2_id);

-- Otro RTN con dos licencias y la misma contraseña: la licencia determina la cuenta.
SELECT pg_temp.cuenta('clave-repetida') AS guia3_id \gset
SELECT pg_temp.cuenta('clave-repetida') AS guia4_id \gset
INSERT INTO guia VALUES ('RTN-DOBLE', 'LIC-A', 'Guía de prueba', 3, 10), ('RTN-DOBLE', 'LIC-B', 'Guía de prueba', 3, 10);
INSERT INTO cuenta_guia VALUES ('RTN-DOBLE', 'LIC-A', :guia3_id), ('RTN-DOBLE', 'LIC-B', :guia4_id);

SELECT pg_temp.cuenta('clave-admin') AS admin_id \gset
INSERT INTO administrador VALUES ('A-SES', 'sesiones@example.org');
INSERT INTO cuenta_administrador VALUES ('A-SES', :admin_id);

-- ------------------------------------------
-- Rechazo genérico: el mismo código y el mismo mensaje, sin decir qué falló.
CREATE PROCEDURE pg_temp.rechaza(p_tipo text, p_identificador text, p_clave text, p_caso text, p_licencia varchar DEFAULT NULL)
LANGUAGE plpgsql AS $$
BEGIN
    PERFORM * FROM rutasvzla.fn_iniciar_sesion(p_tipo, p_identificador, p_clave, p_licencia);
    RAISE EXCEPTION 'Se aceptó la entrada: %', p_caso;
EXCEPTION WHEN invalid_password THEN
    IF SQLERRM <> 'El identificador o la contraseña no coinciden.' THEN
        RAISE EXCEPTION 'El rechazo de «%» revela información: %', p_caso, SQLERRM;
    END IF;
END;
$$;

CREATE PROCEDURE pg_temp.test_iniciar_sesion(p_visitante integer, p_funcionario integer, p_guia1 integer,
                                             p_guia2 integer, p_admin integer, p_guia3 integer, p_guia4 integer)
LANGUAGE plpgsql AS $$
DECLARE
    v_fila RECORD;
BEGIN
    -- HU-08, criterio 1: entra con su identificador y su contraseña; el rol sale de la
    -- cuenta encontrada, y la sesión dura 30 minutos.
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante');
    IF v_fila.id_cuenta <> p_visitante OR v_fila.rol <> 'rol_visitante' OR v_fila.id_sesion IS NULL
       OR v_fila.expira <> now() + interval '30 minutes' THEN
        RAISE EXCEPTION 'HU-08: la sesión del visitante no es la esperada: %', v_fila;
    END IF;
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('administrador', 'A-SES', 'clave-admin');
    IF v_fila.id_cuenta <> p_admin OR v_fila.rol <> 'rol_administrador' THEN
        RAISE EXCEPTION 'HU-08: la sesión del administrador no es la esperada';
    END IF;

    -- Criterio 3: la persona con dos roles entra con el rol de la cuenta que usa.
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('funcionario', 'X-SES', 'clave-funcionario');
    IF v_fila.id_cuenta <> p_funcionario OR v_fila.rol <> 'rol_funcionario' THEN
        RAISE EXCEPTION 'HU-08: la misma cédula no abrió la cuenta de funcionario';
    END IF;

    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('guia', 'RTN-SES', 'clave-licencia-2', 'LIC-2');
    IF v_fila.id_cuenta <> p_guia2 OR v_fila.rol <> 'rol_guia' THEN
        RAISE EXCEPTION 'HU-08: el guía no entró con la cuenta de su licencia';
    END IF;

    -- Criterio 2: rechazos, todos iguales.
    CALL pg_temp.rechaza('visitante', 'X-SES', 'otra', 'contraseña incorrecta');
    CALL pg_temp.rechaza('visitante', 'NO-EXISTE', 'clave-visitante', 'identificador inexistente');
    CALL pg_temp.rechaza('funcionario', 'X-SES', 'clave-visitante', 'contraseña de otra cuenta de la persona');
    CALL pg_temp.rechaza('administrador', 'X-SES', 'clave-visitante', 'tipo que no es de la cuenta');
    CALL pg_temp.rechaza('guia', 'RTN-SES', 'clave-licencia-2', 'licencia omitida');
    CALL pg_temp.rechaza('guia', 'RTN-SES', 'clave-licencia-2', 'licencia vacía', '');
    CALL pg_temp.rechaza('guia', 'RTN-SES', 'clave-licencia-2', 'contraseña de otra licencia', 'LIC-1');
    CALL pg_temp.rechaza('guia', 'RTN-DOBLE', 'clave-repetida', 'licencia ajena al RTN', 'LIC-2');
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('guia', 'RTN-DOBLE', 'clave-repetida', 'LIC-A');
    ASSERT v_fila.id_cuenta = p_guia3 AND v_fila.rol = 'rol_guia';
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('guia', 'RTN-DOBLE', 'clave-repetida', 'LIC-B');
    ASSERT v_fila.id_cuenta = p_guia4 AND v_fila.rol = 'rol_guia';
    CALL pg_temp.rechaza('superusuario', 'X-SES', 'clave-visitante', 'tipo desconocido');
    CALL pg_temp.rechaza('visitante', NULL, 'clave-visitante', 'identificador vacío');
END;
$$;

CREATE PROCEDURE pg_temp.test_sesiones(p_visitante integer)
LANGUAGE plpgsql AS $$
DECLARE
    v_a uuid;
    v_b uuid;
    v_fila RECORD;
BEGIN
    -- Cada inicio de sesión es una sesión independiente (cierre por dispositivo).
    SELECT id_sesion INTO STRICT v_a FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante');
    SELECT id_sesion INTO STRICT v_b FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante');
    IF v_a = v_b THEN
        RAISE EXCEPTION 'Dos inicios de sesión dieron el mismo identificador';
    END IF;
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_validar_sesion(v_a);
    IF v_fila.id_cuenta <> p_visitante OR v_fila.rol <> 'rol_visitante' THEN
        RAISE EXCEPTION 'La sesión vigente no se validó';
    END IF;

    -- Cerrar A no cierra B.
    CALL rutasvzla.sp_cerrar_sesion(v_a);
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(v_a)) THEN
        RAISE EXCEPTION 'La sesión cerrada sigue válida';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(v_b)) THEN
        RAISE EXCEPTION 'Cerrar una sesión cerró también la otra';
    END IF;
    -- Cerrar dos veces, o una sesión que no existe, no falla ni revela nada.
    CALL rutasvzla.sp_cerrar_sesion(v_a);
    CALL rutasvzla.sp_cerrar_sesion(gen_random_uuid());
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(gen_random_uuid())) THEN
        RAISE EXCEPTION 'Se validó una sesión inexistente';
    END IF;
END;
$$;

GRANT EXECUTE ON PROCEDURE pg_temp.rechaza(text, text, text, text, varchar),
                           pg_temp.test_iniciar_sesion(integer, integer, integer, integer, integer, integer, integer),
                           pg_temp.test_sesiones(integer) TO rol_autenticacion;

-- ------------------------------------------
-- Privilegios efectivos: solo rol_autenticacion ejecuta las tres rutinas, y nadie lee
-- la tabla de sesiones directamente.
DO $$
DECLARE
    v_rutina text;
    v_rol text;
BEGIN
    FOREACH v_rutina IN ARRAY ARRAY['rutasvzla.fn_iniciar_sesion(varchar, varchar, text, varchar)',
                                    'rutasvzla.fn_validar_sesion(uuid)',
                                    'rutasvzla.sp_cerrar_sesion(uuid)'] LOOP
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') <> (v_rol = 'rol_autenticacion') THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
    END LOOP;
    FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_administrador', 'rol_autenticacion'] LOOP
        IF has_table_privilege(v_rol, 'rutasvzla.sesion_web', 'SELECT, INSERT, UPDATE, DELETE') THEN
            RAISE EXCEPTION '% accede directamente a sesion_web', v_rol;
        END IF;
    END LOOP;
    -- Nunca se devuelve el hash de la contraseña.
    IF EXISTS (SELECT 1 FROM pg_proc p WHERE p.oid = 'rutasvzla.fn_iniciar_sesion(varchar, varchar, text, varchar)'::regprocedure
               AND 'contrasena' = ANY (p.proargnames)) THEN
        RAISE EXCEPTION 'fn_iniciar_sesion devuelve la contraseña';
    END IF;
END
$$;

-- ------------------------------------------
-- Ejecutar los casos como la aplicación.
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
CALL pg_temp.test_iniciar_sesion(:visitante_id, :funcionario_id, :guia1_id, :guia2_id, :admin_id, :guia3_id, :guia4_id);
CALL pg_temp.test_sesiones(:visitante_id);

-- rol_autenticacion no ejecuta rutinas de actor.
DO $$
BEGIN
    PERFORM rutasvzla.fn_visitante_actual();
    RAISE EXCEPTION 'rol_autenticacion ejecutó una rutina de actor';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

-- Una sesión vencida o de una cuenta que ya no es de ese actor deja de ser válida.
SELECT id_sesion AS vencida FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante') \gset
SELECT id_sesion AS huerfana FROM rutasvzla.fn_iniciar_sesion('funcionario', 'X-SES', 'clave-funcionario') \gset
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
UPDATE rutasvzla.sesion_web SET emitida = now() - interval '31 minutes', expira = now() - interval '1 minute' WHERE id_sesion = :'vencida';
DELETE FROM rutasvzla.cuenta_funcionario WHERE id_cuenta = :funcionario_id;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT set_config('rv.vencida', :'vencida', true), set_config('rv.huerfana', :'huerfana', true) \gset
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(current_setting('rv.vencida')::uuid)) THEN
        RAISE EXCEPTION 'Una sesión vencida sigue válida';
    END IF;
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(current_setting('rv.huerfana')::uuid)) THEN
        RAISE EXCEPTION 'Sigue válida la sesión de una cuenta que ya no es de ese actor';
    END IF;
END
$$;

\echo OK: inicio de sesión (HU-08) y sesiones por dispositivo
ROLLBACK;
