-- ============================================================
/**
 * @file database/tests/rutas-recorridos-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Comprueba el ciclo de vida y la autorización de los recorridos
 * (HU-21).
 *
 * @spec SDD-MR-05
 *
 * @test Comprueba el ciclo de vida y la autorización de los recorridos
 * (HU-21).
 *
 * @scenario Prepara cuatro rutas con distinta propiedad y visibilidad,
 * cuatro hitos y un recorrido ajeno. Ejecuta el ciclo de inicio, pasos,
 * terminación y consulta, y contrasta la repetición de una ruta y los
 * intentos sobre recorridos ajenos.
 *
 * @expected Los recorridos propios se consultan con su tipo, duración
 * transcurrida, hitos y pasos; se rechazan los pasos inválidos, los
 * finales incompatibles y el acceso a recorridos ajenos.
 *
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 *
 * @restriction RR-113, RR-115, RR-114, RR-112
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
 * @note Las comprobaciones de pg_proc.prosrc son textuales. Los cambios
 * de identidad no abren conexiones independientes.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/rutas-recorridos/spec.md
 *
 * @see database/03_reglas/rutas-recorridos.sql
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
 * @brief Fixture: una ruta fija, dos dinámicas de otro visitante
 * (pública y privada), una privada propia y un recorrido en curso del
 * otro visitante.
 */
\ir fixtures/cuentas-rutinas.sql

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
INSERT INTO estado VALUES ('Test RRC');
INSERT INTO municipio VALUES ('Test RRC', 'Municipio A');
DO $$
BEGIN
    PERFORM pg_temp.crear_hitos('Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1', 'Hito 2', 'Hito 3', 'Hito 4');
