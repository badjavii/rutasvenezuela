-- ============================================================
/**
 * @file database/tests/movilidad-paradas-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Verifica el contrato de administración de paradas de HU-16.1 a
 * HU-16.4.
 *
 * @spec SDD-MR-02
 *
 * @test Verifica el contrato de administración de paradas de HU-16.1 a
 * HU-16.4.
 *
 * @scenario Construye una vía abierta con dos tramos, otra cerrada y un
 * hito. Ejecuta cinco procedimientos de ensayo para registrar,
 * consultar, asociar hitos, modificar y eliminar paradas; comprueba
 * dependencias de vías, tramos y rutas y los permisos de siete rutinas.
 *
 * @expected Los listados y fichas devuelven los datos esperados; los
 * cambios válidos conservan las relaciones y los casos inválidos se
 * rechazan con el tipo de excepción o diagnóstico exigido.
 *
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 *
 * @restriction RR-31, RR-33, RR-101, RR-104, RR-105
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
 * @note La ruta del último caso se inserta directamente sin completar
 * su secuencia: no se vuelven a forzar todas las restricciones
 * diferidas. Se prueba el bloqueo de eliminación, no la validez
 * integral de esa ruta. La búsqueda en prosrc es textual.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/mobility-routes/movilidad-paradas/spec.md
 *
 * @see database/03_reglas/movilidad-paradas.sql
 *
 * @see specs/mobility-routes/movilidad-vias-y-tramos/spec.md
 *
 * @see database/03_reglas/movilidad-vias-y-tramos.sql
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
 * @brief Fixture: cuentas, una vía habilitada con dos tramos, una vía
 * cerrada y un hito.
 */
\ir fixtures/cuentas-rutinas.sql

/**
 * @brief Incluir fixtures/hitos-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/hitos-prueba.sql
INSERT INTO estado VALUES ('Test RP');
INSERT INTO municipio VALUES ('Test RP', 'Municipio A');
INSERT INTO via VALUES ('Test RP', 'Municipio A', 'Avenida Parada', 'avenida', 'asfalto', 'habilitada'),
                       ('Test RP', 'Municipio A', 'Calle Cerrada', 'calle', 'asfalto', 'cierre total por mantenimiento');
INSERT INTO via_modo VALUES ('Test RP', 'Municipio A', 'Avenida Parada', 'transporte público'),
                            ('Test RP', 'Municipio A', 'Calle Cerrada', 'a pie');
INSERT INTO tramo VALUES ('Test RP', 'Municipio A', 'Avenida Parada', 1, false, false),
                         ('Test RP', 'Municipio A', 'Avenida Parada', 2, false, false),
                         ('Test RP', 'Municipio A', 'Calle Cerrada', 1, false, false);
DO $$ BEGIN PERFORM pg_temp.crear_hitos('Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP'); END $$;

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
 * @brief Comprobar registro y consulta de paradas (HU-16.1 y HU-16.2).
 *
 * @scenario Registra RP-1 con equipamiento, horarios y ubicación; RP-2
 * reutiliza catálogos. Compara fichas, contadores y listados de V16, y
 * ensaya códigos, vías, tramos y otros atributos inválidos.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected Los datos y arreglos coinciden con las comparaciones del
 * bloque; los casos negativos se rechazan.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-paradas.sql
 */
CREATE PROCEDURE pg_temp.test_registrar_parada()
LANGUAGE plpgsql AS $$
DECLARE
    v_parada record;
