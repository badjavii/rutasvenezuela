-- ============================================================
/**
 * @file database/05_datos/movilidad-vias-y-tramos.sql
 *
 * @author Sebastián Armas
 *
 * @brief Carga la infraestructura vial ficticia para HU-15 y HU-35.
 *
 * @spec SDD-MR-03
 *
 * @dataset 13 vías, 31 asociaciones de modo, 26 tramos y 19 conexiones.
 *
 * @source Nombres y condiciones simulados; no constituyen un inventario
 * vial verificado.
 *
 * @dependencies territorio-catalogo.sql: estados y municipios de las
 * claves viales.
 *
 * @tables via, via_modo, tramo, conecta
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details Las seis tipologías de vía y los cuatro modos permiten
 * mostrar filtros y mantenimiento de la red. Los cuatro pares de
 * valores booleanos de escalinata y desnivel permiten contrastar
 * condiciones de accesibilidad. Las conexiones representan relaciones
 * dentro de una vía, entre vías de un municipio y entre municipios.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. Se ejecuta como rv_owner en build.sql; RR-29 y RR-30 se
 * verifican al confirmar. El archivo de paradas registra BUS-GUA-13
 * antes de cerrar Puente Guaire para HU-05.
 *
 * @note No contiene ON CONFLICT: requiere claves viales no pobladas.
 *
 * @see specs/mobility-routes/movilidad-vias-y-tramos/spec.md
 *
 * @see database/05_datos/movilidad-paradas.sql
 *
 * @see database/05_datos/movilidad-servicios-y-transbordos.sql
 *
 * @see database/build.sql
 */
-- ============================================================

/**
 * @brief Configura la resolución de nombres en la sesión de
 * construcción.
 *
 * @details Prioriza rutasvzla para las referencias no calificadas de
 * este archivo. Los demás esquemas mantienen el orden explícito de la
 * sentencia.
 *
 * @warning La creación de objetos en los esquemas de búsqueda debe
 * limitarse a roles de confianza. Este SET no modifica el search_path
 * propio de las rutinas.
 *
 * @see database/build.sql
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Registrar las vías de la infraestructura de demostración.
 *
 * @details Las 13 vías se identifican mediante estado, municipio y
 * nombre. Se almacenan seis tipos y condiciones de terreno simuladas.
 * Todas comienzan habilitadas; el cierre de Puente Guaire se aplica
 * después de insertar sus paradas, no en esta sentencia.
 *
 * La clave territorial ya debe existir en municipio. Esta carga permite
 * observar el estado inicial y un cambio posterior sin confundirlo con
 * la eliminación de una vía.
 *
 * @see via
 *
 * @see municipio
 *
 * @see movilidad-paradas.sql
 */
INSERT INTO via (nombre_estado, nombre_municipio, nombre_via, tipo_via, condicion_terreno, estado_via) VALUES
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 'avenida', 'asfalto en buen estado', 'habilitada'),
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 'bulevar', 'adoquín', 'habilitada'),
    ('Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 'calle', 'concreto con pendiente', 'habilitada'),
    ('Distrito Capital', 'Libertador', 'Puente Guaire', 'puente', 'concreto', 'habilitada'),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 'avenida', 'asfalto en buen estado', 'habilitada'),
    ('Miranda', 'Baruta', 'Sendero del Cafetal', 'sendero', 'tierra compactada', 'habilitada'),
    ('Miranda', 'Sucre', 'Calle Miranda de Petare', 'calle', 'adoquín colonial', 'habilitada'),
    ('Miranda', 'Brión', 'Caminería Costera', 'caminería', 'concreto', 'habilitada'),
    ('Mérida', 'Libertador', 'Avenida Andina', 'avenida', 'asfalto con pendiente', 'habilitada'),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 'avenida', 'asfalto en buen estado', 'habilitada'),
    ('Carabobo', 'Valencia', 'Calle Comercio', 'calle', 'asfalto', 'habilitada'),
    ('Lara', 'Iribarren', 'Avenida Cultural', 'avenida', 'asfalto en buen estado', 'habilitada'),
    ('Falcón', 'Miranda', 'Calle Colonial', 'calle', 'adoquín', 'habilitada');

