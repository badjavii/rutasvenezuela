-- ============================================================
/**
 * @file database/05_datos/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Carga hitos ficticios con categorías, ubicaciones y horarios.
 * @spec SDD-TP-06
 * @dataset Coordenadas y elevaciones aproximadas, nombres ficticios y horarios simulados.
 * @dependencies territorio-catalogo.
 * @tables categoria, ubicacion_geografica, horario, hito, clasifica, registra, abre
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- 05_datos/patrimonio-hitos.sql
-- Responsable: Javier Otero

-- Hitos FICTICIOS, coordenadas y elevaciones aproximadas, horarios simulados.
-- Los nombres no representan lugares turísticos verificados.
-- Se cargan después del territorio. SE_UBICA_EN se completa al integrar vías/tramos.
-- RR-13/14/75/77: categoría, ubicación y horario coherente con libre acceso.

SET search_path TO rutasvzla, public, extensions;


-- Catálogos compartidos
INSERT INTO categoria (denominacion) VALUES
    ('Patrimonio histórico'),
    ('Arte y cultura'),
    ('Naturaleza'),
    ('Paisaje'),
    ('Museo')
ON CONFLICT DO NOTHING;

INSERT INTO ubicacion_geografica (latitud, longitud, elevacion) VALUES
    (10.5061, -66.9145, 900),
    (10.4954, -66.853, 870),
    (10.467, -66.844, 920),
    (10.477, -66.809, 850),
    (10.483, -66.101, 10),
    (8.603, -71.141, 1600),
    (10.64, -71.61, 15),
    (10.184, -68.002, 470),
    (10.067, -69.323, 560),
    (11.414, -69.673, 20)
ON CONFLICT DO NOTHING;

INSERT INTO horario (dia_semana, hora_apertura, hora_cierre) VALUES
    ('lunes', '09:00', '17:00'),
    ('martes', '09:00', '17:00'),
    ('miércoles', '09:00', '17:00'),
    ('jueves', '09:00', '17:00'),
    ('viernes', '09:00', '17:00'),
    ('sábado', '09:00', '17:00'),
    ('domingo', '09:00', '17:00')
ON CONFLICT DO NOTHING;


-- Hitos y asociaciones obligatorias
INSERT INTO hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, descripcion, libre_acceso, estado_operativo, altura_dentro_estructura) VALUES
    ('Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', TRUE, 'disponible', NULL),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', FALSE, 'disponible', NULL),
    ('Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', TRUE, 'disponible', NULL),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', FALSE, 'disponible', NULL),
    ('Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', TRUE, 'disponible', NULL),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', FALSE, 'disponible', NULL),
    ('Zulia', 'Maracaibo', 'Bolívar', 'Paseo lacustre de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', TRUE, 'disponible', NULL),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', FALSE, 'disponible', NULL),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', FALSE, 'disponible', NULL),
    ('Falcón', 'Miranda', 'Santa Ana', 'Plaza de demostración', 'Registro ficticio para demostrar las funciones de RutasVenezuela.', TRUE, 'disponible', NULL)
ON CONFLICT DO NOTHING;

INSERT INTO clasifica (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, denominacion) VALUES
    ('Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 'Patrimonio histórico'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'Arte y cultura'),
    ('Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 'Naturaleza'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'Patrimonio histórico'),
    ('Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración', 'Paisaje'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'Arte y cultura'),
    ('Zulia', 'Maracaibo', 'Bolívar', 'Paseo lacustre de demostración', 'Paisaje'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'Museo'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'Arte y cultura'),
    ('Falcón', 'Miranda', 'Santa Ana', 'Plaza de demostración', 'Patrimonio histórico')
ON CONFLICT DO NOTHING;

INSERT INTO registra (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, elevacion) VALUES
    ('Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 10.5061, -66.9145, 900),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 10.4954, -66.853, 870),
    ('Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 10.467, -66.844, 920),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 10.477, -66.809, 850),
    ('Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración', 10.483, -66.101, 10),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 8.603, -71.141, 1600),
    ('Zulia', 'Maracaibo', 'Bolívar', 'Paseo lacustre de demostración', 10.64, -71.61, 15),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 10.184, -68.002, 470),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 10.067, -69.323, 560),
    ('Falcón', 'Miranda', 'Santa Ana', 'Plaza de demostración', 11.414, -69.673, 20)
ON CONFLICT DO NOTHING;

-- Solo los hitos que no son de libre acceso tienen horarios.
INSERT INTO abre (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, dia_semana, hora_apertura, hora_cierre) VALUES
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'lunes', '09:00', '17:00'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'martes', '09:00', '17:00'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'miércoles', '09:00', '17:00'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'jueves', '09:00', '17:00'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'viernes', '09:00', '17:00'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'sábado', '09:00', '17:00'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'domingo', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'lunes', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'martes', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'miércoles', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'jueves', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'viernes', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'sábado', '09:00', '17:00'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'domingo', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'lunes', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'martes', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'miércoles', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'jueves', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'viernes', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'sábado', '09:00', '17:00'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'domingo', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'lunes', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'martes', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'miércoles', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'jueves', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'viernes', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'sábado', '09:00', '17:00'),
    ('Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 'domingo', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'lunes', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'martes', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'miércoles', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'jueves', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'viernes', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'sábado', '09:00', '17:00'),
    ('Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 'domingo', '09:00', '17:00')
ON CONFLICT DO NOTHING;
