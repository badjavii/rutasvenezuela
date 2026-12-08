-- ============================================================
/**
 * @file database/tests/guias-contrataciones-rutinas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Verifica las rutinas de gestión de guías, adscripciones y
 * contratación (HU-28, HU-29 y VA-3).
 *
 * @spec SDD-MR-01
 *
 * @test Verifica las rutinas de gestión de guías, adscripciones y
 * contratación (HU-28, HU-29 y VA-3).
 *
 * @scenario Prepara dos rutas fijas y una dinámica; utiliza tres
 * procedimientos auxiliares para el alta y adscripción, la contratación
 * por visitante y la modificación y eliminación administrativa.
 * Comprueba nueve firmas, sus privilegios, el hash y las relaciones
 * resultantes; añade actividad por credenciales validadas para V18.
 *
 * @expected Las operaciones válidas conservan identidades y
 * referencias; se rechazan guías, zonas, rutas y solicitudes
 * incompatibles. Las cuentas técnicas se limitan al rol de cada
 * operación.
 *
 * @fixture fixtures/cuentas-rutinas.sql, fixtures/hitos-prueba.sql
 *
 * @restriction RR-37, RR-38, RR-40, RR-41, RR-43, RR-61, RR-116,
 * RR-117, RR-118
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe poder cambiar SESSION
 * AUTHORIZATION y asumir los roles indicados.
 *
 * @details Los casos negativos se aíslan mediante bloques EXCEPTION. Se
 * comprueba el tipo de error, su mensaje o la restricción según el
 * manejador original; una excepción de ensayo indica que una operación
 * indebida no fue rechazada.
 *
 * @transaction Los bloques BEGIN y ROLLBACK delimitan el ensayo. SET
 * CONSTRAINTS ALL IMMEDIATE comprueba las restricciones diferidas en
 * los puntos explícitos; ROLLBACK no equivale a confirmar la
 * transacción.
 *
 * @security Los datos de ensayo son ficticios. La preparación directa
 * bajo rv_owner y las llamadas bajo roles funcionales, cuando existen,
 * son contextos distintos; no se conceden permisos permanentes.
 *
 * @note La inspección de prosrc verifica patrones textuales, no
 * constituye una demostración general del flujo de autorización. En la
 * última fase se preparan credenciales incompletas para probar el
 * contador y la protección de eliminación; se revierte sin una nueva
 * comprobación general de restricciones diferidas.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see specs/mobility-routes/guias-contrataciones/spec.md
 *
 * @see database/03_reglas/guias-contrataciones.sql
 *
 * @see database/04_seguridad/guias-contrataciones.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Delimita el contexto de prueba y permite revertirlo al final
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario de la base de datos.
 *
 * @security La preparación e inspección inicial se realizan con
 * rv_owner, no con los privilegios de los actores de aplicación.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y conserva el orden de los demás esquemas
 * de la sentencia. El ajuste LOCAL termina con la transacción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Preparar las identidades y el territorio.
 *
 * @details Los fixtures proporcionan administrador, visitante y
 * constructor temporal de hitos. Se crean dos municipios, cuatro hitos
 * y tres rutas; se fuerza la integridad antes de ejecutar las rutinas.
 */
\ir fixtures/cuentas-rutinas.sql

/**
 * @brief Incluir el fixture fixtures/hitos-prueba.sql.
 *
 * @details El metacomando de psql resuelve la ruta respecto al archivo
 * consumidor y ejecuta su contenido en la sesión y transacción
 * actuales.
 */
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

/**
 * @brief Construir una zona territorial de ensayo.
 *
 * @details jsonb_build_object fija el estado Test GCR y toma el
 * municipio solicitado. Permite construir los arreglos de zonas de los
 * procedimientos de guía.
 *
 * @expected Objeto con las claves estado y municipio.
 *
 * @param p_municipio Nombre del municipio (TEXT).
 *
 * @return JSONB con estado Test GCR y municipio p_municipio.
 *
 * @security Función auxiliar de sesión; se concede EXECUTE a
 * rol_administrador.
 */
