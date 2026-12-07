-- ============================================================
/**
 * @file database/tests/reportes-afluencia-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Comprueba los indicadores de afluencia y calidad percibida de
 * RP-3.
 *
 * @spec SDD-MR-07
 *
 * @test Comprueba los indicadores de afluencia y calidad percibida de
 * RP-3.
 *
 * @scenario Prepara cinco rutas, un ente con dos municipios y su
 * funcionario. Ruta Fija A tiene cuatro recorridos y dos evaluaciones.
 * Ejecuta el mismo procedimiento de ensayo con ambas identidades
 * institucionales.
 *
 * @expected El informe excluye las rutas privadas y las de territorio
 * ajeno; verifica recuentos, promedios, porcentaje de finalización,
 * hito más visitado, desempate y filtros de fecha.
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
 * @note Las evaluaciones no tienen asociación respaldada_por en este
 * fixture; sus restricciones diferidas no se fuerzan después de
 * insertarlas. La inspección de prosrc es textual y no constituye un
 * análisis de todos los caminos de autorización.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/reportes-afluencia/spec.md
 *
 * @see database/03_reglas/reportes-afluencia.sql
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
INSERT INTO estado VALUES ('Test RAF'), ('Test RAF2');
INSERT INTO municipio VALUES ('Test RAF', 'Municipio A'), ('Test RAF', 'Municipio B'), ('Test RAF2', 'Municipio C');
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test RAF', 'Municipio A', 'Parroquia A', 'H1', 'H2');
    PERFORM pg_temp.crear_hitos('Test RAF', 'Municipio B', 'Parroquia B', 'H3', 'H4');
    PERFORM pg_temp.crear_hitos('Test RAF2', 'Municipio C', 'Parroquia C', 'H5', 'H6');
END $$;

/**
 * @brief Rutas: dos fijas y una pública en la competencia, una privada
 * que no se lista y una fija fuera de la competencia.
 */
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_id \gset
INSERT INTO visitante VALUES ('V-OTRO', 'Otro', 'Visitante', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('V-OTRO', :otro_id);
INSERT INTO ruta_turistica VALUES ('Test RAF', 'Municipio A', 'Ruta Fija A', 60, '08:00', 'baja'),
                                  ('Test RAF', 'Municipio A', 'Ruta Pública', NULL, NULL, NULL),
                                  ('Test RAF', 'Municipio A', 'Ruta Privada', NULL, NULL, NULL),
                                  ('Test RAF', 'Municipio B', 'Ruta Fija B', 60, '08:00', 'baja'),
                                  ('Test RAF2', 'Municipio C', 'Ruta Fija C', 60, '08:00', 'baja');
INSERT INTO ruta_fija VALUES ('Test RAF', 'Municipio A', 'Ruta Fija A'), ('Test RAF', 'Municipio B', 'Ruta Fija B'),
                             ('Test RAF2', 'Municipio C', 'Ruta Fija C');
INSERT INTO ruta_dinamica VALUES ('Test RAF', 'Municipio A', 'Ruta Pública', 'pública', 'a pie'),
                                 ('Test RAF', 'Municipio A', 'Ruta Privada', 'privada', 'a pie');
INSERT INTO crea VALUES ('Test RAF', 'Municipio A', 'Ruta Pública', 'V-OTRO'),
                        ('Test RAF', 'Municipio A', 'Ruta Privada', 'V-OTRO');
INSERT INTO conforma VALUES
    ('Test RAF', 'Municipio A', 'Ruta Fija A', 'Test RAF', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RAF', 'Municipio A', 'Ruta Fija A', 'Test RAF', 'Municipio A', 'Parroquia A', 'H2', 2),
    ('Test RAF', 'Municipio A', 'Ruta Pública', 'Test RAF', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RAF', 'Municipio A', 'Ruta Pública', 'Test RAF', 'Municipio A', 'Parroquia A', 'H2', 2),
    ('Test RAF', 'Municipio A', 'Ruta Privada', 'Test RAF', 'Municipio A', 'Parroquia A', 'H1', 1),
    ('Test RAF', 'Municipio A', 'Ruta Privada', 'Test RAF', 'Municipio A', 'Parroquia A', 'H2', 2),
    ('Test RAF', 'Municipio B', 'Ruta Fija B', 'Test RAF', 'Municipio B', 'Parroquia B', 'H3', 1),
    ('Test RAF', 'Municipio B', 'Ruta Fija B', 'Test RAF', 'Municipio B', 'Parroquia B', 'H4', 2),
    ('Test RAF2', 'Municipio C', 'Ruta Fija C', 'Test RAF2', 'Municipio C', 'Parroquia C', 'H5', 1),
    ('Test RAF2', 'Municipio C', 'Ruta Fija C', 'Test RAF2', 'Municipio C', 'Parroquia C', 'H6', 2);

/**
 * @brief Ente estadal con competencia en A y B, su cuenta y un
 * funcionario suyo.
 */
INSERT INTO ente_publico VALUES ('E-RAF', 'Ente de prueba RAF', 'estadal', 'Enlace', 'Decreto 1');
INSERT INTO competencia VALUES ('E-RAF', 'Test RAF', 'Municipio A'), ('E-RAF', 'Test RAF', 'Municipio B');
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS ente_id \gset
INSERT INTO cuenta_ente_publico VALUES ('E-RAF', :ente_id);
INSERT INTO funcionario VALUES ('F-RAF', 'Funcionario', 'Analista');
INSERT INTO pertenece_a VALUES ('F-RAF', 'E-RAF');
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS func_id \gset
INSERT INTO cuenta_funcionario VALUES ('F-RAF', :func_id);

/**
 * @brief Recorridos de Ruta Fija A.
 */
DO $$
DECLARE
    v_rec RECORD;
    v_id INTEGER;
    v_n INTEGER;
    v_paso TEXT;
BEGIN
    FOR v_rec IN SELECT * FROM (VALUES
            ('V-RUT', '2026-11-10 08:00', '2026-11-10 09:00', 'completado', ARRAY['08:10', '08:40']),
            ('V-RUT', '2026-11-20 08:00', '2026-11-20 09:00', 'completado', ARRAY['08:10', '08:40']),
            ('V-OTRO', '2026-12-02 08:00', '2026-12-02 09:00', 'abandonado', ARRAY['08:10']),
            ('V-OTRO', '2026-12-04 08:00', NULL, NULL, ARRAY['08:10'])
        ) AS r(visitante, inicio, fin, estado, pasos) LOOP
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES (v_rec.inicio::TIMESTAMP, v_rec.fin::TIMESTAMP, v_rec.estado) RETURNING id_recorrido INTO v_id;
        INSERT INTO realiza VALUES (v_id, v_rec.visitante);
        INSERT INTO sobre VALUES (v_id, 'Test RAF', 'Municipio A', 'Ruta Fija A');
        v_n := 0;
        FOREACH v_paso IN ARRAY v_rec.pasos LOOP
            v_n := v_n + 1;
            INSERT INTO transita VALUES (v_id, 'Test RAF', 'Municipio A', 'Parroquia A', 'H' || v_n,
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
 * @brief Evaluaciones de Ruta Fija A, del mismo visitante en dos
 * viajes. Son datos de la prueba: sus reglas diferidas
 * (evaluaciones-publicacion, Javier) no se confirman, porque todo se
 * revierte.
 */
INSERT INTO evaluacion_experiencia VALUES ('RAF-E1', 4, 5, 'Buena', '2026-11-11', true),
                                          ('RAF-E2', 2, 3, 'Regular', '2026-12-03', true);
INSERT INTO evalua_ruta VALUES ('RAF-E1', 'Test RAF', 'Municipio A', 'Ruta Fija A'),
                               ('RAF-E2', 'Test RAF', 'Municipio A', 'Ruta Fija A');

/**
 * @brief Contrastar los indicadores de RP-3 bajo una identidad
 * institucional.
 *
 * @param p_rol Etiqueta del rol para los mensajes de fallo (text); no
 * establece privilegios.
 *
 * @pre El fixture y la identidad institucional deben estar disponibles.
 *
 * @expected Se comprueban competencia, rutas visibles, cuatro
 * iniciados, dos completados, un abandonado, finalización del 50 %,
 * promedios 3 y 4 y filtros temporales.
 *
 * @exception raise_exception Si una comprobación explícita falla.
 *
 * @security Se ejecuta como rol_ente o rol_funcionario.
 *
 * @pre Ejecutar dentro de la sesión de ensayo con los datos requeridos
 * por el auxiliar.
 *
 * @see database/03_reglas/reportes-afluencia.sql
 */
CREATE PROCEDURE pg_temp.test_afluencia(p_rol TEXT)
LANGUAGE plpgsql AS $$
DECLARE
    v_fila record;
BEGIN

    /**
     * @brief V21 dice a nombre de qué institución se consulta y ofrece
     * como filtro solo los municipios de su competencia (criterio 5).
     */
    IF (SELECT array_agg(denominacion || ':' || nombre_estado || ':' || nombre_municipio ORDER BY nombre_estado, nombre_municipio)
        FROM fn_competencia_afluencia())
       <> ARRAY['Ente de prueba RAF:Test RAF:Municipio A', 'Ente de prueba RAF:Test RAF:Municipio B'] THEN
        RAISE EXCEPTION 'RP-3 (%) no da la competencia de la institución: %', p_rol,
            (SELECT array_agg(c) FROM fn_competencia_afluencia() c);
    END IF;

    /**
     * @brief Criterios 5 y 6: las rutas de los municipios de la
     * competencia, sin la privada.
     */
    IF (SELECT array_agg(nombre_ruta::TEXT ORDER BY nombre_municipio, nombre_ruta) FROM fn_reporte_afluencia())
       <> ARRAY['Ruta Fija A', 'Ruta Pública', 'Ruta Fija B'] THEN
        RAISE EXCEPTION 'RP-3 (%) no lista las rutas de la competencia: %', p_rol,
            (SELECT array_agg(nombre_ruta) FROM fn_reporte_afluencia());
    END IF;

    /**
     * @brief Criterios 1, 2 y 4: cuatro iniciados (uno en curso), dos
     * completados, un abandonado; promedios de las dos evaluaciones; H1
     * es el hito más visitado.
     */
    SELECT * INTO v_fila FROM fn_reporte_afluencia() WHERE nombre_ruta = 'Ruta Fija A';
    IF v_fila.tipo_ruta <> 'fija' OR v_fila.iniciados <> 4 OR v_fila.completados <> 2 OR v_fila.abandonados <> 1
       OR v_fila.porcentaje_finalizacion <> 50 OR v_fila.evaluaciones <> 2 OR v_fila.calificacion_promedio <> 3
       OR v_fila.seguridad_promedio <> 4 OR v_fila.hito_mas_visitado <> 'H1' OR v_fila.visitas_hito <> 4 THEN
        RAISE EXCEPTION 'RP-3 (%) no da la afluencia de Ruta Fija A: %', p_rol, v_fila;
    END IF;

    /**
     * @brief Una ruta sin recorridos ni evaluaciones aparece con ceros
     * y sin promedios.
     */
    SELECT * INTO v_fila FROM fn_reporte_afluencia() WHERE nombre_ruta = 'Ruta Pública';
    IF v_fila.tipo_ruta <> 'dinámica' OR v_fila.iniciados <> 0 OR v_fila.porcentaje_finalizacion IS NOT NULL
       OR v_fila.calificacion_promedio IS NOT NULL OR v_fila.hito_mas_visitado IS NOT NULL THEN
        RAISE EXCEPTION 'RP-3 (%) no da una ruta sin recorridos: %', p_rol, v_fila;
    END IF;

    /**
     * @brief Criterio 3: en noviembre, dos completados de dos y solo la
     * primera evaluación. H1 y H2 empatan; gana el de menor orden en la
     * ruta.
     */
    SELECT * INTO v_fila FROM fn_reporte_afluencia(NULL, NULL, '2026-11-01', '2026-11-30') WHERE nombre_ruta = 'Ruta Fija A';
    IF v_fila.iniciados <> 2 OR v_fila.completados <> 2 OR v_fila.abandonados <> 0
       OR v_fila.porcentaje_finalizacion <> 100 OR v_fila.evaluaciones <> 1 OR v_fila.calificacion_promedio <> 4
       OR v_fila.seguridad_promedio <> 5 OR v_fila.hito_mas_visitado <> 'H1' OR v_fila.visitas_hito <> 2 THEN
        RAISE EXCEPTION 'RP-3 (%) no filtra por rango de fechas: %', p_rol, v_fila;
    END IF;

    /**
     * @brief Caso negativo: Se aceptó un rango de fechas invertido.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        PERFORM * FROM fn_reporte_afluencia(NULL, NULL, '2026-12-01', '2026-11-01');
        RAISE EXCEPTION 'Se aceptó un rango de fechas invertido';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief Criterio 5: filtros por estado y municipio, dentro de la
     * competencia.
     */
    IF (SELECT array_agg(nombre_ruta::TEXT) FROM fn_reporte_afluencia('Test RAF', 'Municipio B')) <> ARRAY['Ruta Fija B']
       OR EXISTS (SELECT 1 FROM fn_reporte_afluencia('Test RAF2')) THEN
        RAISE EXCEPTION 'RP-3 (%) no filtra por estado y municipio', p_rol;
    END IF;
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
        WHERE p.pronamespace = 'rutasvzla'::regnamespace AND p.proname IN ('fn_reporte_afluencia', 'fn_competencia_afluencia') LOOP
        v_total := v_total + 1;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') <> (v_rol IN ('rol_ente', 'rol_funcionario')) THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
        IF (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina) NOT LIKE '%fn_ente_actual()%'
           OR (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina) NOT LIKE '%fn_funcionario_actual()%' THEN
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
GRANT EXECUTE ON PROCEDURE pg_temp.test_afluencia(TEXT) TO rol_ente, rol_funcionario;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv;

/**
 * @brief Adoptar rol_ente para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_ente;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'ente_id', true) \gset
CALL pg_temp.test_afluencia('rol_ente');

/**
 * @brief Con el rol de ente, la cuenta de un administrador no es un
 * ente.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
DO $$

/**
 * @brief Caso negativo: Una cuenta de administrador consultó como ente.
 *
 * @details El mensaje citado es el fallo del ensayo si la operación
 * indebida se admite; el subbloque revierte sus cambios al capturar el
 * error.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_reporte_afluencia();
    RAISE EXCEPTION 'Una cuenta de administrador consultó como ente';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;
DO $$

/**
 * @brief Caso negativo: Una cuenta de administrador consultó la
 * competencia como ente.
 *
 * @details El mensaje citado es el fallo del ensayo si la operación
 * indebida se admite; el subbloque revierte sus cambios al capturar el
 * error.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_competencia_afluencia();
    RAISE EXCEPTION 'Una cuenta de administrador consultó la competencia como ente';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

/**
 * @brief Adoptar rol_funcionario para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_funcionario;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'func_id', true) \gset
CALL pg_temp.test_afluencia('rol_funcionario');

/**
 * @brief Con el rol de funcionario, la cuenta del ente no es la de un
 * funcionario.
 */
SELECT set_config('app.id_cuenta', :'ente_id', true) \gset
DO $$

/**
 * @brief Caso negativo: La cuenta del ente consultó como funcionario.
 *
 * @details El mensaje citado es el fallo del ensayo si la operación
 * indebida se admite; el subbloque revierte sus cambios al capturar el
 * error.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_reporte_afluencia();
    RAISE EXCEPTION 'La cuenta del ente consultó como funcionario';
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
\echo 'OK: reportes-afluencia (consulta de RP-3)'