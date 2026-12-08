-- ============================================================
/**
 * @file database/tests/movilidad-servicios-y-transbordos-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Verifica las consultas de servicios cercanos y paradas de
 * transbordo de HU-04 y HU-05.
 *
 * @spec SDD-MR-06
 *
 * @test Verifica las consultas de servicios cercanos y paradas de
 * transbordo de HU-04 y HU-05.
 *
 * @scenario Prepara tres hitos y dos paradas alineados en el meridiano
 * -66, rutas fija, dinámica pública y privada, tres comercios con
 * distancias y elevaciones diferenciadas y tres incidencias sobre
 * tramos. Ejecuta dos procedimientos de ensayo como visitante.
 *
 * @expected Se comprueban el filtro de 500 m, distancias y tiempos
 * dentro de tolerancias, preferencia de transporte, orden de las
 * paradas, incidencias del tramo y de su vecino, disponibilidad y
 * visibilidad de rutas.
 *
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe tener autorización para
 * adoptar los logins técnicos y roles indicados.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security La preparación directa se realiza bajo rv_owner; las
 * operaciones protegidas se ejecutan con los roles de aplicación y el
 * contexto app.id_cuenta. Los cambios de SESSION AUTHORIZATION simulan
 * identidades SQL, no conexiones independientes.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note Las incidencias de ensayo carecen de las asociaciones de
 * autoría exigidas para una carga definitiva; se insertan después de
 * forzar las restricciones iniciales y se revierten sin confirmarlas.
 * El escenario depende de fechas fijas de diciembre de 2026 y no
 * constituye una prueba de todos los tiempos de ejecución. La
 * inspección de prosrc es textual.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md
 *
 * @see database/03_reglas/movilidad-servicios-y-transbordos.sql
 *
 * @see docs/development/security.md
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar una transacción de ensayo.
 *
 * @details Delimita los datos y ajustes de la prueba para revertirlos
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Incluir fixtures/cuentas-rutinas.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/cuentas-rutinas.sql

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
INSERT INTO estado VALUES ('Test MST');
INSERT INTO municipio VALUES ('Test MST', 'Municipio A');
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test MST', 'Municipio A', 'Parroquia A', 'H1', 'H2', 'H3');
END $$;
INSERT INTO ubicacion_geografica VALUES (10.000, -66.000, 0), (10.001, -66.000, 0), (10.002, -66.000, 0),
                                        (10.003, -66.000, 0), (10.004, -66.000, 0), (10.002, -66.001, 0),
                                        (10.100, -66.000, 0), (10.000, -66.000, 100)
    ON CONFLICT DO NOTHING;
UPDATE registra SET latitud = 10.000 + 0.002 * (substr(nombre_hito, 2)::INTEGER - 1), longitud = -66.000, elevacion = 0
WHERE nombre_estado = 'Test MST';

/**
 * @brief Vías: Calle S (tramos 1, 2 y 3; 1 y 2 conectados) y Calle
 * Cerrada.
 */
INSERT INTO via VALUES ('Test MST', 'Municipio A', 'Calle S', 'calle', 'asfalto', 'habilitada'),
                       ('Test MST', 'Municipio A', 'Calle Cerrada', 'calle', 'asfalto', 'habilitada');
INSERT INTO via_modo VALUES ('Test MST', 'Municipio A', 'Calle S', 'a pie'),
                            ('Test MST', 'Municipio A', 'Calle Cerrada', 'a pie');
INSERT INTO tramo VALUES ('Test MST', 'Municipio A', 'Calle S', 1, false, false),
                         ('Test MST', 'Municipio A', 'Calle S', 2, false, false),
                         ('Test MST', 'Municipio A', 'Calle S', 3, false, false),
                         ('Test MST', 'Municipio A', 'Calle Cerrada', 1, false, false);
INSERT INTO conecta VALUES ('Test MST', 'Municipio A', 'Calle S', 1, 'Test MST', 'Municipio A', 'Calle S', 2);
INSERT INTO horario VALUES ('lunes', '08:00', '12:00') ON CONFLICT DO NOTHING;
INSERT INTO parada_transporte VALUES ('P1-MST', 'Parada Uno', 'autobús', 1, 'media', 'activa', 10, 40),
                                     ('P2-MST', 'Parada Dos', 'autobús', 1, 'baja', 'en mantenimiento', 10, 40);
