-- ============================================================
/**
 * @file database/tests/datos-demostracion.sql
 *
 * @brief Verifica el contrato de carga de territorio y patrimonio y los
 * escenarios persistentes de defensa.
 *
 * @spec SDD-TP-06, SDD-TP-07
 *
 * @test Verifica el contrato de carga de territorio y patrimonio y los
 * escenarios persistentes de defensa.
 *
 * @scenario Comprueba diez municipios requeridos, diez hitos
 * clasificados y localizados, el recurso 900001 y sus tres
 * proyecciones. Contrasta cantidades de entes, cuentas, competencias,
 * incidencias y evaluaciones DEMO-J.
 *
 * @expected Los recuentos, las asociaciones y los estados comprobados
 * corresponden a la carga de demostración.
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo.
 *
 * @details Las consultas inspeccionan los registros persistentes de
 * demostración; las aserciones y excepciones señalan las discrepancias
 * con los valores esperados.
 *
 * @transaction No se insertan datos de ensayo. Los bloques
 * transaccionales delimitan los ajustes de rol y contexto; se conservan
 * los datos persistentes.
 *
 * @security Las consultas deben ejecutarse desde la sesión autorizada
 * de pruebas; las identidades de actor se establecen por el script
 * cuando corresponde.
 *
 * @note La comprobación de anclajes se ejecuta fuera de las
 * transacciones explícitas. Solo verifica los metadatos y las
 * asociaciones del recurso, no la existencia o validez del archivo
 * glTF. Los recuentos no sustituyen las reglas de integridad ni
 * comprueban todas las propiedades de los datos.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/05_datos/territorio-catalogo.sql
 *
 * @see database/05_datos/patrimonio-hitos.sql
 *
 * @see database/05_datos/patrimonio-anclajes-3d.sql
 *
 * @see database/05_datos/instituciones-entes.sql
 *
 * @see database/05_datos/incidencias-gestion.sql
 *
 * @see database/05_datos/evaluaciones-publicacion.sql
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
DO $$
BEGIN

    /**
     * @brief Comprobar la presencia de los diez municipios.
     *
     * @details VALUES define el conjunto requerido; NOT EXISTS detecta
     * cualquier par estado-municipio ausente.
     *
     * @expected Ningún municipio requerido falta.
     */
    IF EXISTS (SELECT 1 FROM (VALUES ('Distrito Capital','Libertador'),
        ('Miranda','Chacao'),
        ('Miranda','Baruta'),
        ('Miranda','Sucre'),
        ('Miranda','Brión'),
        ('Mérida','Libertador'),
        ('Zulia','Maracaibo'),
        ('Carabobo','Valencia'),
        ('Lara','Iribarren'),
        ('Falcón','Miranda')) AS esperado(estado, municipio)
        WHERE NOT EXISTS (SELECT 1 FROM municipio m WHERE m.nombre_estado=esperado.estado AND m.nombre_municipio=esperado.municipio)) THEN
        RAISE EXCEPTION 'Falta un municipio requerido para movilidad';
    END IF;

    /**
     * @brief Verificar el número exacto de hitos ficticios.
     *
     * @details La descripción común del conjunto de demostración
     * delimita las filas que se cuentan.
     *
     * @expected Diez registros.
     */
    IF (SELECT count(*) FROM hito WHERE descripcion='Registro ficticio para demostrar las funciones de RutasVenezuela.') <> 10 THEN
        RAISE EXCEPTION 'Faltan hitos de demostración';
    END IF;

    /**
     * @brief Verificar asociaciones patrimoniales obligatorias.
     *
     * @details Dos búsquedas correlacionadas comparan la clave natural
     * completa del hito con registra y clasifica; basta que falte una
     * relación para señalar la discrepancia.
     *
     * @expected Todos los hitos seleccionados tienen al menos una
     * ubicación y categoría.
     */
    IF EXISTS (SELECT 1 FROM hito h WHERE h.descripcion='Registro ficticio para demostrar las funciones de RutasVenezuela.' AND (NOT EXISTS (SELECT 1 FROM registra r WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_parroquia,r.nombre_hito)=(h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito)) OR NOT EXISTS (SELECT 1 FROM clasifica c WHERE (c.nombre_estado,c.nombre_municipio,c.nombre_parroquia,c.nombre_hito)=(h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito)))) THEN
        RAISE EXCEPTION 'Hito de demostración sin ubicación o categoría';
    END IF;
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;
\echo 'OK: datos de demostración'

/**
 * @brief Verificar los metadatos de los anclajes de HU-02.
 *
 * @details Se cuentan las asociaciones proyecta por id_recurso y se
 * exige la ruta de almacenamiento de la malla. Este bloque usa nombres
 * calificados y se ejecuta después del primer ROLLBACK.
 *
 * @expected Tres proyecciones y recurso 900001 con ruta
 * /models/demo.gltf.
 */
DO $$
BEGIN
    IF (SELECT count(*) FROM rutasvzla.proyecta WHERE id_recurso=900001) <> 3
       OR NOT EXISTS (SELECT 1 FROM rutasvzla.recurso_3d WHERE id_recurso=900001 AND ruta_almacenamiento='/models/demo.gltf') THEN
        RAISE EXCEPTION 'HU-02: datos iniciales de anclajes incompletos';
    END IF;
END $$;

/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Delimita el contexto de prueba y permite revertirlo al final
 * sin confirmar los cambios.
 */
BEGIN;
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
DO $$
BEGIN

    /**
     * @brief Comprobar la cobertura de instituciones.
     *
     * @details Los prefijos DEMO-J identifican las filas de
     * demostración. Se exige la cantidad exacta de instituciones,
     * cuentas asociadas y competencias.
     *
     * @expected Cinco entes, cinco asociaciones y ocho competencias.
     */
    IF (SELECT count(*) FROM ente_publico WHERE rif_institucional LIKE 'DEMO-J-%') <> 5
       OR (SELECT count(*) FROM cuenta_ente_publico WHERE rif_institucional LIKE 'DEMO-J-%') <> 5
       OR (SELECT count(*) FROM competencia WHERE rif_institucional LIKE 'DEMO-J-%') <> 8 THEN
        RAISE EXCEPTION 'Datos de instituciones incompletos';
    END IF;

    /**
     * @brief Comprobar los estados almacenados de las incidencias.
     *
     * @details El prefijo de narrativa selecciona los reportes de
     * Javier. DISTINCT cuenta los estados operativos distintos, no
     * calcula su vigencia efectiva.
     *
     * @expected Cinco reportes y cinco estados distintos.
     */
    IF (SELECT count(*) FROM incidencia WHERE narrativa_evento LIKE 'DEMO-J: %') <> 5
       OR (SELECT count(DISTINCT i.estado_operativo) FROM incidencia i WHERE narrativa_evento LIKE 'DEMO-J: %') <> 5 THEN
        RAISE EXCEPTION 'Datos de incidencias incompletos';
    END IF;

    /**
     * @brief Comprobar evaluaciones de demostración.
     *
     * @details Se cuentan reseñas con prefijo DEMO-J y se identifica la
     * que no posee recorrido verificado.
     *
     * @expected Cinco reseñas, una no verificada.
     */
    IF (SELECT count(*) FROM evaluacion_experiencia WHERE codigo_resena LIKE 'DEMO-J-%') <> 5
       OR (SELECT count(*) FROM evaluacion_experiencia WHERE codigo_resena LIKE 'DEMO-J-%' AND NOT recorrido_verificado) <> 1 THEN
        RAISE EXCEPTION 'Datos de evaluaciones incompletos';
    END IF;
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;