END $$;
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS otro_id \gset
INSERT INTO visitante VALUES ('V-OTRO', 'Otro', 'Visitante', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('V-OTRO', :otro_id);
INSERT INTO ruta_turistica VALUES ('Test RRC', 'Municipio A', 'Ruta Fija', 90, '09:00', 'media'),
                                  ('Test RRC', 'Municipio A', 'Pública Ajena', NULL, NULL, NULL),
                                  ('Test RRC', 'Municipio A', 'Privada Ajena', NULL, NULL, NULL),
                                  ('Test RRC', 'Municipio A', 'Mi Privada', NULL, NULL, NULL);
INSERT INTO ruta_fija VALUES ('Test RRC', 'Municipio A', 'Ruta Fija');
INSERT INTO ruta_dinamica VALUES ('Test RRC', 'Municipio A', 'Pública Ajena', 'pública', 'a pie'),
                                 ('Test RRC', 'Municipio A', 'Privada Ajena', 'privada', 'a pie'),
                                 ('Test RRC', 'Municipio A', 'Mi Privada', 'privada', 'bicicleta');
INSERT INTO crea VALUES ('Test RRC', 'Municipio A', 'Pública Ajena', 'V-OTRO'),
                        ('Test RRC', 'Municipio A', 'Privada Ajena', 'V-OTRO'),
                        ('Test RRC', 'Municipio A', 'Mi Privada', 'V-RUT');
INSERT INTO conforma VALUES
    ('Test RRC', 'Municipio A', 'Ruta Fija', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
    ('Test RRC', 'Municipio A', 'Ruta Fija', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 2', 2),
    ('Test RRC', 'Municipio A', 'Ruta Fija', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 3', 3),
    ('Test RRC', 'Municipio A', 'Pública Ajena', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
    ('Test RRC', 'Municipio A', 'Pública Ajena', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 2', 2),
    ('Test RRC', 'Municipio A', 'Privada Ajena', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
    ('Test RRC', 'Municipio A', 'Privada Ajena', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 2', 2),
    ('Test RRC', 'Municipio A', 'Mi Privada', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 2', 1),
    ('Test RRC', 'Municipio A', 'Mi Privada', 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 3', 2);
INSERT INTO recorrido (fecha_hora_inicio) VALUES ('2026-12-01 09:00') RETURNING id_recorrido AS rec_otro \gset
INSERT INTO realiza VALUES (:rec_otro, 'V-OTRO');
INSERT INTO sobre VALUES (:rec_otro, 'Test RRC', 'Municipio A', 'Ruta Fija');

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
SELECT set_config('rv_prueba.rec_otro', :'rec_otro', true) \gset

/**
 * @brief Comprobar inicio, pasos, terminación y repetición de una ruta
 * (HU-21).
 *
 * @scenario Inicia Ruta Fija, registra dos pasos, ensaya rechazos,
 * registra el tercero y completa el recorrido. Inicia otro y lo
 * abandona sin pasos.
 *
 * @expected Se comprueban tipo, total de hitos, tiempo transcurrido,
 * detalle de pasos, estado y fin; repetir no altera el recorrido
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
CREATE PROCEDURE pg_temp.test_ciclo_recorrido()
LANGUAGE plpgsql AS $$
DECLARE
    v_id INTEGER;
    v_id2 INTEGER;
    v_rec record;
BEGIN

    /**
     * @brief Criterio 1: identificador, visitante, ruta y hora de
     * inicio del gestor.
     */
    CALL sp_iniciar_recorrido('Test RRC', 'Municipio A', 'Ruta Fija', v_id);
    SELECT * INTO v_rec FROM fn_consultar_mis_recorridos() WHERE id_recorrido = v_id;
    IF v_rec IS NULL OR v_rec.nombre_ruta <> 'Ruta Fija' OR v_rec.fecha_hora_inicio IS NULL
       OR v_rec.fecha_hora_fin IS NOT NULL OR v_rec.estado_recorrido IS NOT NULL THEN
        RAISE EXCEPTION 'El recorrido no empezó en curso con su ruta: %', v_rec;
    END IF;

    /**
     * @brief V06 muestra además el tipo de la ruta, cuántos hitos tiene
     * y, mientras sigue en curso, el tiempo transcurrido según el reloj
     * del gestor.
     */
    IF v_rec.tipo_ruta <> 'fija'
       OR v_rec.total_hitos <> 3
       OR v_rec.segundos_transcurridos IS NULL OR v_rec.segundos_transcurridos < 0 THEN
        RAISE EXCEPTION 'El recorrido no trae tipo, hitos ni tiempo transcurrido: %', v_rec;
    END IF;

    /**
     * @brief Criterio 3: los hitos por los que pasa, con su fecha y
     * hora.
     */
    CALL sp_registrar_paso(v_id, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1');
    CALL sp_registrar_paso(v_id, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 2');

    /**
     * @brief RR-114: un hito que no está en la ruta.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_paso(v_id, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 4');
        RAISE EXCEPTION 'Se registró el paso por un hito fuera de la ruta (RR-114)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief El mismo hito dos veces.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_paso(v_id, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1');
        RAISE EXCEPTION 'Se registró dos veces el paso por el mismo hito';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief RR-115: completado sin pasar por todos los hitos.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_terminar_recorrido(v_id, 'completado');
        RAISE EXCEPTION 'Se completó un recorrido al que le falta un hito (RR-115)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-113: el estado es completado o abandonado.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_terminar_recorrido(v_id, 'pausado');
        RAISE EXCEPTION 'Se terminó un recorrido con un estado inválido (RR-113)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Criterio 4: al terminar, el fin es posterior al inicio y
     * queda el estado.
     */
    CALL sp_registrar_paso(v_id, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 3');
    CALL sp_terminar_recorrido(v_id, 'completado');
    SELECT * INTO v_rec FROM fn_consultar_mis_recorridos() WHERE id_recorrido = v_id;
    IF v_rec.estado_recorrido <> 'completado' OR v_rec.fecha_hora_fin <= v_rec.fecha_hora_inicio
       OR v_rec.pasos <> 3 THEN
        RAISE EXCEPTION 'El recorrido no quedó completado: %', v_rec;
    END IF;

    /**
     * @brief Terminado, no admite pasos ni otro final (sección 8: no se
     * modifica).
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected object_not_in_prerequisite_state.
     */
    BEGIN
        CALL sp_terminar_recorrido(v_id, 'abandonado');
        RAISE EXCEPTION 'Se volvió a terminar un recorrido terminado';
    EXCEPTION WHEN object_not_in_prerequisite_state THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se registró un paso en un recorrido terminado. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected object_not_in_prerequisite_state.
     */
    BEGIN
        CALL sp_registrar_paso(v_id, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 2');
        RAISE EXCEPTION 'Se registró un paso en un recorrido terminado';
    EXCEPTION WHEN object_not_in_prerequisite_state THEN NULL;
    END;

    /**
     * @brief El detalle muestra los hitos de la ruta en orden, con la
     * hora de cada paso.
     */
    IF (SELECT array_agg(nombre_hito ORDER BY orden) FROM fn_consultar_mi_recorrido(v_id))
       <> ARRAY['Hito 1', 'Hito 2', 'Hito 3']::VARCHAR[]
       OR EXISTS (SELECT 1 FROM fn_consultar_mi_recorrido(v_id) WHERE fecha_hora_paso IS NULL) THEN
        RAISE EXCEPTION 'El detalle del recorrido no muestra sus pasos';
    END IF;

    /**
     * @brief Criterio 5: repetir la ruta crea un registro nuevo y no
     * toca el anterior.
     */
    CALL sp_iniciar_recorrido('Test RRC', 'Municipio A', 'Ruta Fija', v_id2);
    CALL sp_terminar_recorrido(v_id2, 'abandonado');
    IF v_id2 = v_id
       OR (SELECT estado_recorrido FROM fn_consultar_mis_recorridos() WHERE id_recorrido = v_id) <> 'completado' THEN
        RAISE EXCEPTION 'Repetir la ruta modificó el recorrido anterior (criterio 5)';
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_mi_recorrido(v_id2) WHERE fecha_hora_paso IS NOT NULL) THEN
        RAISE EXCEPTION 'El recorrido nuevo trae pasos del anterior';
    END IF;
END;
$$;

/**
 * @brief Comprobar la visibilidad y propiedad del recorrido (RR-112).
 *
 * @scenario Inicia una ruta pública ajena y una privada propia;
 * contrasta una privada ajena y una inexistente y las operaciones sobre
 * el recorrido de V-OTRO.
 *
 * @expected Los intentos ajenos producen no_data_found; la lista
 * contiene cuatro recorridos propios del territorio de ensayo.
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
CREATE PROCEDURE pg_temp.test_rutas_y_dueno()
LANGUAGE plpgsql AS $$
DECLARE
    v_id INTEGER;
    v_otro INTEGER := current_setting('rv_prueba.rec_otro')::INTEGER;
BEGIN

    /**
     * @brief Criterio 2: fija (ya probada), dinámica pública ajena y
     * dinámica propia privada.
     */
    CALL sp_iniciar_recorrido('Test RRC', 'Municipio A', 'Pública Ajena', v_id);
    CALL sp_iniciar_recorrido('Test RRC', 'Municipio A', 'Mi Privada', v_id);

    /**
     * @brief La privada de otro responde igual que una que no existe.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_iniciar_recorrido('Test RRC', 'Municipio A', 'Privada Ajena', v_id);
        RAISE EXCEPTION 'Se recorrió la ruta privada de otro visitante (RR-112)';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se recorrió una ruta que no existe. El subbloque
     * revierte sus cambios al capturar la excepción.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_iniciar_recorrido('Test RRC', 'Municipio A', 'No existe', v_id);
        RAISE EXCEPTION 'Se recorrió una ruta que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief Sección 8: el recorrido de otro visitante no se toca ni se
     * consulta.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_registrar_paso(v_otro, 'Test RRC', 'Municipio A', 'Parroquia A', 'Hito 1');
        RAISE EXCEPTION 'Se registró un paso en el recorrido de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se terminó el recorrido de otro visitante. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_terminar_recorrido(v_otro, 'abandonado');
        RAISE EXCEPTION 'Se terminó el recorrido de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief Comprobar el rechazo del caso negativo.
     *
     * @details Si se admite la operación, el ensayo falla con el
     * diagnóstico: Se consultó el recorrido de otro visitante. El
     * subbloque revierte sus cambios al capturar la excepción.
     *
     * @expected no_data_found.
     */
    BEGIN
        PERFORM * FROM fn_consultar_mi_recorrido(v_otro);
        RAISE EXCEPTION 'Se consultó el recorrido de otro visitante';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief Criterio 7: la lista tiene solo los recorridos propios,
     * con su ruta, fechas y estado.
     */
    IF (SELECT count(*) FROM fn_consultar_mis_recorridos() WHERE nombre_estado = 'Test RRC') <> 4
       OR EXISTS (SELECT 1 FROM fn_consultar_mis_recorridos() WHERE id_recorrido = v_otro) THEN
        RAISE EXCEPTION 'La lista no tiene exactamente los recorridos del visitante';
    END IF;
END;
$$;

/**
 * @brief Caso: privilegios efectivos (contrato de seguridad, sección
 * 5). Solo el visitante ejecuta las rutinas, y cada una comprueba la
 * cuenta con fn_visitante_actual().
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
          AND p.proname = ANY (ARRAY['sp_iniciar_recorrido', 'sp_registrar_paso', 'sp_terminar_recorrido',
                                     'fn_consultar_mis_recorridos', 'fn_consultar_mi_recorrido']) LOOP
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
    IF v_total <> 5 THEN
        RAISE EXCEPTION 'Se esperaban 5 rutinas y hay %', v_total;
    END IF;
END
$$;

/**
 * @brief Ejecutar los casos como la aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_ciclo_recorrido(), pg_temp.test_rutas_y_dueno() TO rol_visitante;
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
CALL pg_temp.test_ciclo_recorrido();
CALL pg_temp.test_rutas_y_dueno();

/**
 * @brief Con el rol de visitante, la cuenta de un administrador no es
 * un visitante.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
DO $$

/**
 * @brief Comprobar el rechazo del caso negativo.
 *
 * @details Si se admite la operación, el ensayo falla con el
 * diagnóstico: Una cuenta de administrador consultó recorridos de
 * visitante. El subbloque revierte sus cambios al capturar la
 * excepción.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM * FROM fn_consultar_mis_recorridos();
    RAISE EXCEPTION 'Una cuenta de administrador consultó recorridos de visitante';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

/**
 * @brief El rol de actor no lee las tablas directamente.
 */
DO $$

/**
 * @brief Comprobar el rechazo del caso negativo.
 *
 * @details Si se admite la operación, el ensayo falla con el
 * diagnóstico: El rol de visitante leyó recorrido directamente. El
 * subbloque revierte sus cambios al capturar la excepción.
 *
 * @expected insufficient_privilege.
 */
BEGIN
    PERFORM 1 FROM recorrido LIMIT 1;
    RAISE EXCEPTION 'El rol de visitante leyó recorrido directamente';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

/**
 * @brief Al confirmar, las reglas diferidas siguen cumpliéndose.
 */
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: rutas-recorridos (rutinas de HU-21)'