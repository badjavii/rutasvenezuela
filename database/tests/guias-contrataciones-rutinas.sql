/**
 * @file database/tests/guias-contrataciones-rutinas.sql
 * @author Sebastián Armas
 * @brief Contratos de las rutinas de administración, adscripción y contratación de guías.
 * @spec SDD-MR-01
 * @test Contratos de las rutinas de administración, adscripción y contratación de guías.
 * @scenario Ejecuta los casos válidos y de rechazo descritos en los comentarios y aserciones
 * del archivo.
 * @expected Los casos de registro, consulta, modificación, eliminación y contratación
 * satisfacen las comprobaciones.
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 * @restriction RR-37, RR-40, RR-116, RR-117, RR-38, RR-41, RR-43, RR-118, RR-61
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- ==========================================
-- tests/guias-contrataciones-rutinas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Spec: specs/mobility-routes/guias-contrataciones/spec.md
-- Rutinas de HU-29.1 a HU-29.4 y HU-28 (administrador) y VA-3 (visitante), llamadas
-- como las llama la aplicación: app_rv con SET LOCAL ROLE y app.id_cuenta. La
-- identidad la resuelven fn_administrador_actual() y fn_visitante_actual()
-- (actores-identidades, Valeria). Todo se revierte al final.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- ------------------------------------------
-- Fixture: dos municipios, una ruta fija en cada uno y una ruta dinámica.
\ir fixtures/cuentas-rutinas.sql
\ir fixtures/hitos-prueba.sql

INSERT INTO estado VALUES ('Test GCR');
INSERT INTO municipio VALUES ('Test GCR', 'Municipio A'), ('Test GCR', 'Municipio B');
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test GCR', 'Municipio A', 'Parroquia A', 'Hito 1', 'Hito 2');
    PERFORM pg_temp.crear_hitos('Test GCR', 'Municipio B', 'Parroquia B', 'Hito 3', 'Hito 4');
END $$;
INSERT INTO ruta_turistica VALUES ('Test GCR', 'Municipio A', 'Ruta A', 120, '08:00', 'baja'),
                                  ('Test GCR', 'Municipio B', 'Ruta B', 60, '09:00', 'media'),
                                  ('Test GCR', 'Municipio A', 'Ruta Dinámica', NULL, NULL, NULL);
INSERT INTO ruta_fija VALUES ('Test GCR', 'Municipio A', 'Ruta A'), ('Test GCR', 'Municipio B', 'Ruta B');
INSERT INTO ruta_dinamica VALUES ('Test GCR', 'Municipio A', 'Ruta Dinámica', 'pública', 'a pie');
INSERT INTO crea VALUES ('Test GCR', 'Municipio A', 'Ruta Dinámica', 'V-RUT');
INSERT INTO conforma VALUES
    ('Test GCR', 'Municipio A', 'Ruta A', 'Test GCR', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
    ('Test GCR', 'Municipio A', 'Ruta A', 'Test GCR', 'Municipio A', 'Parroquia A', 'Hito 2', 2),
    ('Test GCR', 'Municipio B', 'Ruta B', 'Test GCR', 'Municipio B', 'Parroquia B', 'Hito 3', 1),
    ('Test GCR', 'Municipio B', 'Ruta B', 'Test GCR', 'Municipio B', 'Parroquia B', 'Hito 4', 2),
    ('Test GCR', 'Municipio A', 'Ruta Dinámica', 'Test GCR', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
    ('Test GCR', 'Municipio A', 'Ruta Dinámica', 'Test GCR', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

CREATE FUNCTION pg_temp.zona(p_municipio text) RETURNS jsonb
LANGUAGE sql AS $$ SELECT jsonb_build_object('estado', 'Test GCR', 'municipio', p_municipio) $$;
GRANT EXECUTE ON FUNCTION pg_temp.zona(text) TO rol_administrador;

-- ------------------------------------------
-- Caso: registrar, consultar y adscribir guías (HU-29.1, HU-29.2, HU-28; RR-37 a
-- RR-40, RR-116, RR-117)
CREATE PROCEDURE pg_temp.test_registrar_y_adscribir()
LANGUAGE plpgsql AS $$
DECLARE
    v_guia record;
BEGIN
    -- HU-29.1, criterios 1 a 3: identificador, datos, listas y contraseña.
    CALL sp_registrar_guia('RTN-G1', 'LIC-1', 'Guía de turismo', 5, 20.00, 'clave-del-guia-1',
                           ARRAY['español', 'inglés'], ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
    CALL sp_registrar_guia('RTN-G2', 'LIC-2', 'Baquiano', 10, 15.00, 'clave-del-guia-2',
                           ARRAY['español'], ARRAY['naturaleza', 'montaña'],
                           jsonb_build_array(pg_temp.zona('Municipio A'), pg_temp.zona('Municipio B')));

    -- HU-29.2, criterio 1: el listado.
    SELECT * INTO v_guia FROM fn_consultar_guias() WHERE rtn = 'RTN-G1';
    IF v_guia IS NULL OR v_guia.tarifa_horaria <> 20.00
       OR v_guia.idiomas <> ARRAY['español', 'inglés']::VARCHAR[] THEN
        RAISE EXCEPTION 'El guía no se lista con sus datos: %', v_guia;
    END IF;
    -- HU-29.2, criterio 2: todos sus datos.
    SELECT * INTO v_guia FROM fn_consultar_guia('RTN-G2', 'LIC-2');
    IF v_guia.acreditacion <> 'Baquiano' OR v_guia.anios_trayectoria <> 10
       OR v_guia.especialidades <> ARRAY['montaña', 'naturaleza']::VARCHAR[]
       OR jsonb_array_length(v_guia.zonas) <> 2 OR v_guia.rutas <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El detalle del guía no coincide: %', v_guia;
    END IF;

    -- HU-29.1, criterio 1: la combinación RTN y licencia repetida.
    BEGIN
        CALL sp_registrar_guia('RTN-G1', 'LIC-1', 'Otro', 1, 10.00, 'otra-clave', ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    -- RR-38: sin idiomas; RR-40: sin zonas; RR-116: tarifa no positiva.
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, 'clave-nueve', ARRAY[]::VARCHAR[],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía sin idiomas (RR-38)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, 'clave-nueve', ARRAY['español'],
                               ARRAY['historia'], '[]'::jsonb);
        RAISE EXCEPTION 'Se registró un guía sin zonas (RR-40)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 0, 'clave-nueve', ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía con tarifa cero (RR-116)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- Una zona que no existe.
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, 'clave-nueve', ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('No existe')));
        RAISE EXCEPTION 'Se registró un guía en una zona inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    -- Sin contraseña no hay cuenta (criterio 3).
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, NULL, ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía sin contraseña';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    -- HU-28, criterio 1: uno o más guías en una ruta fija. La ficha de la ruta con sus
    -- guías (criterio 4) es fn_consultar_ruta_fija, de rutas-gestion.
    CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A');
    CALL sp_adscribir_guia('RTN-G2', 'LIC-2', 'Test GCR', 'Municipio A', 'Ruta A');
    CALL sp_adscribir_guia('RTN-G2', 'LIC-2', 'Test GCR', 'Municipio B', 'Ruta B');
    IF (SELECT rutas -> 0 ->> 'nombre_ruta' FROM fn_consultar_guia('RTN-G1', 'LIC-1')) <> 'Ruta A' THEN
        RAISE EXCEPTION 'El detalle del guía no muestra su ruta';
    END IF;
    IF (SELECT jsonb_array_length(rutas) FROM fn_consultar_guia('RTN-G2', 'LIC-2')) <> 2 THEN
        RAISE EXCEPTION 'El detalle del guía no muestra sus rutas';
    END IF;
    -- RR-117: la ruta está fuera de las zonas del guía.
    BEGIN
        CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio B', 'Ruta B');
        RAISE EXCEPTION 'Se adscribió un guía fuera de sus zonas (RR-117)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- HU-28, criterio 2: solo guías registrados; y solo rutas fijas.
    BEGIN
        CALL sp_adscribir_guia('RTN-NO', 'LIC-NO', 'Test GCR', 'Municipio A', 'Ruta A');
        RAISE EXCEPTION 'Se adscribió un guía no registrado (HU-28, criterio 2)';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta Dinámica');
        RAISE EXCEPTION 'Se adscribió un guía a una ruta dinámica';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A');
        RAISE EXCEPTION 'Se adscribió dos veces el mismo guía';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: contratar un guía (VA-3; RR-41 a RR-43, RR-118)
CREATE PROCEDURE pg_temp.test_contratar()
LANGUAGE plpgsql AS $$
DECLARE
    v_guia record;
    v_nro INTEGER;
BEGIN
    -- Criterio 1: los guías de la ruta fija con idiomas, especialidades y tarifa.
    SELECT * INTO v_guia FROM fn_consultar_guias_ruta('Test GCR', 'Municipio A', 'Ruta A') WHERE rtn = 'RTN-G1';
    IF v_guia IS NULL OR v_guia.tarifa_horaria <> 20.00 OR v_guia.idiomas <> ARRAY['español', 'inglés']::VARCHAR[]
       OR v_guia.especialidades <> ARRAY['historia']::VARCHAR[] THEN
        RAISE EXCEPTION 'El visitante no ve los guías de la ruta: %', v_guia;
    END IF;
    IF (SELECT count(*) FROM fn_consultar_guias_ruta('Test GCR', 'Municipio B', 'Ruta B')) <> 1 THEN
        RAISE EXCEPTION 'La ruta B debería tener solo un guía';
    END IF;
    BEGIN
        PERFORM * FROM fn_consultar_guias_ruta('Test GCR', 'Municipio A', 'Ruta Dinámica');
        RAISE EXCEPTION 'Se consultaron guías de una ruta dinámica';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    -- Criterio 3: queda registrada con el visitante, el guía, la ruta y la fecha.
    CALL sp_contratar_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A', '2026-12-20', v_nro);
    IF v_nro IS NULL THEN
        RAISE EXCEPTION 'La contratación no devolvió su número';
    END IF;
    -- Criterio 2 (RR-118): solo guías adscritos a esa ruta.
    BEGIN
        CALL sp_contratar_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio B', 'Ruta B', '2026-12-20', v_nro);
        RAISE EXCEPTION 'Se contrató un guía que no está adscrito a la ruta (RR-118)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    -- Solo rutas fijas (RR-43).
    BEGIN
        CALL sp_contratar_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta Dinámica', '2026-12-20', v_nro);
        RAISE EXCEPTION 'Se contrató un guía para una ruta dinámica (RR-43)';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: modificar y eliminar guías, y quitar adscripciones (HU-29.3, HU-29.4, HU-28)
CREATE PROCEDURE pg_temp.test_modificar_y_eliminar()
LANGUAGE plpgsql AS $$
DECLARE
    v_guia record;
BEGIN
    -- HU-29.3, criterio 1: cualquier dato, incluso el identificador.
    CALL sp_modificar_guia('RTN-G2', 'LIC-2', 'RTN-G2B', 'LIC-2B', 'Baquiano comunitario', 11, 18.50, NULL,
                           ARRAY['español', 'portugués'], ARRAY['montaña'],
                           jsonb_build_array(pg_temp.zona('Municipio A'), pg_temp.zona('Municipio B')));
    SELECT * INTO v_guia FROM fn_consultar_guia('RTN-G2B', 'LIC-2B');
    IF v_guia.tarifa_horaria <> 18.50 OR v_guia.idiomas <> ARRAY['español', 'portugués']::VARCHAR[]
       OR jsonb_array_length(v_guia.rutas) <> 2 THEN
        RAISE EXCEPTION 'El guía no quedó modificado o perdió sus rutas: %', v_guia;
    END IF;
    -- HU-29.3, criterio 2: la combinación de otro guía.
    BEGIN
        CALL sp_modificar_guia('RTN-G2B', 'LIC-2B', 'RTN-G1', 'LIC-1', 'Baquiano', 11, 18.50, NULL,
                               ARRAY['español'], ARRAY['montaña'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se cambió el identificador por el de otro guía (HU-29.3, criterio 2)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    -- RR-117: quitar la zona de una ruta adscrita.
    BEGIN
        CALL sp_modificar_guia('RTN-G2B', 'LIC-2B', 'RTN-G2B', 'LIC-2B', 'Baquiano', 11, 18.50, NULL,
                               ARRAY['español'], ARRAY['montaña'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se quitó la zona de una ruta adscrita (RR-117)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL sp_modificar_guia('RTN-NO', 'LIC-NO', 'RTN-NO', 'LIC-NO', 'Guía', 1, 10.00, NULL,
                               ARRAY['español'], ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se modificó un guía que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    -- HU-29.4, criterio 2: adscrito a rutas, no se elimina.
    BEGIN
        CALL sp_eliminar_guia('RTN-G2B', 'LIC-2B');
        RAISE EXCEPTION 'Se eliminó un guía adscrito a rutas (HU-29.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%rutas%' THEN
            RAISE EXCEPTION 'El mensaje no dice que el guía tiene rutas: %', SQLERRM;
        END IF;
    END;
    -- HU-28, criterio 3: quitar la adscripción; HU-29.4, criterio 1: entonces se elimina.
    CALL sp_quitar_adscripcion('RTN-G2B', 'LIC-2B', 'Test GCR', 'Municipio A', 'Ruta A');
    CALL sp_quitar_adscripcion('RTN-G2B', 'LIC-2B', 'Test GCR', 'Municipio B', 'Ruta B');
    BEGIN
        CALL sp_quitar_adscripcion('RTN-G2B', 'LIC-2B', 'Test GCR', 'Municipio B', 'Ruta B');
        RAISE EXCEPTION 'Se quitó una adscripción que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    CALL sp_eliminar_guia('RTN-G2B', 'LIC-2B');
    IF EXISTS (SELECT 1 FROM fn_consultar_guias() WHERE rtn = 'RTN-G2B') THEN
        RAISE EXCEPTION 'El guía no se eliminó';
    END IF;

    -- V18: la zona por municipio y la actividad que impide eliminarlo (HU-29.2 y HU-29.4).
    SELECT * INTO v_guia FROM fn_consultar_guias() WHERE rtn = 'RTN-G1';
    IF v_guia.municipios IS DISTINCT FROM jsonb_build_array(pg_temp.zona('Municipio A')) OR v_guia.rutas <> 1
       OR v_guia.contrataciones < 1 OR v_guia.experiencias <> 0 THEN
        RAISE EXCEPTION 'V18 no lista la zona y la actividad del guía: %', v_guia;
    END IF;
    -- HU-29.4, criterio 2: con contrataciones tampoco, aunque ya no esté adscrito.
    CALL sp_quitar_adscripcion('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A');
    BEGIN
        CALL sp_eliminar_guia('RTN-G1', 'LIC-1');
        RAISE EXCEPTION 'Se eliminó un guía con contrataciones (HU-29.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%contrataciones%' THEN
            RAISE EXCEPTION 'El mensaje no dice que el guía tiene contrataciones: %', SQLERRM;
        END IF;
    END;
    BEGIN
        CALL sp_eliminar_guia('RTN-NO', 'LIC-NO');
        RAISE EXCEPTION 'Se eliminó un guía que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

-- ------------------------------------------
-- Caso: privilegios efectivos (contrato de seguridad, sección 5). Cada rutina la
-- ejecuta solo su rol y comprueba la cuenta con la función de identidad de ese rol.
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_propio TEXT;
    v_identidad TEXT;
    v_fuente TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina, v_propio IN
        SELECT p.oid::regprocedure,
               CASE WHEN p.proname IN ('fn_consultar_guias_ruta', 'sp_contratar_guia') THEN 'rol_visitante'
                    ELSE 'rol_administrador' END
        FROM pg_proc p
        WHERE p.pronamespace = 'rutasvzla'::regnamespace
          AND p.proname = ANY (ARRAY['sp_registrar_guia', 'fn_consultar_guias', 'fn_consultar_guia',
                                     'sp_modificar_guia', 'sp_eliminar_guia', 'sp_adscribir_guia',
                                     'sp_quitar_adscripcion',
                                     'fn_consultar_guias_ruta', 'sp_contratar_guia']) LOOP
        v_total := v_total + 1;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') <> (v_rol = v_propio) THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
        v_identidad := CASE v_propio WHEN 'rol_administrador' THEN 'fn_administrador_actual'
                                     ELSE 'fn_visitante_actual' END;
        SELECT p.prosrc INTO v_fuente FROM pg_proc p WHERE p.oid = v_rutina;
        IF v_fuente NOT LIKE '%PERFORM ' || v_identidad || '();%'
           AND v_fuente NOT LIKE '%v_visitante := ' || v_identidad || '();%' THEN
            RAISE EXCEPTION '% no comprueba la cuenta de su actor', v_rutina;
        END IF;
    END LOOP;
    IF v_total <> 9 THEN
        RAISE EXCEPTION 'Se esperaban 9 rutinas y hay %', v_total;
    END IF;
END
$$;

-- ------------------------------------------
-- Ejecutar los casos como la aplicación.
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_y_adscribir(), pg_temp.test_modificar_y_eliminar()
    TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_contratar() TO rol_visitante;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL pg_temp.test_registrar_y_adscribir();

RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visit_id', true) \gset
CALL pg_temp.test_contratar();
-- La contratación se confirma antes de quitar la adscripción, como en la aplicación:
-- RR-118 se verifica al contratar, no después (sección 8).
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL pg_temp.test_modificar_y_eliminar();

-- Con el rol de visitante, la cuenta de un administrador no es un visitante.
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    PERFORM * FROM fn_consultar_guias_ruta('Test GCR', 'Municipio A', 'Ruta A');
    RAISE EXCEPTION 'Una cuenta de administrador consultó como visitante';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;
-- Al confirmar, las reglas diferidas siguen cumpliéndose.
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;

-- La contraseña se guarda con bcrypt, nunca en claro (HU-29.1, criterio 3), y la
-- contratación quedó con el visitante, el guía, la ruta y la fecha (VA-3, criterio 3).
SET LOCAL ROLE rv_owner;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cuenta c JOIN cuenta_guia g ON g.id_cuenta = c.id_cuenta
                   WHERE g.rtn = 'RTN-G1' AND c.contrasena LIKE '$2%'
                     AND c.contrasena = extensions.crypt('clave-del-guia-1', c.contrasena)) THEN
        RAISE EXCEPTION 'La contraseña del guía no se guardó con bcrypt';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM contratacion x
                   JOIN contrata_visitante v ON v.nro_contratacion = x.nro_contratacion
                   JOIN contrata_guia g ON g.nro_contratacion = x.nro_contratacion
                   JOIN contrata_ruta r ON r.nro_contratacion = x.nro_contratacion
                   WHERE v.cedula_pasaporte = 'V-RUT' AND g.rtn = 'RTN-G1' AND r.nombre_ruta = 'Ruta A'
                     AND x.fecha_contratacion = '2026-12-20') THEN
        RAISE EXCEPTION 'La contratación no quedó registrada completa';
    END IF;
    -- Eliminar un guía elimina también su cuenta (sección 8, RR-61).
    IF EXISTS (SELECT 1 FROM cuenta_guia WHERE rtn LIKE 'RTN-G2%') THEN
        RAISE EXCEPTION 'Quedó la cuenta del guía eliminado';
    END IF;
END
$$;

-- ------------------------------------------
-- V18: las credenciales que el guía validó (valida, de Valeria) cuentan en su actividad
-- y también impiden eliminarlo (HU-29.4, criterio 2).
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL sp_registrar_guia('RTN-G3', 'LIC-3', 'Intérprete', 2, 18.00, 'clave-del-guia-3',
                       ARRAY['español'], ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
INSERT INTO credencial_digital VALUES ('CRED-GCR-1', '2026-12-20 10:00', 10.00, 1, 'canjeado'),
                                      ('CRED-GCR-2', '2026-12-20 11:00', 10.00, 2, 'canjeado');
INSERT INTO valida SELECT 'CRED-GCR-1', id_cuenta FROM cuenta_guia WHERE rtn = 'RTN-G3';
INSERT INTO valida SELECT 'CRED-GCR-2', id_cuenta FROM cuenta_guia WHERE rtn = 'RTN-G1';
RESET ROLE;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
DO $$
BEGIN
    IF (SELECT array_agg(rtn || '/' || validaciones ORDER BY rtn) FROM fn_consultar_guias() WHERE rtn IN ('RTN-G1', 'RTN-G3'))
       IS DISTINCT FROM ARRAY['RTN-G1/1', 'RTN-G3/1'] THEN
        RAISE EXCEPTION 'V18 no cuenta las credenciales que validó cada guía';
    END IF;
    BEGIN
        CALL sp_eliminar_guia('RTN-G3', 'LIC-3');
        RAISE EXCEPTION 'Se eliminó un guía con credenciales validadas (HU-29.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%credenciales validadas%' THEN
            RAISE EXCEPTION 'El mensaje no dice que el guía validó credenciales: %', SQLERRM;
        END IF;
    END;
END
$$;
RESET SESSION AUTHORIZATION;
ROLLBACK;
\echo 'OK: guias-contrataciones (rutinas de HU-28, HU-29 y VA-3)'
