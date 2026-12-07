-- ============================================================
/**
 * @file database/tests/evaluaciones-consulta.sql
 *
 * @brief Verifica la consulta de valoraciones de rutas y el aislamiento
 * de su visibilidad (HU-06, C1 a C4).
 *
 * @spec SDD-AC-05
 *
 * @test Verifica la consulta de valoraciones de rutas y el aislamiento
 * de su visibilidad (HU-06, C1 a C4).
 *
 * @scenario Carga dos reseñas de una ruta dinámica pública y una de
 * hito. Construye una ruta fija homónima en otro municipio y consulta
 * como V-2, que no es autor de las valoraciones. Contrasta identidad
 * ajena, permiso de comercio y visibilidad privada.
 *
 * @expected La ruta pública devuelve dos valoraciones de un autor y el
 * detalle esperado; la homónima no tiene valoraciones. Se rechazan la
 * ruta inexistente, la identidad ajena y la ruta privada de otro
 * visitante.
 *
 * @fixture fixtures/rutas-valoraciones-base.sql,
 * fixtures/valoraciones-ruta-prueba.sql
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
 * @note La prueba del permiso de comercio inspecciona EXECUTE; no
 * intenta ejecutar la función con ese rol. El cambio a privada es una
 * actualización directa de preparación, no una prueba del procedimiento
 * de edición.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/03_reglas/evaluaciones-consulta.sql
 *
 * @see database/04_seguridad/evaluaciones-consulta.sql
 *
 * @see specs/actors-commerce/evaluaciones-consulta/spec.md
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
SET LOCAL search_path = rutasvzla, pg_temp;

/**
 * @brief Incluir el fixture fixtures/rutas-valoraciones-base.sql.
 *
 * @details El metacomando de psql resuelve la ruta respecto al archivo
 * consumidor y ejecuta su contenido en la sesión y transacción
 * actuales.
 */
\ir fixtures/rutas-valoraciones-base.sql

/**
 * @brief Incluir el fixture fixtures/valoraciones-ruta-prueba.sql.
 *
 * @details El metacomando de psql resuelve la ruta respecto al archivo
 * consumidor y ejecuta su contenido en la sesión y transacción
 * actuales.
 */
\ir fixtures/valoraciones-ruta-prueba.sql

/**
 * @brief Construir una ruta homónima sin valoraciones.
 *
 * @details Se prepara Otro con hitos de los mismos nombres y se copia
 * el orden de conforma para la ruta fija. La consulta posterior
 * distingue las rutas por su clave territorial completa.
 */
INSERT INTO municipio VALUES ('Test EXP','Otro');
SELECT pg_temp.crear_hitos('Test EXP','Otro','P','H1','H2');
INSERT INTO ruta_turistica VALUES ('Test EXP','Otro','Ruta',50,'09:00','baja');
INSERT INTO ruta_fija VALUES ('Test EXP','Otro','Ruta');
INSERT INTO conforma SELECT estado_ruta,'Otro',nombre_ruta,estado_hito,'Otro',parroquia_hito,nombre_hito,orden
    FROM conforma WHERE municipio_ruta='M';
SET CONSTRAINTS ALL IMMEDIATE;
SELECT id_cuenta AS lector FROM cuenta_visitante WHERE cedula_pasaporte='V-2' \gset
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'lector', true);

/**
 * @brief Consultar valoraciones de la ruta pública como V-2.
 *
 * @details El lector no es el autor V-1. Se comprueban cantidad, autor
 * distinto, contenido de la segunda reseña y ausencia de reseñas en la
 * ruta homónima. El caso de ruta inexistente captura no_data_found.
 *
 * @expected Dos valoraciones de un autor; ninguna para Otro;
 * no_data_found para la ruta ausente.
 */
DO $$ BEGIN
    ASSERT (SELECT count(*) FROM fn_valoraciones_ruta('Test EXP','M','Ruta'))=2;
    ASSERT (SELECT count(DISTINCT autor) FROM fn_valoraciones_ruta('Test EXP','M','Ruta'))=1;
    ASSERT EXISTS (SELECT FROM fn_valoraciones_ruta('Test EXP','M','Ruta') WHERE calificacion=5
        AND indice_seguridad=4 AND fecha_emision=CURRENT_DATE-1 AND recorrido_verificado
        AND opinion_textual='En mi segunda visita encontré mejor señalización.');
    ASSERT NOT EXISTS (SELECT FROM fn_valoraciones_ruta('Test EXP','Otro','Ruta'));

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una ruta inexistente».
     *
     * @expected no_data_found.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN PERFORM * FROM fn_valoraciones_ruta('Estado inexistente','M','Ruta');
        RAISE EXCEPTION 'Se aceptó una ruta inexistente';
    EXCEPTION WHEN no_data_found THEN NULL; END;
END $$;

/**
 * @brief Probar identidad ajena al rol visitante.
 *
 * @details Se conserva rol_visitante pero se configura la cuenta
 * comercial. La rutina debe rechazar la discordancia antes de entregar
 * valoraciones.
 *
 * @expected insufficient_privilege.
 */
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo:
     * «Identidad ajena aceptada».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN PERFORM * FROM fn_valoraciones_ruta('Test EXP','M','Ruta'); RAISE EXCEPTION 'Identidad ajena aceptada';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SET LOCAL ROLE rol_comercio;

/**
 * @brief Comprobar el permiso de ejecución de comercio.
 *
 * @details Se usa has_function_privilege sobre la firma exacta de
 * fn_valoraciones_ruta.
 *
 * @expected El rol comercio carece de EXECUTE.
 */
DO $$ BEGIN ASSERT NOT has_function_privilege(current_user,'fn_valoraciones_ruta(varchar,varchar,varchar)','EXECUTE'); END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Cambiar la visibilidad en el escenario de ensayo.
 *
 * @details El propietario convierte la ruta de V-1 en privada. Se
 * restablece la identidad de V-2 y se comprueba que no pueda consultar
 * sus valoraciones.
 *
 * @expected no_data_found para el lector ajeno.
 */
UPDATE ruta_dinamica SET visibilidad='privada' WHERE nombre_estado='Test EXP' AND nombre_municipio='M' AND nombre_ruta='Ruta';
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'lector', true);
DO $$ BEGIN

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * mostraron valoraciones privadas».
     *
     * @expected no_data_found.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN PERFORM * FROM fn_valoraciones_ruta('Test EXP','M','Ruta'); RAISE EXCEPTION 'Se mostraron valoraciones privadas';
    EXCEPTION WHEN no_data_found THEN NULL; END;
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;