INSERT INTO se_localiza VALUES ('P1-MST', 10.001, -66.000, 0), ('P2-MST', 10.003, -66.000, 0);
INSERT INTO esta_en VALUES ('P1-MST', 'Test MST', 'Municipio A', 'Calle S', 1),
                           ('P2-MST', 'Test MST', 'Municipio A', 'Calle Cerrada', 1);
INSERT INTO funciona VALUES ('P1-MST', 'lunes', '08:00', '12:00'), ('P2-MST', 'lunes', '08:00', '12:00');

/**
 * @brief Rutas: una fija con la secuencia completa, una dinámica
 * pública en bicicleta y una privada de otro visitante.
 */
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_id \gset
INSERT INTO visitante VALUES ('V-OTRO', 'Otro', 'Visitante', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('V-OTRO', :otro_id);
INSERT INTO ruta_turistica VALUES ('Test MST', 'Municipio A', 'Ruta Fija', 60, '08:00', 'baja'),
                                  ('Test MST', 'Municipio A', 'Ruta Bici', NULL, NULL, NULL),
                                  ('Test MST', 'Municipio A', 'Ruta Privada', NULL, NULL, NULL);
INSERT INTO ruta_fija VALUES ('Test MST', 'Municipio A', 'Ruta Fija');
INSERT INTO ruta_dinamica VALUES ('Test MST', 'Municipio A', 'Ruta Bici', 'pública', 'bicicleta'),
                                 ('Test MST', 'Municipio A', 'Ruta Privada', 'privada', 'a pie');
INSERT INTO crea VALUES ('Test MST', 'Municipio A', 'Ruta Bici', 'V-OTRO'),
                        ('Test MST', 'Municipio A', 'Ruta Privada', 'V-OTRO');
INSERT INTO conforma VALUES
    ('Test MST', 'Municipio A', 'Ruta Fija', 'Test MST', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test MST', 'Municipio A', 'Ruta Fija', 'Test MST', 'Municipio A', 'Parroquia A', 'H2', 3),
    ('Test MST', 'Municipio A', 'Ruta Fija', 'Test MST', 'Municipio A', 'Parroquia A', 'H3', 5),
    ('Test MST', 'Municipio A', 'Ruta Bici', 'Test MST', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test MST', 'Municipio A', 'Ruta Bici', 'Test MST', 'Municipio A', 'Parroquia A', 'H2', 2),
    ('Test MST', 'Municipio A', 'Ruta Privada', 'Test MST', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test MST', 'Municipio A', 'Ruta Privada', 'Test MST', 'Municipio A', 'Parroquia A', 'H2', 2);
INSERT INTO usa VALUES ('P1-MST', 'Test MST', 'Municipio A', 'Ruta Fija', 2),
                       ('P2-MST', 'Test MST', 'Municipio A', 'Ruta Fija', 4);

/**
 * @brief Comercios: uno gastronómico a unos 109 m de H2, otro
 * gastronómico lejos (unos 11 km) y uno sanitario 100 m por encima de
 * H1 (solo cambia la elevación).
 */
DO $$
DECLARE
    v_cuenta INTEGER;
    v_comercio RECORD;
BEGIN
    FOR v_comercio IN SELECT * FROM (VALUES
            ('J-MST-1', 'Comedor Cercano', 'gastronómico', 10.002, -66.001, 0),
            ('J-MST-2', 'Comedor Lejano', 'gastronómico', 10.100, -66.000, 0),
            ('J-MST-3', 'Farmacia Alta', 'sanitario', 10.000, -66.000, 100)) AS c(rif, razon, categoria, lat, lon, ele) LOOP
        INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta INTO v_cuenta;
        INSERT INTO comercio VALUES (v_comercio.rif, v_comercio.razon, v_comercio.categoria, 20, 'PS-MST', '0102');
        INSERT INTO cuenta_comercio VALUES (v_comercio.rif, v_cuenta);
        INSERT INTO ubicado VALUES (v_comercio.rif, v_comercio.lat, v_comercio.lon, v_comercio.ele);
        INSERT INTO disponible VALUES (v_comercio.rif, 'lunes', '08:00', '12:00');
    END LOOP;
END $$;

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;

/**
 * @brief Después de registrar sus paradas, Calle Cerrada se cierra
 * (HU-05, criterio 3).
 */
UPDATE via SET estado_via = 'cierre total por mantenimiento'
WHERE nombre_estado = 'Test MST' AND nombre_via = 'Calle Cerrada';

/**
 * @brief Incidencias: preliminar en el tramo 1 de Calle S, activa en el
 * tramo 2 (conectado al 1) y activa en el tramo 3 (misma vía, no
 * conectado). Son datos de la prueba: sus reglas diferidas
 * (incidencias-gestion, Javier) no se confirman, porque todo se
 * revierte.
 */
INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
    VALUES ('2026-12-01 09:00', 'bajo', 'Bache sin verificar', 'preliminar', '2026-12-20')
    RETURNING numero_reporte AS inc_pre \gset
INSERT INTO afecta_tramo VALUES (:inc_pre, 'Test MST', 'Municipio A', 'Calle S', 1);
INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
    VALUES ('2026-12-01 10:00', 'medio', 'Árbol caído', 'activa', '2026-12-20')
    RETURNING numero_reporte AS inc_act \gset
INSERT INTO afecta_tramo VALUES (:inc_act, 'Test MST', 'Municipio A', 'Calle S', 2);
INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo, fecha_estimada_resolucion)
    VALUES ('2026-12-01 11:00', 'crítico', 'Hundimiento', 'activa', '2026-12-20')
    RETURNING numero_reporte AS inc_lejos \gset
INSERT INTO afecta_tramo VALUES (:inc_lejos, 'Test MST', 'Municipio A', 'Calle S', 3);

/**
 * @brief Comprobar proximidad y estimación de desplazamiento (HU-04).
 *
 * @scenario Compara el servicio cercano a H2 desde el inicio de la ruta
 * (330 a 334 m y 3,95 a 4,01 min a pie), y desde la posición actual
 * (108 a 111 m y 0,43 a 0,45 min en bicicleta). Comprueba 100 m de
 * diferencia vertical y el tiempo de 1,31 a 1,34 min en la ruta
 * dinámica.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected Se filtra el comercio lejano; la ficha incluye el tipo de
 * punto y horario. El modo omitido en ruta fija y la ruta privada ajena
 * se rechazan.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_visitante mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see fn_servicios_en_ruta, fn_paradas_transbordo
 */
CREATE PROCEDURE pg_temp.test_servicios()
LANGUAGE plpgsql AS $$
DECLARE
    v_servicio record;
BEGIN

    /**
     * @brief Criterios 1, 2, 4 y 5: desde el inicio, la secuencia hasta
     * H2 (unos 222,4 m) más H2 al comercio (unos 109,5 m); a pie, 5
     * km/h.
     */
    SELECT * INTO v_servicio FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Fija', 'gastronómico', 'a pie');
    IF v_servicio IS NULL OR v_servicio.rif_juridico <> 'J-MST-1' OR v_servicio.punto_cercano <> 'H2'
       OR v_servicio.distancia_m NOT BETWEEN 330 AND 334 OR v_servicio.tiempo_min NOT BETWEEN 3.95 AND 4.01 THEN
        RAISE EXCEPTION 'El servicio desde el inicio no coincide: %', v_servicio;
    END IF;

    /**
     * @brief V04 muestra además si el punto cercano es hito o parada y
     * el horario del comercio.
     */
    IF v_servicio.tipo_punto <> 'hito'
       OR v_servicio.horario <> '[{"dia": "lunes", "apertura": "08:00:00", "cierre": "12:00:00"}]'::jsonb THEN
        RAISE EXCEPTION 'El servicio no trae el tipo de punto ni el horario: %', v_servicio;
    END IF;

    /**
     * @brief Criterio 2: el comercio a unos 11 km no aparece.
     */
    IF (SELECT count(*) FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Fija', 'gastronómico', 'a pie')) <> 1 THEN
        RAISE EXCEPTION 'Apareció un comercio a más de 500 m de la ruta';
    END IF;

    /**
     * @brief Criterio 3: desde la posición actual, en línea recta; en
     * bicicleta, 15 km/h.
     */
    SELECT * INTO v_servicio
    FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Fija', 'gastronómico', 'bicicleta', 10.002, -66.000);
    IF v_servicio.distancia_m NOT BETWEEN 108 AND 111 OR v_servicio.tiempo_min NOT BETWEEN 0.43 AND 0.45 THEN
        RAISE EXCEPTION 'El servicio desde la posición actual no coincide: %', v_servicio;
    END IF;

    /**
     * @brief Criterio 6: la elevación cuenta: la farmacia está 100 m
     * por encima de H1.
     */
    SELECT * INTO v_servicio FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Fija', 'sanitario', 'a pie');
    IF v_servicio.punto_cercano <> 'H1' OR v_servicio.distancia_m NOT BETWEEN 99.9 AND 100.1 THEN
        RAISE EXCEPTION 'La distancia no considera la elevación: %', v_servicio;
    END IF;

    /**
     * @brief En una ruta dinámica, el modo es su preferencia de
     * transporte (bicicleta).
     */
    SELECT * INTO v_servicio FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Bici', 'gastronómico');
    IF v_servicio.tiempo_min NOT BETWEEN 1.31 AND 1.34 THEN
        RAISE EXCEPTION 'La ruta dinámica no usó su preferencia de transporte: %', v_servicio;
    END IF;

    /**
     * @brief En una ruta fija, el modo lo elige el visitante.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        PERFORM * FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Fija', 'gastronómico');
        RAISE EXCEPTION 'Se calculó un tiempo sin modo de transporte';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief Criterio 7: sin comercios de la tipología, la lista viene
     * vacía.
     */
    IF EXISTS (SELECT 1 FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Fija', 'alquiler de equipos', 'a pie')) THEN
        RAISE EXCEPTION 'Aparecieron comercios de una tipología que no hay';
    END IF;

    /**
     * @brief La ruta privada de otro visitante responde igual que una
     * que no existe.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected no_data_found.
     */
    BEGIN
        PERFORM * FROM fn_servicios_en_ruta('Test MST', 'Municipio A', 'Ruta Privada', 'gastronómico', 'a pie');
        RAISE EXCEPTION 'Se consultó la ruta privada de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar orden y disponibilidad de transbordos (HU-05).
 *
 * @scenario Compara P1-MST y P2-MST en orden. En P1 exige una
 * incidencia preliminar en su tramo y una activa en el tramo conectado;
 * excluye el tramo 3 no conectado. Compara el detalle JSONB y el cierre
 * total de la vía de P2.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected P1 está disponible según la prueba; P2 no lo está. Ruta
 * Bici no devuelve paradas y la ruta privada ajena produce
 * no_data_found.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_visitante mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see fn_servicios_en_ruta, fn_paradas_transbordo
 */
CREATE PROCEDURE pg_temp.test_transbordos()
LANGUAGE plpgsql AS $$
DECLARE
    v_parada record;
BEGIN

    /**
     * @brief Criterio 1: las paradas de la secuencia, en orden.
     */
    IF (SELECT array_agg(codigo_terminal ORDER BY orden) FROM fn_paradas_transbordo('Test MST', 'Municipio A', 'Ruta Fija'))
       <> ARRAY['P1-MST', 'P2-MST']::VARCHAR[] THEN
        RAISE EXCEPTION 'HU-05 no lista las paradas de la ruta en orden';
    END IF;

    /**
     * @brief Criterios 2 y 4: su tramo y el conectado; la incidencia
     * del tramo 3 no cuenta, aunque es de la misma vía. La preliminar
     * se cuenta aparte, como aviso.
     */
    SELECT * INTO v_parada FROM fn_paradas_transbordo('Test MST', 'Municipio A', 'Ruta Fija') WHERE codigo_terminal = 'P1-MST';
    IF v_parada.estado_parada <> 'activa' OR v_parada.incidencias_activas <> 1
       OR v_parada.incidencias_preliminares <> 1 OR NOT v_parada.disponible_transbordo THEN
        RAISE EXCEPTION 'La parada uno no muestra sus incidencias: %', v_parada;
    END IF;

    /**
     * @brief V04 muestra cada incidencia con su vía y su tramo, y si es
     * del tramo de la parada o de uno conectado, y cuántos tramos
     * conectados tiene la parada.
     */
    IF v_parada.tramos_conectados <> 1
       OR (SELECT array_agg(concat_ws('|', i->>'estado', i->>'severidad', i->>'narrativa', i->>'fecha_estimada',
                                      i->>'via', i->>'tramo', i->>'conectado')
                            ORDER BY (i->>'numero')::INTEGER)
           FROM jsonb_array_elements(v_parada.incidencias) i)
          <> ARRAY['preliminar|bajo|Bache sin verificar|2026-12-20|Calle S|1|false',
                   'activa|medio|Árbol caído|2026-12-20|Calle S|2|true'] THEN
        RAISE EXCEPTION 'La parada uno no detalla sus incidencias: %', v_parada;
    END IF;

    /**
     * @brief Criterio 3: en una vía con cierre total, no se ofrece para
     * transbordo.
     */
    SELECT * INTO v_parada FROM fn_paradas_transbordo('Test MST', 'Municipio A', 'Ruta Fija') WHERE codigo_terminal = 'P2-MST';
    IF v_parada.estado_parada <> 'en mantenimiento' OR v_parada.disponible_transbordo
       OR v_parada.estado_via <> 'cierre total por mantenimiento' THEN
        RAISE EXCEPTION 'La parada en una vía cerrada se ofreció para transbordo: %', v_parada;
    END IF;

    /**
     * @brief Una ruta sin paradas devuelve la lista vacía.
     */
    IF EXISTS (SELECT 1 FROM fn_paradas_transbordo('Test MST', 'Municipio A', 'Ruta Bici')) THEN
        RAISE EXCEPTION 'Una ruta sin paradas devolvió paradas';
    END IF;

    /**
     * @brief Caso negativo: Se consultó la ruta privada de otro
     * visitante.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        PERFORM * FROM fn_paradas_transbordo('Test MST', 'Municipio A', 'Ruta Privada');
        RAISE EXCEPTION 'Se consultó la ruta privada de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Caso: privilegios efectivos (contrato de seguridad, sección
 * 5).
 */
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina IN
        SELECT p.oid::regprocedure FROM pg_proc p
        WHERE p.pronamespace = 'rutasvzla'::regnamespace
          AND p.proname = ANY (ARRAY['fn_servicios_en_ruta', 'fn_paradas_transbordo']) LOOP
        v_total := v_total + 1;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') <> (v_rol = 'rol_visitante') THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
        IF (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina)
           NOT LIKE '%v_visitante := fn_visitante_actual();%' THEN
            RAISE EXCEPTION '% no comprueba la cuenta del visitante', v_rutina;
        END IF;
    END LOOP;
    IF v_total <> 2 THEN
        RAISE EXCEPTION 'Se esperaban 2 rutinas y hay %', v_total;
    END IF;
END
$$;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_servicios(), pg_temp.test_transbordos() TO rol_visitante;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'visit_id', true) \gset
CALL pg_temp.test_servicios();
CALL pg_temp.test_transbordos();

/**
 * @brief Con el rol de visitante, la cuenta de un administrador no es
 * un visitante.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
DO $$

/**
 * @brief Caso negativo: Una cuenta de administrador consultó como
 * visitante.
 *
 * @details El mensaje citado es el fallo del ensayo si la operación
 * indebida se admite; el subbloque revierte sus cambios al capturar el
 * error.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_paradas_transbordo('Test MST', 'Municipio A', 'Ruta Fija');
    RAISE EXCEPTION 'Una cuenta de administrador consultó como visitante';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;
RESET SESSION AUTHORIZATION;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: movilidad-servicios-y-transbordos (consultas de HU-04 y HU-05)'