/**
 * @brief Asociar los modos de desplazamiento admitidos por cada vía.
 *
 * @details Las 31 filas representan a pie, bicicleta, transporte
 * público y vehículo adaptado. Cada vía recibe uno o más modos mediante
 * su clave completa; Avenida Bolívar y Avenida Principal de Chacao
 * admiten los cuatro.
 *
 * La ausencia de una asociación no se interpreta como un modo
 * permitido. Se registra la relación multivaluada en via_modo, no como
 * un texto concatenado dentro de via.
 *
 * @see via_modo
 *
 * @see via
 */
INSERT INTO via_modo (nombre_estado, nombre_municipio, nombre_via, modo) VALUES
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 'a pie'),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 'bicicleta'),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 'transporte público'),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 'vehículo adaptado'),
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 'a pie'),
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 'bicicleta'),
    ('Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 'a pie'),
    ('Distrito Capital', 'Libertador', 'Puente Guaire', 'a pie'),
    ('Distrito Capital', 'Libertador', 'Puente Guaire', 'transporte público'),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 'a pie'),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 'bicicleta'),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 'transporte público'),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 'vehículo adaptado'),
    ('Miranda', 'Baruta', 'Sendero del Cafetal', 'a pie'),
    ('Miranda', 'Baruta', 'Sendero del Cafetal', 'bicicleta'),
    ('Miranda', 'Sucre', 'Calle Miranda de Petare', 'a pie'),
    ('Miranda', 'Sucre', 'Calle Miranda de Petare', 'vehículo adaptado'),
    ('Miranda', 'Brión', 'Caminería Costera', 'a pie'),
    ('Miranda', 'Brión', 'Caminería Costera', 'bicicleta'),
    ('Mérida', 'Libertador', 'Avenida Andina', 'a pie'),
    ('Mérida', 'Libertador', 'Avenida Andina', 'transporte público'),
    ('Mérida', 'Libertador', 'Avenida Andina', 'vehículo adaptado'),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 'a pie'),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 'bicicleta'),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 'transporte público'),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 'vehículo adaptado'),
    ('Carabobo', 'Valencia', 'Calle Comercio', 'a pie'),
    ('Carabobo', 'Valencia', 'Calle Comercio', 'transporte público'),
    ('Lara', 'Iribarren', 'Avenida Cultural', 'a pie'),
    ('Lara', 'Iribarren', 'Avenida Cultural', 'transporte público'),
    ('Lara', 'Iribarren', 'Avenida Cultural', 'vehículo adaptado'),
    ('Falcón', 'Miranda', 'Calle Colonial', 'a pie');

/**
 * @brief Registrar los tramos y sus condiciones de accesibilidad.
 *
 * @details Los 26 tramos se numeran desde 1 de manera independiente
 * para cada vía, conforme a HU-35.1. La clave incluye el número y los
 * tres atributos de la vía.
 *
 * Los indicadores tiene_escalinata y tiene_desnivel son independientes:
 * Calle Real del Casco Histórico 1 presenta ambos, Calle Miranda de
 * Petare 2 solo escalinata, Avenida Bolívar 3 solo desnivel y otros
 * tramos ninguno. No se deduce una pendiente numérica a partir de estos
 * booleanos.
 *
 * @see tramo
 *
 * @see via
 *
 * @see fn_consultar_tramos
 */