CREATE FUNCTION pg_temp.zona(p_municipio text) RETURNS jsonb
LANGUAGE sql AS $$ SELECT jsonb_build_object('estado', 'Test GCR', 'municipio', p_municipio) $$;
GRANT EXECUTE ON FUNCTION pg_temp.zona(text) TO rol_administrador;

/**
 * @brief Comprobar el registro, consulta y adscripción de guías.
 *
 * @details Registra G1 en A y G2 en A y B con sus idiomas y
 * especialidades. Comprueba las fichas y los listados, prueba entradas
 * inválidas y asigna G1 a Ruta A y G2 a ambas rutas fijas.
 *
 * @expected Las consultas coinciden con los datos y los intentos
 * inválidos generan los errores esperados.
 *
 * @pre Ejecutar con rol_administrador y app.id_cuenta del administrador
 * de ensayo.
 *
 * @see sp_registrar_guia
 *
 * @see sp_adscribir_guia
 *
 * @see fn_consultar_guias
 *
 * @see fn_consultar_guia
 */
CREATE PROCEDURE pg_temp.test_registrar_y_adscribir()
LANGUAGE plpgsql AS $$
DECLARE
    v_guia record;
BEGIN

    /**
     * @brief HU-29.1, criterios 1 a 3: identificador, datos, listas y
     * contraseña.
     */
    CALL sp_registrar_guia('RTN-G1', 'LIC-1', 'Guía de turismo', 5, 20.00, 'clave-del-guia-1',
                           ARRAY['español', 'inglés'], ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
    CALL sp_registrar_guia('RTN-G2', 'LIC-2', 'Baquiano', 10, 15.00, 'clave-del-guia-2',
                           ARRAY['español'], ARRAY['naturaleza', 'montaña'],
                           jsonb_build_array(pg_temp.zona('Municipio A'), pg_temp.zona('Municipio B')));

    /**
     * @brief HU-29.2, criterio 1: el listado.
     */
    SELECT * INTO v_guia FROM fn_consultar_guias() WHERE rtn = 'RTN-G1';
    IF v_guia IS NULL OR v_guia.tarifa_horaria <> 20.00
       OR v_guia.idiomas <> ARRAY['español', 'inglés']::VARCHAR[] THEN
        RAISE EXCEPTION 'El guía no se lista con sus datos: %', v_guia;
    END IF;

    /**
     * @brief HU-29.2, criterio 2: todos sus datos.
     */
    SELECT * INTO v_guia FROM fn_consultar_guia('RTN-G2', 'LIC-2');
    IF v_guia.acreditacion <> 'Baquiano' OR v_guia.anios_trayectoria <> 10
       OR v_guia.especialidades <> ARRAY['montaña', 'naturaleza']::VARCHAR[]
       OR jsonb_array_length(v_guia.zonas) <> 2 OR v_guia.rutas <> '[]'::jsonb THEN
        RAISE EXCEPTION 'El detalle del guía no coincide: %', v_guia;
    END IF;

    /**
     * @brief HU-29.1, criterio 1: la combinación RTN y licencia
     * repetida.
     */
    BEGIN
        CALL sp_registrar_guia('RTN-G1', 'LIC-1', 'Otro', 1, 10.00, 'otra-clave', ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía repetido';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief RR-38: sin idiomas; RR-40: sin zonas; RR-116: tarifa no
     * positiva.
     */
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, 'clave-nueve', ARRAY[]::VARCHAR[],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía sin idiomas (RR-38)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * registró un guía sin zonas (RR-40)».
     *
     * @expected check_violation.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, 'clave-nueve', ARRAY['español'],
                               ARRAY['historia'], '[]'::jsonb);
        RAISE EXCEPTION 'Se registró un guía sin zonas (RR-40)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * registró un guía con tarifa cero (RR-116)».
     *
     * @expected check_violation.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 0, 'clave-nueve', ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía con tarifa cero (RR-116)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Una zona que no existe.
     */
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, 'clave-nueve', ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('No existe')));
        RAISE EXCEPTION 'Se registró un guía en una zona inexistente';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Sin contraseña no hay cuenta (criterio 3).
     */
    BEGIN
        CALL sp_registrar_guia('RTN-G9', 'LIC-9', 'Guía', 1, 10.00, NULL, ARRAY['español'],
                               ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se registró un guía sin contraseña';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;

    /**
     * @brief HU-28, criterio 1: uno o más guías en una ruta fija. La
     * ficha de la ruta con sus guías (criterio 4) es
     * fn_consultar_ruta_fija, de rutas-gestion.
     */
    CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A');
    CALL sp_adscribir_guia('RTN-G2', 'LIC-2', 'Test GCR', 'Municipio A', 'Ruta A');
    CALL sp_adscribir_guia('RTN-G2', 'LIC-2', 'Test GCR', 'Municipio B', 'Ruta B');
    IF (SELECT rutas -> 0 ->> 'nombre_ruta' FROM fn_consultar_guia('RTN-G1', 'LIC-1')) <> 'Ruta A' THEN
        RAISE EXCEPTION 'El detalle del guía no muestra su ruta';
    END IF;
    IF (SELECT jsonb_array_length(rutas) FROM fn_consultar_guia('RTN-G2', 'LIC-2')) <> 2 THEN
        RAISE EXCEPTION 'El detalle del guía no muestra sus rutas';
    END IF;

    /**
     * @brief RR-117: la ruta está fuera de las zonas del guía.
     */
    BEGIN
        CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio B', 'Ruta B');
        RAISE EXCEPTION 'Se adscribió un guía fuera de sus zonas (RR-117)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief HU-28, criterio 2: solo guías registrados; y solo rutas
     * fijas.
     */
    BEGIN
        CALL sp_adscribir_guia('RTN-NO', 'LIC-NO', 'Test GCR', 'Municipio A', 'Ruta A');
        RAISE EXCEPTION 'Se adscribió un guía no registrado (HU-28, criterio 2)';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * adscribió un guía a una ruta dinámica».
     *
     * @expected foreign_key_violation.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta Dinámica');
        RAISE EXCEPTION 'Se adscribió un guía a una ruta dinámica';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * adscribió dos veces el mismo guía».
     *
     * @expected unique_violation.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_adscribir_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A');
        RAISE EXCEPTION 'Se adscribió dos veces el mismo guía';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar consulta y contratación desde el visitante.
 *
 * @details Consulta los guías de A y B, rechaza la ruta dinámica y
 * contrata G1 en Ruta A para el 20 de diciembre de 2026. Contrasta que
 * no se contrate al guía en B ni en la ruta dinámica.
 *
 * @expected Número de contratación no nulo y rechazo de los casos
 * inválidos.
 *
 * @pre Los guías y las adscripciones deben existir; identidad V-RUT.
 *
 * @see fn_consultar_guias_ruta
 *
 * @see sp_contratar_guia
 */
CREATE PROCEDURE pg_temp.test_contratar()
LANGUAGE plpgsql AS $$
DECLARE
    v_guia record;
    v_nro INTEGER;
BEGIN

    /**
     * @brief Criterio 1: los guías de la ruta fija con idiomas,
     * especialidades y tarifa.
     */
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

    /**
     * @brief Criterio 3: queda registrada con el visitante, el guía, la
     * ruta y la fecha.
     */
    CALL sp_contratar_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A', '2026-12-20', v_nro);
    IF v_nro IS NULL THEN
        RAISE EXCEPTION 'La contratación no devolvió su número';
    END IF;

    /**
     * @brief Criterio 2 (RR-118): solo guías adscritos a esa ruta.
     */
    BEGIN
        CALL sp_contratar_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio B', 'Ruta B', '2026-12-20', v_nro);
        RAISE EXCEPTION 'Se contrató un guía que no está adscrito a la ruta (RR-118)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Solo rutas fijas (RR-43).
     */
    BEGIN
        CALL sp_contratar_guia('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta Dinámica', '2026-12-20', v_nro);
        RAISE EXCEPTION 'Se contrató un guía para una ruta dinámica (RR-43)';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Comprobar edición, retiro de adscripción y eliminación.
 *
 * @details Cambia la clave de G2 y conserva sus rutas. Rechaza
 * duplicados y pérdida de zonas. Retira adscripciones antes de eliminar
 * G2; G1 conserva su contratación y no puede eliminarse.
 *
 * @expected Se preservan las referencias y se rechazan los casos de
 * inexistencia o dependencia.
 *
 * @pre Ejecutar después de registrar y contratar, con identidad
 * administrativa.
 *
 * @see sp_modificar_guia
 *
 * @see sp_quitar_adscripcion
 *
 * @see sp_eliminar_guia
 */
CREATE PROCEDURE pg_temp.test_modificar_y_eliminar()
LANGUAGE plpgsql AS $$
DECLARE
    v_guia record;
BEGIN

    /**
     * @brief HU-29.3, criterio 1: cualquier dato, incluso el
     * identificador.
     */
    CALL sp_modificar_guia('RTN-G2', 'LIC-2', 'RTN-G2B', 'LIC-2B', 'Baquiano comunitario', 11, 18.50, NULL,
                           ARRAY['español', 'portugués'], ARRAY['montaña'],
                           jsonb_build_array(pg_temp.zona('Municipio A'), pg_temp.zona('Municipio B')));
    SELECT * INTO v_guia FROM fn_consultar_guia('RTN-G2B', 'LIC-2B');
    IF v_guia.tarifa_horaria <> 18.50 OR v_guia.idiomas <> ARRAY['español', 'portugués']::VARCHAR[]
       OR jsonb_array_length(v_guia.rutas) <> 2 THEN
        RAISE EXCEPTION 'El guía no quedó modificado o perdió sus rutas: %', v_guia;
    END IF;

    /**
     * @brief HU-29.3, criterio 2: la combinación de otro guía.
     */
    BEGIN
        CALL sp_modificar_guia('RTN-G2B', 'LIC-2B', 'RTN-G1', 'LIC-1', 'Baquiano', 11, 18.50, NULL,
                               ARRAY['español'], ARRAY['montaña'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se cambió el identificador por el de otro guía (HU-29.3, criterio 2)';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;

    /**
     * @brief RR-117: quitar la zona de una ruta adscrita.
     */
    BEGIN
        CALL sp_modificar_guia('RTN-G2B', 'LIC-2B', 'RTN-G2B', 'LIC-2B', 'Baquiano', 11, 18.50, NULL,
                               ARRAY['español'], ARRAY['montaña'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se quitó la zona de una ruta adscrita (RR-117)';
    EXCEPTION WHEN check_violation THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * modificó un guía que no existe».
     *
     * @expected no_data_found.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_modificar_guia('RTN-NO', 'LIC-NO', 'RTN-NO', 'LIC-NO', 'Guía', 1, 10.00, NULL,
                               ARRAY['español'], ARRAY['historia'], jsonb_build_array(pg_temp.zona('Municipio A')));
        RAISE EXCEPTION 'Se modificó un guía que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;

    /**
     * @brief HU-29.4, criterio 2: adscrito a rutas, no se elimina.
     */
    BEGIN
        CALL sp_eliminar_guia('RTN-G2B', 'LIC-2B');
        RAISE EXCEPTION 'Se eliminó un guía adscrito a rutas (HU-29.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%rutas%' THEN
            RAISE EXCEPTION 'El mensaje no dice que el guía tiene rutas: %', SQLERRM;
        END IF;
    END;

    /**
     * @brief HU-28, criterio 3: quitar la adscripción; HU-29.4,
     * criterio 1: entonces se elimina.
     */
    CALL sp_quitar_adscripcion('RTN-G2B', 'LIC-2B', 'Test GCR', 'Municipio A', 'Ruta A');
    CALL sp_quitar_adscripcion('RTN-G2B', 'LIC-2B', 'Test GCR', 'Municipio B', 'Ruta B');

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * quitó una adscripción que no existe».
     *
     * @expected no_data_found.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_quitar_adscripcion('RTN-G2B', 'LIC-2B', 'Test GCR', 'Municipio B', 'Ruta B');
        RAISE EXCEPTION 'Se quitó una adscripción que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
    CALL sp_eliminar_guia('RTN-G2B', 'LIC-2B');
    IF EXISTS (SELECT 1 FROM fn_consultar_guias() WHERE rtn = 'RTN-G2B') THEN
        RAISE EXCEPTION 'El guía no se eliminó';
    END IF;

    /**
     * @brief V18: la zona por municipio y la actividad que impide
     * eliminarlo (HU-29.2 y HU-29.4).
     */
    SELECT * INTO v_guia FROM fn_consultar_guias() WHERE rtn = 'RTN-G1';
    IF v_guia.municipios IS DISTINCT FROM jsonb_build_array(pg_temp.zona('Municipio A')) OR v_guia.rutas <> 1
       OR v_guia.contrataciones < 1 OR v_guia.experiencias <> 0 THEN
        RAISE EXCEPTION 'V18 no lista la zona y la actividad del guía: %', v_guia;
    END IF;

    /**
     * @brief HU-29.4, criterio 2: con contrataciones tampoco, aunque ya
     * no esté adscrito.
     */
    CALL sp_quitar_adscripcion('RTN-G1', 'LIC-1', 'Test GCR', 'Municipio A', 'Ruta A');

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * eliminó un guía con contrataciones (HU-29.4, criterio 2)».
     *
     * @expected foreign_key_violation OR restrict_violation. El mensaje
     * debe coincidir con el patrón %contrataciones%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_eliminar_guia('RTN-G1', 'LIC-1');
        RAISE EXCEPTION 'Se eliminó un guía con contrataciones (HU-29.4, criterio 2)';
    EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
        IF SQLERRM NOT LIKE '%contrataciones%' THEN
            RAISE EXCEPTION 'El mensaje no dice que el guía tiene contrataciones: %', SQLERRM;
        END IF;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * eliminó un guía que no existe».
     *
     * @expected no_data_found.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        CALL sp_eliminar_guia('RTN-NO', 'LIC-NO');
        RAISE EXCEPTION 'Se eliminó un guía que no existe';
    EXCEPTION WHEN no_data_found THEN NULL;
    END;
END;
$$;

/**
 * @brief Caso: privilegios efectivos (contrato de seguridad, sección
 * 5). Cada rutina la ejecuta solo su rol y comprueba la cuenta con la
 * función de identidad de ese rol.
 */
DO $$
DECLARE
    v_rutina regprocedure;
    v_rol TEXT;
    v_propio TEXT;
    v_identidad TEXT;
    v_fuente TEXT;
    v_total INTEGER := 0;
BEGIN

    /**
     * @brief Inspeccionar las firmas y los permisos efectivos.
     *
     * @details pg_proc identifica las rutinas por OID y regprocedure.
     * Se comparan los siete roles con el rol esperado de cada firma;
     * además se busca una llamada de identidad en prosrc.
     *
     * @expected Nueve rutinas, permisos esperados y patrón textual de
     * identidad presente.
     */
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

/**
 * @brief Habilitar los auxiliares para ejecutar los casos con roles
 * funcionales.
 *
 * @details La concesión de los auxiliares es temporal dentro de la
 * transacción. Los procedimientos son invocadores y ejercitan las
 * rutinas bajo los roles concedidos.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.test_registrar_y_adscribir(), pg_temp.test_modificar_y_eliminar()
    TO rol_administrador;
GRANT EXECUTE ON PROCEDURE pg_temp.test_contratar() TO rol_visitante;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset

/**
 * @brief Ejecutar el alta y las adscripciones.
 *
 * @details Se utiliza app_rv_admin, rol_administrador y el
 * identificador de la cuenta administrativa de ensayo.
 */
CALL pg_temp.test_registrar_y_adscribir();
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visit_id', true) \gset

/**
 * @brief Ejecutar la contratación y validar su integridad.
 *
 * @details Se adopta app_rv y rol_visitante. Las restricciones se
 * fuerzan antes de retirar la adscripción; esto permite distinguir el
 * contrato al contratar de la persistencia histórica posterior.
 */
CALL pg_temp.test_contratar();

/**
 * @brief La contratación se confirma antes de quitar la adscripción,
 * como en la aplicación: RR-118 se verifica al contratar, no después
 * (sección 8).
 */
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset

/**
 * @brief Ejecutar la modificación y eliminación administrativas.
 *
 * @details Se vuelve al login administrativo y se restaura
 * app.id_cuenta. Los casos dependen de las adscripciones y de la
 * contratación anterior.
 */
CALL pg_temp.test_modificar_y_eliminar();

/**
 * @brief Con el rol de visitante, la cuenta de un administrador no es
 * un visitante.
 */
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
DO $$

/**
 * @brief Caso negativo de integridad o autorización.
 *
 * @scenario El caso falla si se alcanza el mensaje de ensayo: «Una
 * cuenta de administrador consultó como visitante».
 *
 * @expected insufficient_privilege.
 *
 * @details El manejador acepta el error indicado; si no ocurre, RAISE
 * EXCEPTION hace fallar el caso. Las operaciones del subbloque con
 * excepción se revierten.
 */
BEGIN
    PERFORM * FROM fn_consultar_guias_ruta('Test GCR', 'Municipio A', 'Ruta A');
    RAISE EXCEPTION 'Una cuenta de administrador consultó como visitante';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

/**
 * @brief Al confirmar, las reglas diferidas siguen cumpliéndose.
 */
SET CONSTRAINTS ALL IMMEDIATE;
RESET SESSION AUTHORIZATION;

/**
 * @brief La contraseña se guarda con bcrypt, nunca en claro (HU-29.1,
 * criterio 3), y la contratación quedó con el visitante, el guía, la
 * ruta y la fecha (VA-3, criterio 3).
 */
SET LOCAL ROLE rv_owner;
DO $$
BEGIN

    /**
     * @brief Inspeccionar el hash almacenado y la contratación.
     *
     * @details El prefijo $2 y la comparación con crypt usando el hash
     * guardado comprueban el bcrypt de G1. El JOIN de las tres
     * asociaciones verifica visitante, guía, ruta y fecha. Se
     * inspecciona también que no quede la asociación cuenta_guia de G2.
     *
     * @expected Se encuentran el hash y la contratación esperados; no
     * queda la asociación de G2.
     */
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

    /**
     * @brief Eliminar un guía elimina también su cuenta (sección 8,
     * RR-61).
     */
    IF EXISTS (SELECT 1 FROM cuenta_guia WHERE rtn LIKE 'RTN-G2%') THEN
        RAISE EXCEPTION 'Quedó la cuenta del guía eliminado';
    END IF;
END
$$;

/**
 * @brief V18: las credenciales que el guía validó (valida, de Valeria)
 * cuentan en su actividad y también impiden eliminarlo (HU-29.4,
 * criterio 2).
 */
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true) \gset

/**
 * @brief Preparar un guía con actividad de validación.
 *
 * @details G3 se registra sin adscripciones ni contratos. El
 * propietario vincula una credencial canjeada a G3 y otra a G1 para
 * comprobar el listado V18 y la protección por valida.
 *
 * @expected Cada guía tiene una validación; G3 no se elimina mientras
 * siga referenciado.
 */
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

    /**
     * @brief Contrastar el contador de credenciales validadas.
     *
     * @details array_agg ordena las parejas RTN/validaciones para
     * comparar el conjunto exacto de dos guías. El intento de eliminar
     * G3 comprueba una infracción referencial y el mensaje sobre
     * credenciales validadas.
     *
     * @expected RTN-G1/1 y RTN-G3/1; el borrado falla.
     */
    IF (SELECT array_agg(rtn || '/' || validaciones ORDER BY rtn) FROM fn_consultar_guias() WHERE rtn IN ('RTN-G1', 'RTN-G3'))
       IS DISTINCT FROM ARRAY['RTN-G1/1', 'RTN-G3/1'] THEN
        RAISE EXCEPTION 'V18 no cuenta las credenciales que validó cada guía';
    END IF;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * eliminó un guía con credenciales validadas (HU-29.4, criterio
     * 2)».
     *
     * @expected foreign_key_violation OR restrict_violation. El mensaje
     * debe coincidir con el patrón %credenciales validadas%.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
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

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;
\echo 'OK: guias-contrataciones (rutinas de HU-28, HU-29 y VA-3)'