BEGIN

    /**
     * @brief Criterios 2 a 6: datos, estado, equipamiento, ubicación,
     * tramo y horarios.
     */
    CALL sp_registrar_parada('RP-1', 'Estación Plaza', 'metro', 25.50, 'alta', 'activa', 4, 300,
                             ARRAY['vigilancia', 'taquilla'], 10.500000, -66.900000, 900.00,
                             'Test RP', 'Municipio A', 'Avenida Parada', 1,
                             ARRAY['sábado', 'lunes'], ARRAY['06:00', '05:30']::TIME[], ARRAY['22:00', '23:00']::TIME[]);
    SELECT * INTO v_parada FROM fn_consultar_parada('RP-1');
    IF v_parada IS NULL OR v_parada.nombre_parada <> 'Estación Plaza' OR v_parada.modalidad <> 'metro'
       OR v_parada.tarifa_basica <> 25.50 OR v_parada.nivel_adecuacion <> 'alta'
       OR v_parada.estado_parada <> 'activa' OR v_parada.frecuencia_paso <> 4 OR v_parada.aforo_maximo <> 300
       OR v_parada.equipamiento <> ARRAY['taquilla', 'vigilancia']::VARCHAR[]
       OR (v_parada.latitud, v_parada.longitud, v_parada.elevacion) <> (10.500000, -66.900000, 900.00)
       OR (v_parada.nombre_estado, v_parada.nombre_municipio, v_parada.nombre_via, v_parada.numero_tramo)
          <> ('Test RP', 'Municipio A', 'Avenida Parada', 1)
       OR v_parada.horarios <> '[{"dia": "lunes", "apertura": "05:30:00", "cierre": "23:00:00"},
                                 {"dia": "sábado", "apertura": "06:00:00", "cierre": "22:00:00"}]'::jsonb
       OR v_parada.hitos_cercanos <> '[]'::jsonb OR v_parada.rutas <> '[]'::jsonb THEN
        RAISE EXCEPTION 'La parada registrada no se consulta con sus datos: %', v_parada;
    END IF;

    /**
     * @brief Otra parada en la misma ubicación y con el mismo horario:
     * los catálogos se comparten.
     */
    CALL sp_registrar_parada('RP-2', 'Parada Plaza', 'autobús', 10, 'baja', 'activa', 10, 40,
                             ARRAY[]::VARCHAR[], 10.500000, -66.900000, 900.00,
                             'Test RP', 'Municipio A', 'Avenida Parada', 2,
                             ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);

    /**
     * @brief V16 cuenta las paradas de cada vía.
     */
    IF (SELECT paradas FROM fn_consultar_vias('Test RP', 'Municipio A') WHERE nombre_via = 'Avenida Parada') <> 2 THEN
        RAISE EXCEPTION 'V16 no cuenta las paradas de la vía';
    END IF;

    /**
     * @brief HU-16.2, criterio 1: las paradas de una vía con su estado.
     */
    IF (SELECT array_agg(codigo_terminal || '/' || estado_parada || '/' || numero_tramo ORDER BY codigo_terminal)
        FROM fn_consultar_paradas('Test RP', 'Municipio A', 'Avenida Parada'))
       <> ARRAY['RP-1/activa/1', 'RP-2/activa/2'] THEN
        RAISE EXCEPTION 'La consulta no devuelve las paradas de la vía';
    END IF;

    /**
     * @brief V16: sin vía, todas las paradas, con su vía, su tarifa, su
     * frecuencia y su aforo.
     */
    IF (SELECT array_agg(codigo_terminal || '/' || nombre_estado || '/' || nombre_municipio || '/' || nombre_via || '/'
                         || numero_tramo || '/' || tarifa_basica || '/' || frecuencia_paso || '/' || aforo_maximo
                         ORDER BY codigo_terminal)
        FROM fn_consultar_paradas(NULL, NULL, NULL) WHERE codigo_terminal IN ('RP-1', 'RP-2'))
       IS DISTINCT FROM ARRAY['RP-1/Test RP/Municipio A/Avenida Parada/1/25.50/4/300',
                              'RP-2/Test RP/Municipio A/Avenida Parada/2/10.00/10/40'] THEN
        RAISE EXCEPTION 'V16 no lista todas las paradas con su vía y su operación';
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_parada('No existe')) THEN
        RAISE EXCEPTION 'Se consultó una parada inexistente';
    END IF;

    /**
     * @brief Criterio 1: código oficial de terminal repetido.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-1', 'Otra', 'metro', 25, 'alta', 'activa', 4, 300,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se registró un código de terminal repetido (HU-16.1, criterio 1)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Criterio 6: la vía debe estar habilitada, y el tramo debe
     * existir.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Cerrada', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Calle Cerrada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se registró una parada en una vía cerrada (HU-16.1, criterio 6)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se registró una parada en un tramo
     * inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Sin tramo', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 9,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se registró una parada en un tramo inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief RR-104 y RR-105: listas y valores de la parada y su
     * equipamiento.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Tren', 'tren', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptó una modalidad fuera de la lista (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó una tarifa negativa (RR-104).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Gratis', 'autobús', -1, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptó una tarifa negativa (RR-104)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se aceptó un equipamiento fuera de la lista
     * (RR-105).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Wifi', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY['wifi'], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes'], ARRAY['05:30']::TIME[], ARRAY['23:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptó un equipamiento fuera de la lista (RR-105)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief RR-101: dos horarios del mismo día no se cruzan.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Cruce', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes', 'lunes'], ARRAY['05:00', '09:00']::TIME[], ARRAY['10:00', '12:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptaron horarios que se cruzan (RR-101)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Cada horario tiene día, apertura y cierre.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected invalid_parameter_value.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Incompleta', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['lunes', 'martes'], ARRAY['05:00']::TIME[], ARRAY['10:00']::TIME[]);
        RAISE EXCEPTION 'Se aceptaron horarios incompletos';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief RR-33: sin horarios, la parada no se confirma.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_registrar_parada('RP-3', 'Sin horario', 'autobús', 10, 'baja', 'activa', 10, 40,
                                 ARRAY[]::VARCHAR[], 10.5, -66.9, 900,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY[]::VARCHAR[], ARRAY[]::TIME[], ARRAY[]::TIME[]);
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION 'Se confirmó una parada sin horario (RR-33)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

/**
 * @brief Comprobar altas y bajas de hitos cercanos.
 *
 * @scenario Asocia Plaza RP a RP-1 y RP-2, consulta el arreglo de hitos
 * y quita la asociación de RP-2. Los intentos inválidos se aíslan en
 * subbloques.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected Las relaciones consultadas reflejan las asociaciones y su
 * eliminación.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-paradas.sql
 */