INSERT INTO tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo, tiene_escalinata, tiene_desnivel) VALUES
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 1, FALSE, FALSE),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 2, FALSE, FALSE),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 3, FALSE, TRUE),
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 1, FALSE, FALSE),
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 2, FALSE, FALSE),
    ('Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 1, TRUE, TRUE),
    ('Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 2, FALSE, TRUE),
    ('Distrito Capital', 'Libertador', 'Puente Guaire', 1, FALSE, FALSE),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 1, FALSE, FALSE),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 2, FALSE, FALSE),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 3, FALSE, FALSE),
    ('Miranda', 'Baruta', 'Sendero del Cafetal', 1, FALSE, TRUE),
    ('Miranda', 'Baruta', 'Sendero del Cafetal', 2, TRUE, TRUE),
    ('Miranda', 'Sucre', 'Calle Miranda de Petare', 1, FALSE, FALSE),
    ('Miranda', 'Sucre', 'Calle Miranda de Petare', 2, TRUE, FALSE),
    ('Miranda', 'Brión', 'Caminería Costera', 1, FALSE, FALSE),
    ('Miranda', 'Brión', 'Caminería Costera', 2, FALSE, FALSE),
    ('Mérida', 'Libertador', 'Avenida Andina', 1, FALSE, TRUE),
    ('Mérida', 'Libertador', 'Avenida Andina', 2, FALSE, TRUE),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 1, FALSE, FALSE),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 2, FALSE, FALSE),
    ('Carabobo', 'Valencia', 'Calle Comercio', 1, FALSE, FALSE),
    ('Carabobo', 'Valencia', 'Calle Comercio', 2, FALSE, FALSE),
    ('Lara', 'Iribarren', 'Avenida Cultural', 1, FALSE, FALSE),
    ('Lara', 'Iribarren', 'Avenida Cultural', 2, FALSE, TRUE),
    ('Falcón', 'Miranda', 'Calle Colonial', 1, FALSE, FALSE);

/**
 * @brief Establecer la conectividad entre tramos.
 *
 * @details Se insertan 13 conexiones de tramos consecutivos de una
 * misma vía, tres entre vías del mismo municipio y tres entre
 * municipios. Cada extremo se identifica por estado, municipio, vía y
 * número de tramo.
 *
 * Cada par se almacena en un solo sentido. La vista v_tramo_vecino de
 * la fase 03 permite consultar los dos sentidos; no se insertan los
 * pares inversos en esta carga. La conectividad almacenada no implica
 * por sí sola disponibilidad de tránsito.
 *
 * @see conecta
 *
 * @see v_tramo_vecino
 *
 * @see fn_desvios_ruta
 */
INSERT INTO conecta (estado_origen, municipio_origen, via_origen, tramo_origen,
                     estado_destino, municipio_destino, via_destino, tramo_destino) VALUES
    -- Conexiones internas entre tramos consecutivos de una misma vía.
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 1, 'Distrito Capital', 'Libertador', 'Avenida Bolívar', 2),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 2, 'Distrito Capital', 'Libertador', 'Avenida Bolívar', 3),
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 1, 'Distrito Capital', 'Libertador', 'Bulevar Central', 2),
    ('Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 1, 'Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 2),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 1, 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 2),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 2, 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 3),
    ('Miranda', 'Baruta', 'Sendero del Cafetal', 1, 'Miranda', 'Baruta', 'Sendero del Cafetal', 2),
    ('Miranda', 'Sucre', 'Calle Miranda de Petare', 1, 'Miranda', 'Sucre', 'Calle Miranda de Petare', 2),
    ('Miranda', 'Brión', 'Caminería Costera', 1, 'Miranda', 'Brión', 'Caminería Costera', 2),
    ('Mérida', 'Libertador', 'Avenida Andina', 1, 'Mérida', 'Libertador', 'Avenida Andina', 2),
    ('Zulia', 'Maracaibo', 'Avenida Lacustre', 1, 'Zulia', 'Maracaibo', 'Avenida Lacustre', 2),
    ('Carabobo', 'Valencia', 'Calle Comercio', 1, 'Carabobo', 'Valencia', 'Calle Comercio', 2),
    ('Lara', 'Iribarren', 'Avenida Cultural', 1, 'Lara', 'Iribarren', 'Avenida Cultural', 2),
    -- Conexiones entre vías del mismo municipio.
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 1, 'Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 1),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 2, 'Distrito Capital', 'Libertador', 'Bulevar Central', 1),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 3, 'Distrito Capital', 'Libertador', 'Puente Guaire', 1),
    -- Conexiones que atraviesan límites municipales.
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 2, 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 1),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 3, 'Miranda', 'Baruta', 'Sendero del Cafetal', 1),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 3, 'Miranda', 'Sucre', 'Calle Miranda de Petare', 1);