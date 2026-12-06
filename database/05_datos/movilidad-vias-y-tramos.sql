-- ============================================================
/**
 * @file database/05_datos/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Carga vías, modos, tramos y conexiones ficticias.
 * @spec SDD-MR-03
 * @dataset Tipos de vía, modos, pendientes, escalinatas y conexiones entre vías y
 * municipios.
 * @dependencies territorio-catalogo.
 * @tables via, via_modo, tramo, conecta
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- 05_datos/movilidad-vias-y-tramos.sql
-- Responsable: Sebastián Armas

-- Vías, modos, tramos y conexiones FICTICIOS para la demostración (HU-15 y HU-35).
-- Usan los municipios de 05_datos/territorio-catalogo.sql (Javier). Los nombres son
-- genéricos y las condiciones simuladas: no describen calles reales.
-- Se ejecuta como rv_owner dentro de build.sql. RR-29 y RR-30 se verifican al COMMIT.
--
-- Qué permite demostrar:
-- - Seis tipos de vía y los cuatro modos (HU-15.1 y HU-15.2).
-- - Tramos con escalinata, con desnivel, con ambos y sin ninguno (HU-35.3).
-- - Conexiones dentro de una vía, entre vías y entre municipios (HU-35.1 y HU-35.2).
-- - El Puente Guaire se cierra al final de movilidad-paradas.sql, con una parada
--   que se conserva: sirve para mostrar un transbordo bloqueado (HU-05).

SET search_path TO rutasvzla, public, extensions;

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

-- Los tramos se numeran desde 1 en cada vía (HU-35.1, criterio 2).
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

-- Cada conexión se guarda en un solo sentido; las consultas la leen en los dos
-- (sección 8 de la spec).
INSERT INTO conecta (estado_origen, municipio_origen, via_origen, tramo_origen,
                     estado_destino, municipio_destino, via_destino, tramo_destino) VALUES
    -- Dentro de una vía: tramos consecutivos.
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
    -- Entre vías del mismo municipio.
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 1, 'Distrito Capital', 'Libertador', 'Calle Real del Casco Histórico', 1),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 2, 'Distrito Capital', 'Libertador', 'Bulevar Central', 1),
    ('Distrito Capital', 'Libertador', 'Avenida Bolívar', 3, 'Distrito Capital', 'Libertador', 'Puente Guaire', 1),
    -- Entre municipios.
    ('Distrito Capital', 'Libertador', 'Bulevar Central', 2, 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 1),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 3, 'Miranda', 'Baruta', 'Sendero del Cafetal', 1),
    ('Miranda', 'Chacao', 'Avenida Principal de Chacao', 3, 'Miranda', 'Sucre', 'Calle Miranda de Petare', 1);
