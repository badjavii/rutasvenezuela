-- ============================================================
/**
 * @file database/tests/rutas-tiempos-y-desvios-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Comprueba los tiempos reales de una ruta y los desvíos por
 * incidencias (VA-1 y VA-2).
 *
 * @spec SDD-MR-08
 *
 * @test Comprueba los tiempos reales de una ruta y los desvíos por
 * incidencias (VA-1 y VA-2).
 *
 * @scenario Prepara una red de nueve tramos, cuatro rutas, un guía
 * adscrito y seis recorridos: dos completados, tres abandonados y uno
 * en curso. Construye siete incidencias para distinguir avisos y
 * bloqueos, y consulta con visitante y guía.
 *
 * @expected VA-1 devuelve porcentajes de paso 100, 60 y 40, promedios
 * de 30 y 27.5 minutos y los recuentos y filtros comprobados. VA-2
 * distingue alternativas según modo, conexión y estado de vía e
 * incidencia.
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
 * @note Los registros de incidencia no tienen todos sus vínculos
 * obligatorios; después de insertarlos no se fuerzan sus restricciones
 * diferidas. El ensayo comprueba alternativas de tramos conectados, no
 * una ruta de desvío completa ni navegación real.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/rutas-tiempos-y-desvios/spec.md
 *
 * @see database/03_reglas/rutas-tiempos-y-desvios.sql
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
INSERT INTO estado VALUES ('Test RTD');
INSERT INTO municipio VALUES ('Test RTD', 'Municipio A');
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test RTD', 'Municipio A', 'Parroquia A', 'H1', 'H2', 'H3');
END $$;
INSERT INTO via VALUES ('Test RTD', 'Municipio A', 'Calle R', 'calle', 'asfalto', 'habilitada'),
                       ('Test RTD', 'Municipio A', 'Calle P', 'calle', 'asfalto', 'habilitada'),
                       ('Test RTD', 'Municipio A', 'Calle Alterna', 'calle', 'asfalto', 'habilitada'),
                       ('Test RTD', 'Municipio A', 'Calle Aviso', 'calle', 'asfalto', 'habilitada'),
                       ('Test RTD', 'Municipio A', 'Calle Cerrada', 'calle', 'asfalto', 'habilitada'),
                       ('Test RTD', 'Municipio A', 'Calle Bloqueada', 'calle', 'asfalto', 'habilitada'),
                       ('Test RTD', 'Municipio A', 'Calle Auto', 'calle', 'asfalto', 'habilitada');
INSERT INTO via_modo VALUES ('Test RTD', 'Municipio A', 'Calle R', 'a pie'),
                            ('Test RTD', 'Municipio A', 'Calle R', 'bicicleta'),
                            ('Test RTD', 'Municipio A', 'Calle P', 'a pie'),
                            ('Test RTD', 'Municipio A', 'Calle Alterna', 'a pie'),
                            ('Test RTD', 'Municipio A', 'Calle Alterna', 'bicicleta'),
                            ('Test RTD', 'Municipio A', 'Calle Aviso', 'a pie'),
                            ('Test RTD', 'Municipio A', 'Calle Cerrada', 'a pie'),
                            ('Test RTD', 'Municipio A', 'Calle Bloqueada', 'a pie'),
                            ('Test RTD', 'Municipio A', 'Calle Auto', 'vehículo adaptado');
INSERT INTO tramo VALUES ('Test RTD', 'Municipio A', 'Calle R', 1, false, false),
                         ('Test RTD', 'Municipio A', 'Calle R', 2, false, false),
                         ('Test RTD', 'Municipio A', 'Calle R', 3, false, false),
                         ('Test RTD', 'Municipio A', 'Calle P', 1, false, false),
                         ('Test RTD', 'Municipio A', 'Calle Alterna', 1, false, false),
                         ('Test RTD', 'Municipio A', 'Calle Aviso', 1, false, false),
                         ('Test RTD', 'Municipio A', 'Calle Cerrada', 1, false, false),
                         ('Test RTD', 'Municipio A', 'Calle Bloqueada', 1, false, false),
                         ('Test RTD', 'Municipio A', 'Calle Auto', 1, false, false);
INSERT INTO conecta VALUES
    ('Test RTD', 'Municipio A', 'Calle R', 2, 'Test RTD', 'Municipio A', 'Calle Alterna', 1),
    ('Test RTD', 'Municipio A', 'Calle R', 2, 'Test RTD', 'Municipio A', 'Calle Aviso', 1),
    ('Test RTD', 'Municipio A', 'Calle R', 2, 'Test RTD', 'Municipio A', 'Calle Cerrada', 1),
    ('Test RTD', 'Municipio A', 'Calle R', 2, 'Test RTD', 'Municipio A', 'Calle Bloqueada', 1),
    ('Test RTD', 'Municipio A', 'Calle Auto', 1, 'Test RTD', 'Municipio A', 'Calle R', 2),
    ('Test RTD', 'Municipio A', 'Calle R', 3, 'Test RTD', 'Municipio A', 'Calle Bloqueada', 1);
INSERT INTO se_ubica_en VALUES
    ('Test RTD', 'Municipio A', 'Parroquia A', 'H1', 'Test RTD', 'Municipio A', 'Calle R', 1),
    ('Test RTD', 'Municipio A', 'Parroquia A', 'H2', 'Test RTD', 'Municipio A', 'Calle R', 2),
    ('Test RTD', 'Municipio A', 'Parroquia A', 'H3', 'Test RTD', 'Municipio A', 'Calle R', 3);
INSERT INTO horario VALUES ('lunes', '08:00', '12:00') ON CONFLICT DO NOTHING;
INSERT INTO parada_transporte VALUES ('P1-RTD', 'Parada Uno', 'autobús', 1, 'media', 'activa', 10, 40);
INSERT INTO se_localiza VALUES ('P1-RTD', 0, 0, 0);
INSERT INTO esta_en VALUES ('P1-RTD', 'Test RTD', 'Municipio A', 'Calle P', 1);
INSERT INTO funciona VALUES ('P1-RTD', 'lunes', '08:00', '12:00');

/**
 * @brief Rutas: una fija con la parada entre H1 y H2, otra fija sin el
 * guía, una dinámica pública en bicicleta y una privada de otro
 * visitante.
 */
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_id \gset
INSERT INTO visitante VALUES ('V-OTRO', 'Otro', 'Visitante', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('V-OTRO', :otro_id);
INSERT INTO ruta_turistica VALUES ('Test RTD', 'Municipio A', 'Ruta Fija', 90, '08:00', 'baja'),
                                  ('Test RTD', 'Municipio A', 'Ruta Otra', 30, '08:00', 'baja'),
                                  ('Test RTD', 'Municipio A', 'Ruta Bici', NULL, NULL, NULL),
                                  ('Test RTD', 'Municipio A', 'Ruta Privada', NULL, NULL, NULL);
INSERT INTO ruta_fija VALUES ('Test RTD', 'Municipio A', 'Ruta Fija'), ('Test RTD', 'Municipio A', 'Ruta Otra');
INSERT INTO ruta_dinamica VALUES ('Test RTD', 'Municipio A', 'Ruta Bici', 'pública', 'bicicleta'),
                                 ('Test RTD', 'Municipio A', 'Ruta Privada', 'privada', 'a pie');
INSERT INTO crea VALUES ('Test RTD', 'Municipio A', 'Ruta Bici', 'V-OTRO'),
                        ('Test RTD', 'Municipio A', 'Ruta Privada', 'V-OTRO');
INSERT INTO conforma VALUES
    ('Test RTD', 'Municipio A', 'Ruta Fija', 'Test RTD', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RTD', 'Municipio A', 'Ruta Fija', 'Test RTD', 'Municipio A', 'Parroquia A', 'H2', 3),
    ('Test RTD', 'Municipio A', 'Ruta Fija', 'Test RTD', 'Municipio A', 'Parroquia A', 'H3', 4),
    ('Test RTD', 'Municipio A', 'Ruta Otra', 'Test RTD', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RTD', 'Municipio A', 'Ruta Otra', 'Test RTD', 'Municipio A', 'Parroquia A', 'H3', 2),
    ('Test RTD', 'Municipio A', 'Ruta Bici', 'Test RTD', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RTD', 'Municipio A', 'Ruta Bici', 'Test RTD', 'Municipio A', 'Parroquia A', 'H2', 2),
    ('Test RTD', 'Municipio A', 'Ruta Privada', 'Test RTD', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RTD', 'Municipio A', 'Ruta Privada', 'Test RTD', 'Municipio A', 'Parroquia A', 'H2', 2);
INSERT INTO usa VALUES ('P1-RTD', 'Test RTD', 'Municipio A', 'Ruta Fija', 2);

/**
 * @brief Guía adscrito solo a Ruta Fija.
 */
INSERT INTO guia (rtn, codigo_licencia, acreditacion, anios_trayectoria, tarifa_horaria)
    VALUES ('RTN-RTD', 'LIC-RTD', 'Guía de prueba', 3, 10);
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS guia_id \gset
INSERT INTO cuenta_guia VALUES ('RTN-RTD', 'LIC-RTD', :guia_id);
INSERT INTO guia_idioma VALUES ('RTN-RTD', 'LIC-RTD', 'español');
INSERT INTO guia_especialidad VALUES ('RTN-RTD', 'LIC-RTD', 'historia');
INSERT INTO trabaja VALUES ('RTN-RTD', 'LIC-RTD', 'Test RTD', 'Municipio A');
INSERT INTO sirve VALUES ('RTN-RTD', 'LIC-RTD', 'Test RTD', 'Municipio A', 'Ruta Fija');

/**
 * @brief Recorridos de Ruta Fija (VA-1). En noviembre: A y B
 * completados, C abandonado después de H2. En diciembre: D y E
 * abandonados después de H1, y F, que sigue en curso: no cuenta, porque
 * VA-1 mide solo recorridos terminados (sección 8). H1 → H2: A 20 min,
 * B 40 min, C 30 min (promedio 30). H2 → H3: A 30, B 25 (27,5).
 */
DO $$
DECLARE
    v_rec RECORD;
    v_id INTEGER;
    v_paso TEXT;
    v_n INTEGER;
BEGIN
    FOR v_rec IN SELECT * FROM (VALUES
            ('V-RUT', '2026-11-10 08:00', '2026-11-10 09:00', 'completado', ARRAY['08:00', '08:20', '08:50']),
            ('V-RUT', '2026-11-12 08:00', '2026-11-12 09:30', 'completado', ARRAY['08:05', '08:45', '09:10']),
            ('V-OTRO', '2026-11-15 10:00', '2026-11-15 11:00', 'abandonado', ARRAY['10:10', '10:40']),
            ('V-OTRO', '2026-12-02 10:00', '2026-12-02 10:30', 'abandonado', ARRAY['10:05']),
            ('V-OTRO', '2026-12-03 10:00', '2026-12-03 10:30', 'abandonado', ARRAY['10:10']),
            ('V-RUT', '2026-12-04 10:00', NULL, NULL, ARRAY['10:05'])
        ) AS r(visitante, inicio, fin, estado, pasos) LOOP
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES (v_rec.inicio::TIMESTAMP, v_rec.fin::TIMESTAMP, v_rec.estado) RETURNING id_recorrido INTO v_id;
        INSERT INTO realiza VALUES (v_id, v_rec.visitante);
        INSERT INTO sobre VALUES (v_id, 'Test RTD', 'Municipio A', 'Ruta Fija');
        v_n := 0;
        FOREACH v_paso IN ARRAY v_rec.pasos LOOP
            v_n := v_n + 1;
            INSERT INTO transita VALUES (v_id, 'Test RTD', 'Municipio A', 'Parroquia A', 'H' || v_n,
                                         (v_rec.inicio::DATE || ' ' || v_paso)::TIMESTAMP);
        END LOOP;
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
 * @brief Después de registrar sus tramos, Calle Cerrada se cierra
 * (sección 8).
 */
UPDATE via SET estado_via = 'cierre total por mantenimiento'
WHERE nombre_estado = 'Test RTD' AND nombre_via = 'Calle Cerrada';

/**
 * @brief Incidencias. Son datos de la prueba: sus reglas diferidas
 * (incidencias-gestion, Javier) no se confirman, porque todo se
 * revierte.
 */
DO $$
DECLARE
    v_inc RECORD;
    v_numero INTEGER;
BEGIN
    FOR v_inc IN SELECT * FROM (VALUES
            ('preliminar', 'Calle R', 1), ('activa', 'Calle R', 2), ('activa', 'Calle R', 3),
            ('activa', 'Calle P', 1), ('activa', 'Calle Bloqueada', 1), ('preliminar', 'Calle Aviso', 1),
            ('resuelta', 'Calle Alterna', 1)) AS i(estado, via, tramo) LOOP
        INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo,
                                fecha_estimada_resolucion, fecha_cierre)
            VALUES ('2026-12-01 09:00', 'medio', 'Incidencia de prueba', v_inc.estado, '2026-12-20',
                    CASE WHEN v_inc.estado = 'resuelta' THEN DATE '2026-12-02' END)
            RETURNING numero_reporte INTO v_numero;
        INSERT INTO afecta_tramo VALUES (v_numero, 'Test RTD', 'Municipio A', v_inc.via, v_inc.tramo);
    END LOOP;
END $$;

/**
 * @brief Comprobar los indicadores de tiempos reales (VA-1).
 *
 * @scenario Contrasta porcentajes por hito, abandono, tiempos entre
 * hitos consecutivos y filtros temporales.
 *
 * @expected Cinco recorridos terminados, porcentajes 100/60/40,
 * promedios 30 y 27.5 minutos; el primero no tiene tiempo desde un hito
 * anterior.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_tiempos()
LANGUAGE plpgsql AS $$
DECLARE
    v_fila record;
BEGIN

    /**
     * @brief Criterio 1: la secuencia de hitos con el porcentaje de
     * recorridos que pasó por cada uno.
     */
    IF (SELECT array_agg(nombre_hito || ':' || porcentaje_paso ORDER BY orden)
        FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija'))
       <> ARRAY['H1:100.00', 'H2:60.00', 'H3:40.00'] THEN
        RAISE EXCEPTION 'VA-1 no da el porcentaje por hito: %',
            (SELECT array_agg(f ORDER BY f.orden) FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija') f);
    END IF;

    /**
     * @brief Criterio 2: dos recorridos se abandonan después de H1 y
     * uno después de H2.
     */
    IF (SELECT array_agg(nombre_hito::TEXT) FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija') WHERE hito_abandono)
       <> ARRAY['H1'] THEN
        RAISE EXCEPTION 'VA-1 no marca el hito de abandono';
    END IF;

    /**
     * @brief Criterio 3: tiempo promedio entre hitos consecutivos, en
     * minutos.
     */
    SELECT * INTO v_fila FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija') WHERE nombre_hito = 'H2';
    IF v_fila.minutos_desde_anterior <> 30 OR v_fila.total_recorridos <> 5 OR v_fila.abandonos <> 1 THEN
        RAISE EXCEPTION 'VA-1 no da el tiempo de H1 a H2: %', v_fila;
    END IF;

    /**
     * @brief V04 resume cuántos de los recorridos terminados se
     * completaron y cuántos se abandonaron.
     */
    IF v_fila.completados <> 2 OR v_fila.abandonados <> 3 THEN
        RAISE EXCEPTION 'VA-1 no resume completados y abandonados: %', v_fila;
    END IF;
    SELECT * INTO v_fila FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija') WHERE nombre_hito = 'H3';
    IF v_fila.minutos_desde_anterior <> 27.5 THEN
        RAISE EXCEPTION 'VA-1 no da el tiempo de H2 a H3: %', v_fila;
    END IF;
    IF (SELECT minutos_desde_anterior FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija') WHERE orden = 1) IS NOT NULL THEN
        RAISE EXCEPTION 'El primer hito no tiene hito anterior';
    END IF;

    /**
     * @brief Criterio 4: en noviembre solo cuentan A, B y C; el
     * abandono pasa a H2.
     */
    IF (SELECT array_agg(nombre_hito || ':' || porcentaje_paso || ':' || hito_abandono ORDER BY orden)
        FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija', '2026-11-01', '2026-11-30'))
       <> ARRAY['H1:100.00:false', 'H2:100.00:true', 'H3:66.67:false'] THEN
        RAISE EXCEPTION 'VA-1 no filtra por rango de fechas';
    END IF;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se aceptó un rango de fechas invertido. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        PERFORM * FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija', '2026-12-01', '2026-11-01');
        RAISE EXCEPTION 'Se aceptó un rango de fechas invertido';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief Criterio 5: sin recorridos terminados en el rango, o en la
     * ruta, la lista viene vacía. El 04/12 solo hay un recorrido en
     * curso.
     */
    IF EXISTS (SELECT 1 FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija', '2027-01-01', NULL))
       OR EXISTS (SELECT 1 FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija', '2026-12-04', '2026-12-04'))
       OR EXISTS (SELECT 1 FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Bici')) THEN
        RAISE EXCEPTION 'VA-1 devolvió datos sin recorridos';
    END IF;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se consultó la ruta privada de otro visitante. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected no_data_found.
     */
    BEGIN
        PERFORM * FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Privada');
        RAISE EXCEPTION 'Se consultó la ruta privada de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar alternativas y avisos de una ruta fija (VA-2).
 *
 * @param p_rol Etiqueta del rol efectivo usada para comprobar el acceso
 * a una ruta sin adscripción y emitir diagnósticos (TEXT); no cambia el
 * rol.
 *
 * @scenario Consulta con modo a pie y vehículo adaptado, verifica
 * avisos, alternativas y causas de exclusión de tramos conectados.
 *
 * @expected Los resultados coinciden con el grafo preparado y se
 * rechaza la omisión de modo en ruta fija.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_desvios(p_rol TEXT)
LANGUAGE plpgsql AS $$
BEGIN

    /**
     * @brief Criterios 1 a 3, a pie: aviso en R 1 (preliminar), desvíos
     * de R 2 por Alterna y Aviso (no por Cerrada, Bloqueada ni Auto), y
     * sin desvío en R 3 ni en la parada.
     */
    IF (SELECT array_agg(nombre_via || ' ' || numero_tramo || ':' || aviso || ':' || COALESCE(via_desvio || ' ' || tramo_desvio, '-')
                         ORDER BY nombre_via, numero_tramo, via_desvio NULLS FIRST)
        FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie'))
       <> ARRAY['Calle P 1:sin desvío:-', 'Calle R 1:informativo:-', 'Calle R 2:desvío:Calle Alterna 1',
                'Calle R 2:desvío:Calle Aviso 1', 'Calle R 3:sin desvío:-'] THEN
        RAISE EXCEPTION 'VA-2 (%) no propone los desvíos esperados: %', p_rol,
            (SELECT array_agg(d) FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie') d);
    END IF;
    IF (SELECT incidencias_preliminares FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie')
        WHERE nombre_via = 'Calle R' AND numero_tramo = 1) <> 1 THEN
        RAISE EXCEPTION 'VA-2 no cuenta la incidencia preliminar';
    END IF;

    /**
     * @brief V06 muestra el modo usado, las incidencias del tramo
     * afectado y cada tramo conectado con lo que lo descarta: vía
     * cerrada, modo no permitido o incidencia activa.
     */
    IF EXISTS (SELECT 1 FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie') WHERE modo <> 'a pie') THEN
        RAISE EXCEPTION 'VA-2 no devuelve el modo usado';
    END IF;
    IF (SELECT array_agg(e->>'estado' || ':' || (e->>'severidad') || ':' || (e->>'narrativa') ORDER BY e->>'numero')
        FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie') d, jsonb_array_elements(d.incidencias) e
        WHERE d.nombre_via = 'Calle R' AND d.numero_tramo = 1) <> ARRAY['preliminar:medio:Incidencia de prueba'] THEN
        RAISE EXCEPTION 'VA-2 no describe la incidencia preliminar del tramo';
    END IF;
    IF (SELECT jsonb_array_length(conectados) FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie')
        WHERE nombre_via = 'Calle R' AND numero_tramo = 1) <> 0 THEN
        RAISE EXCEPTION 'VA-2 propone tramos para una incidencia preliminar';
    END IF;
    IF (SELECT array_agg(DISTINCT c->>'via' || ':' || (c->>'via_cerrada') || ':' || (c->>'permite_modo') || ':' ||
                         COALESCE(c->'incidencia'->>'narrativa', '-'))
        FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie') d, jsonb_array_elements(d.conectados) c
        WHERE d.nombre_via = 'Calle R' AND d.numero_tramo = 2)
       <> ARRAY['Calle Alterna:false:true:-', 'Calle Auto:false:false:-', 'Calle Aviso:false:true:-',
                'Calle Bloqueada:false:true:Incidencia de prueba', 'Calle Cerrada:true:true:-'] THEN
        RAISE EXCEPTION 'VA-2 no explica los tramos conectados: %',
            (SELECT conectados FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie')
             WHERE nombre_via = 'Calle R' AND numero_tramo = 2 LIMIT 1);
    END IF;

    /**
     * @brief Criterio 2: el modo cuenta, y conecta se lee en los dos
     * sentidos.
     */
    IF (SELECT array_agg(via_desvio::TEXT) FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'vehículo adaptado')
        WHERE aviso = 'desvío') <> ARRAY['Calle Auto'] THEN
        RAISE EXCEPTION 'VA-2 no usa el modo elegido en la ruta fija';
    END IF;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se propuso un desvío sin modo en una ruta fija. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        PERFORM * FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija');
        RAISE EXCEPTION 'Se propuso un desvío sin modo en una ruta fija';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: El guía consultó una ruta a la que no está adscrito.
     * El subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected no_data_found.
     */
    BEGIN
        PERFORM * FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Otra', 'a pie');
        IF p_rol = 'rol_guia' THEN
            RAISE EXCEPTION 'El guía consultó una ruta a la que no está adscrito';
        END IF;
    EXCEPTION WHEN no_data_found THEN
        IF p_rol <> 'rol_guia' THEN
            RAISE EXCEPTION 'El visitante no pudo consultar una ruta fija';
        END IF;
    END;
END;
$$;

/**
 * @brief Comprobar desvíos de rutas dinámicas.
 *
 * @scenario Consulta Ruta Bici con su preferencia de bicicleta y
 * contrasta el acceso a Ruta Privada de otro visitante.
 *
 * @expected Se usa bicicleta aun si se envía a pie; la ruta privada
 * ajena produce no_data_found.
 *
 * @pre Ejecutar en la misma sesión con los datos de ensayo y el
 * contexto requeridos.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @note Auxiliar temporal de prueba; sus cambios se revierten con la
 * transacción.
 */
CREATE PROCEDURE pg_temp.test_desvios_visitante()
LANGUAGE plpgsql AS $$
BEGIN

    /**
     * @brief En una ruta dinámica, el modo es su preferencia
     * (bicicleta): solo Calle Alterna.
     */
    IF (SELECT array_agg(nombre_via || ' ' || numero_tramo || ':' || aviso || ':' || COALESCE(via_desvio, '-')
                         ORDER BY nombre_via, numero_tramo)
        FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Bici', 'a pie'))
       <> ARRAY['Calle R 1:informativo:-', 'Calle R 2:desvío:Calle Alterna'] THEN
        RAISE EXCEPTION 'VA-2 no usa la preferencia de la ruta dinámica';
    END IF;
    IF EXISTS (SELECT 1 FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Bici', 'a pie') WHERE modo <> 'bicicleta') THEN
        RAISE EXCEPTION 'VA-2 no devuelve la preferencia de la ruta dinámica como modo';
    END IF;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se consultó la ruta privada de otro visitante. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected no_data_found.
     */
    BEGIN
        PERFORM * FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Privada', 'a pie');
        RAISE EXCEPTION 'Se consultó la ruta privada de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Caso: privilegios efectivos (contrato de seguridad, sección
 * 5). VA-1 es del visitante; VA-2, del visitante y del guía.
 */
DO $$
DECLARE
    v_rutina regprocedure;
    v_nombre TEXT;
    v_rol TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina, v_nombre IN
        SELECT p.oid::regprocedure, p.proname FROM pg_proc p
        WHERE p.pronamespace = 'rutasvzla'::regnamespace
          AND p.proname = ANY (ARRAY['fn_tiempos_ruta', 'fn_desvios_ruta']) LOOP
        v_total := v_total + 1;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE')
               <> (v_rol = 'rol_visitante' OR (v_rol = 'rol_guia' AND v_nombre = 'fn_desvios_ruta')) THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
        IF (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina) NOT LIKE '%fn_visitante_actual()%'
           OR (v_nombre = 'fn_desvios_ruta' AND (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina)
                                                NOT LIKE '%fn_guia_actual()%') THEN
            RAISE EXCEPTION '% no comprueba la cuenta de quien consulta', v_rutina;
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
GRANT EXECUTE ON PROCEDURE pg_temp.test_tiempos(), pg_temp.test_desvios(TEXT),
                           pg_temp.test_desvios_visitante() TO rol_visitante;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_desvios(TEXT) TO rol_guia;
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
CALL pg_temp.test_tiempos();
CALL pg_temp.test_desvios('rol_visitante');
CALL pg_temp.test_desvios_visitante();

/**
 * @brief Adoptar rol_guia para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_guia;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'guia_id', true) \gset
CALL pg_temp.test_desvios('rol_guia');

/**
 * @brief La cuenta de un administrador no es visitante ni guía.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
DO $$

/**
 * @brief Comprobar el rechazo del caso negativo.
 *
 * @details Si se admite la operación, el ensayo falla con el
 * diagnóstico: Una cuenta de administrador consultó desvíos. El
 * subbloque revierte sus cambios al capturar la excepción.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_desvios_ruta('Test RTD', 'Municipio A', 'Ruta Fija', 'a pie');
    RAISE EXCEPTION 'Una cuenta de administrador consultó desvíos';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

/**
 * @brief Adoptar rol_visitante para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_visitante;
DO $$

/**
 * @brief Comprobar el rechazo del caso negativo.
 *
 * @details Si se admite la operación, el ensayo falla con el
 * diagnóstico: Una cuenta de administrador consultó tiempos como
 * visitante. El subbloque revierte sus cambios al capturar la
 * excepción.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_tiempos_ruta('Test RTD', 'Municipio A', 'Ruta Fija');
    RAISE EXCEPTION 'Una cuenta de administrador consultó tiempos como visitante';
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
\echo 'OK: rutas-tiempos-y-desvios (consultas de VA-1 y VA-2)'