CREATE PROCEDURE pg_temp.test_hitos_cercanos()
LANGUAGE plpgsql AS $$
BEGIN
    CALL sp_agregar_hito_cercano('RP-1', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
    IF (SELECT hitos_cercanos FROM fn_consultar_parada('RP-1'))
       <> '[{"estado": "Test RP", "municipio": "Municipio A", "parroquia": "Parroquia A", "hito": "Plaza RP"}]'::jsonb THEN
        RAISE EXCEPTION 'El hito cercano no se consulta con la parada';
    END IF;

    /**
     * @brief Caso negativo: Se repitió un hito cercano.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_agregar_hito_cercano('RP-1', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
        RAISE EXCEPTION 'Se repitió un hito cercano';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo: Se asoció un hito inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation.
     */
    BEGIN
        CALL sp_agregar_hito_cercano('RP-1', 'Test RP', 'Municipio A', 'Parroquia A', 'No existe');
        RAISE EXCEPTION 'Se asoció un hito inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    CALL sp_agregar_hito_cercano('RP-2', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
    CALL sp_quitar_hito_cercano('RP-2', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
    IF (SELECT hitos_cercanos FROM fn_consultar_parada('RP-2')) <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El hito cercano no se quitó';
    END IF;

    /**
     * @brief Caso negativo: Se quitó un hito que no era cercano.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_quitar_hito_cercano('RP-2', 'Test RP', 'Municipio A', 'Parroquia A', 'Plaza RP');
        RAISE EXCEPTION 'Se quitó un hito que no era cercano';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar edición de una parada y restricciones de la vía.
 *
 * @scenario Cambia RP-1 por RP-10 y comprueba el resultado de la
 * consulta y la desaparición del código anterior. Cambia el estado de
 * la vía y ensaya cambios de la parada de acuerdo con el estado de esa
 * vía.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected Se conservan las relaciones esperadas y se rechazan los
 * cambios incompatibles.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-paradas.sql
 */
CREATE PROCEDURE pg_temp.test_modificar_parada()
LANGUAGE plpgsql AS $$
DECLARE
    v_parada record;
BEGIN

    /**
     * @brief Criterios 1 y 3: datos, estado, código, equipamiento,
     * ubicación, tramo y horarios.
     */
    CALL sp_modificar_parada('RP-1', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'en mantenimiento', 5, 350,
                             ARRAY['techo o marquesina'], 10.499000, -66.880000, 905.00,
                             'Test RP', 'Municipio A', 'Avenida Parada', 2,
                             ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
    SELECT * INTO v_parada FROM fn_consultar_parada('RP-10');
    IF v_parada IS NULL OR v_parada.nombre_parada <> 'Estación Plaza Venezuela' OR v_parada.tarifa_basica <> 30
       OR v_parada.nivel_adecuacion <> 'media' OR v_parada.estado_parada <> 'en mantenimiento'
       OR v_parada.frecuencia_paso <> 5 OR v_parada.aforo_maximo <> 350
       OR v_parada.equipamiento <> ARRAY['techo o marquesina']::VARCHAR[]
       OR (v_parada.latitud, v_parada.longitud, v_parada.elevacion) <> (10.499000, -66.880000, 905.00)
       OR v_parada.numero_tramo <> 2
       OR v_parada.horarios <> '[{"dia": "domingo", "apertura": "07:00:00", "cierre": "19:00:00"}]'::jsonb
       OR jsonb_array_length(v_parada.hitos_cercanos) <> 1 THEN
        RAISE EXCEPTION 'La parada no quedó con los datos modificados: %', v_parada;
    END IF;
    IF EXISTS (SELECT 1 FROM fn_consultar_parada('RP-1')) THEN
        RAISE EXCEPTION 'La parada sigue con su código anterior';
    END IF;

    /**
     * @brief Criterio 2: el código nuevo ya existe.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected unique_violation.
     */
    BEGIN
        CALL sp_modificar_parada('RP-10', 'RP-2', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 2,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Una parada tomó el código de otra (HU-16.3, criterio 2)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief Criterio 3: no se pasa a una vía que no está habilitada.
     *
     * @details Si la operación no es rechazada, RAISE EXCEPTION señala
     * el fallo del caso; el manejador revierte los cambios del
     * subbloque.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_modificar_parada('RP-10', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Calle Cerrada', 1,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Una parada pasó a una vía cerrada (HU-16.3, criterio 3)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Si la vía se cierra después, la parada se conserva y sus
     * otros datos se modifican (sección 8 de la spec).
     */
    CALL sp_modificar_via('Test RP', 'Municipio A', 'Avenida Parada', 'Test RP', 'Municipio A', 'Avenida Parada',
                          'avenida', 'asfalto', 'cierre total por mantenimiento', ARRAY['transporte público']);
    CALL sp_modificar_parada('RP-10', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                             ARRAY['techo o marquesina'], 10.499, -66.88, 905,
                             'Test RP', 'Municipio A', 'Avenida Parada', 2,
                             ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
    IF (SELECT estado_parada FROM fn_consultar_parada('RP-10')) <> 'activa' THEN
        RAISE EXCEPTION 'No se modificó una parada cuya vía se cerró después';
    END IF;

    /**
     * @brief Caso negativo: Una parada cambió de tramo en una vía
     * cerrada (HU-16.3, criterio 3).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected check_violation.
     */
    BEGIN
        CALL sp_modificar_parada('RP-10', 'RP-10', 'Estación Plaza Venezuela', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Una parada cambió de tramo en una vía cerrada (HU-16.3, criterio 3)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    CALL sp_modificar_via('Test RP', 'Municipio A', 'Avenida Parada', 'Test RP', 'Municipio A', 'Avenida Parada',
                          'avenida', 'asfalto', 'habilitada', ARRAY['transporte público']);

    /**
     * @brief Caso negativo: Se modificó una parada inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_modificar_parada('No existe', 'No existe', 'X', 'metro', 30, 'media', 'activa', 5, 350,
                                 ARRAY[]::VARCHAR[], 10.499, -66.88, 905,
                                 'Test RP', 'Municipio A', 'Avenida Parada', 1,
                                 ARRAY['domingo'], ARRAY['07:00']::TIME[], ARRAY['19:00']::TIME[]);
        RAISE EXCEPTION 'Se modificó una parada inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    SET CONSTRAINTS ALL IMMEDIATE;
    SET CONSTRAINTS ALL DEFERRED;
END;
$$;

/**
 * @brief Comprobar eliminación y bloqueos de vías o tramos.
 *
 * @scenario Elimina RP-2 y contrasta el listado. Ensaya la eliminación
 * de objetos de movilidad referenciados por RP-10 y verifica los
 * diagnósticos que exige el bloque.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected La parada libre se elimina y las dependencias de RP-10 se
 * protegen.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-paradas.sql
 */
CREATE PROCEDURE pg_temp.test_eliminar_parada()
LANGUAGE plpgsql AS $$
DECLARE
    v_clave TEXT;
    v_mensaje TEXT;
BEGIN

    /**
     * @brief Caso negativo: Se eliminó un tramo con paradas (HU-35.4,
     * criterio 2).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation. El
     * manejador también comprueba los diagnósticos de la excepción
     * según las condiciones siguientes.
     */
    BEGIN
        CALL sp_eliminar_tramo('Test RP', 'Municipio A', 'Avenida Parada', 2);
        RAISE EXCEPTION 'Se eliminó un tramo con paradas (HU-35.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_esta_en_tramo' OR v_mensaje NOT LIKE '%paradas%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    /**
     * @brief Caso negativo: Se eliminó una vía con paradas (HU-15.4,
     * criterio 2).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation. El
     * manejador también comprueba los diagnósticos de la excepción
     * según las condiciones siguientes.
     */
    BEGIN
        CALL sp_eliminar_via('Test RP', 'Municipio A', 'Avenida Parada');
        RAISE EXCEPTION 'Se eliminó una vía con paradas (HU-15.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_esta_en_tramo' OR v_mensaje NOT LIKE '%paradas%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;

    /**
     * @brief HU-16.4, criterio 1: sin rutas, la parada se elimina con
     * sus datos.
     */
    CALL sp_eliminar_parada('RP-2');
    IF EXISTS (SELECT 1 FROM fn_consultar_parada('RP-2')) THEN
        RAISE EXCEPTION 'La parada no se eliminó';
    END IF;

    /**
     * @brief Caso negativo: Se eliminó una parada inexistente.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected no_data_found.
     */
    BEGIN
        CALL sp_eliminar_parada('RP-2');
        RAISE EXCEPTION 'Se eliminó una parada inexistente';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar la dependencia de una parada utilizada por una ruta.
 *
 * @scenario Consulta RP-10 y exige un elemento JSONB para Ruta RP en
 * orden 1. Intenta eliminar la parada y comprueba
 * fk_usa_parada_transporte y la presencia de ruta en el mensaje.
 *
 * @pre Los datos preparados por el script y los casos previos deben
 * estar disponibles en la misma sesión.
 *
 * @expected La consulta devuelve la ruta y el intento de eliminación es
 * rechazado.
 *
 * @exception raise_exception Si falla una comprobación explícita o se
 * admite una operación que debía rechazarse.
 *
 * @security Procedimiento temporal de ensayo ejecutado como
 * rol_administrador mediante el GRANT posterior; no es una rutina de
 * producción.
 *
 * @see database/03_reglas/movilidad-paradas.sql
 */
CREATE PROCEDURE pg_temp.test_parada_en_ruta()
LANGUAGE plpgsql AS $$
DECLARE
    v_clave TEXT;
    v_mensaje TEXT;
BEGIN
    IF (SELECT rutas FROM fn_consultar_parada('RP-10'))
       <> '[{"estado": "Test RP", "municipio": "Municipio A", "ruta": "Ruta RP", "orden": 1}]'::jsonb THEN
        RAISE EXCEPTION 'La ruta asociada no se consulta con la parada';
    END IF;

    /**
     * @brief Caso negativo: Se eliminó una parada de una ruta (HU-16.4,
     * criterio 2).
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected foreign_key_violation OR restrict_violation. El
     * manejador también comprueba los diagnósticos de la excepción
     * según las condiciones siguientes.
     */
    BEGIN
        CALL sp_eliminar_parada('RP-10');
        RAISE EXCEPTION 'Se eliminó una parada de una ruta (HU-16.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME, v_mensaje = MESSAGE_TEXT;
        IF v_clave <> 'fk_usa_parada_transporte' OR v_mensaje NOT LIKE '%ruta%' THEN
            RAISE EXCEPTION 'Rechazo inesperado: % (%)', v_mensaje, v_clave;
        END IF;
    END;
END;
$$;

/**
 * @brief Caso: privilegios efectivos (contrato de seguridad, sección
 * 5). Solo rol_administrador ejecuta cada rutina, y cada una comprueba
 * la cuenta con fn_administrador_actual(): así un GRANT de más o una
 * rutina sin esa comprobación no pasan inadvertidos.
 */
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_total INTEGER := 0;
BEGIN
    FOR v_rutina IN SELECT p.oid::regprocedure FROM pg_proc p
                    WHERE p.pronamespace = 'rutasvzla'::regnamespace
                      AND p.proname = ANY (ARRAY['sp_registrar_parada',
                                         'fn_consultar_paradas',
                                         'fn_consultar_parada',
                                         'sp_modificar_parada',
                                         'sp_agregar_hito_cercano',
                                         'sp_quitar_hito_cercano',
                                         'sp_eliminar_parada']) LOOP
        v_total := v_total + 1;
        IF NOT has_function_privilege('rol_administrador', v_rutina, 'EXECUTE') THEN
            RAISE EXCEPTION 'rol_administrador no puede ejecutar %', v_rutina;
        END IF;
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') THEN
                RAISE EXCEPTION '% puede ejecutar %', v_rol, v_rutina;
            END IF;
        END LOOP;
        IF (SELECT p.prosrc FROM pg_proc p WHERE p.oid = v_rutina) NOT LIKE '%PERFORM fn_administrador_actual();%' THEN
            RAISE EXCEPTION '% no comprueba la cuenta del administrador', v_rutina;
        END IF;
    END LOOP;
    IF v_total <> 7 THEN
        RAISE EXCEPTION 'Se esperaban 7 rutinas y hay %', v_total;
    END IF;
END
$$;

/**
 * @brief Ejecutar los casos como la aplicación: app_rv_admin con el rol
 * y la cuenta del administrador. rv_owner no da EXECUTE a PUBLIC por
 * defecto (00_esquema.sql): los casos se conceden al rol que los
 * ejecuta.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_parada() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_hitos_cercanos() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_modificar_parada() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_eliminar_parada() TO rol_administrador;

/**
 * @brief Conceder EXECUTE al rol que ejecuta el auxiliar de prueba.
 *
 * @security La concesión es transaccional y corresponde a una rutina
 * temporal, no amplía de forma permanente los privilegios de
 * aplicación.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_parada_en_ruta() TO rol_administrador;
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;

/**
 * @brief Establecer el contexto de identidad del caso.
 *
 * @details El tercer argumento true limita la configuración a la
 * transacción. La identidad y el rol efectivo son condiciones
 * distintas.
 */
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset
CALL pg_temp.test_registrar_parada();
CALL pg_temp.test_hitos_cercanos();
CALL pg_temp.test_modificar_parada();
CALL pg_temp.test_eliminar_parada();

/**
 * @brief La ruta de la parada la registra rutas-gestion: se inserta
 * como dueño, sin pasar por sus rutinas. Desde aquí no se confirman
 * restricciones: la ruta está incompleta.
 */
RESET SESSION AUTHORIZATION;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;
INSERT INTO ruta_turistica VALUES ('Test RP', 'Municipio A', 'Ruta RP', 60, '09:00', 'baja');
INSERT INTO ruta_fija VALUES ('Test RP', 'Municipio A', 'Ruta RP');
INSERT INTO usa VALUES ('RP-10', 'Test RP', 'Municipio A', 'Ruta RP', 1);
RESET ROLE;

/**
 * @brief Adoptar la identidad técnica app_rv_admin.
 *
 * @security La autorización de sesión condiciona los roles que se
 * pueden asumir después. No se abre una conexión independiente.
 */
SET SESSION AUTHORIZATION app_rv_admin;

/**
 * @brief Adoptar rol_administrador para el caso funcional.
 *
 * @security El rol efectivo determina los privilegios; app.id_cuenta
 * identifica al actor en las rutinas cuando corresponde.
 */
SET LOCAL ROLE rol_administrador;
CALL pg_temp.test_parada_en_ruta();

/**
 * @brief Caso: solo el administrador ejecuta las rutinas.
 */
RESET SESSION AUTHORIZATION;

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
DO $$
BEGIN

    /**
     * @brief Caso negativo: El rol de visitante eliminó una parada.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        CALL sp_eliminar_parada('RP-10');
        RAISE EXCEPTION 'El rol de visitante eliminó una parada';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo: El rol de visitante consultó una parada con
     * las rutinas del administrador.
     *
     * @details El mensaje citado es el fallo del ensayo si la operación
     * indebida se admite; el subbloque revierte sus cambios al capturar
     * el error.
     *
     * @expected insufficient_privilege.
     */
    BEGIN
        PERFORM * FROM fn_consultar_parada('RP-10');
        RAISE EXCEPTION 'El rol de visitante consultó una parada con las rutinas del administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END
$$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: movilidad-paradas (rutinas de HU-16)'