-- ============================================================
/**
 * @file database/05_datos/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Carga paradas ficticias y sus catálogos compartidos.
 * @spec SDD-MR-02
 * @dataset Modalidades, estados, equipamientos, horarios y una parada asociada a una vía que
 * se cierra después de registrarse.
 * @dependencies movilidad-vias-y-tramos, patrimonio-hitos.
 * @tables parada_transporte, equipamiento_urbano, ubicacion_geografica, se_localiza,
 * esta_en, horario_parada_demo, horario, funciona, cercana
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- 05_datos/movilidad-paradas.sql
-- Responsable: Sebastián Armas

-- Paradas de transporte FICTICIAS para la demostración (HU-16, HU-04 y HU-05).
-- Coordenadas aproximadas, tarifas y horarios simulados. Usan las vías y tramos de
-- movilidad-vias-y-tramos.sql y los hitos de patrimonio-hitos.sql (Javier).
-- La ubicación y el horario son catálogos compartidos: registrar una parada los crea
-- si no existen (sección 8 de la spec), por eso van con ON CONFLICT DO NOTHING.
-- RR-31, RR-32 y RR-33 se verifican al COMMIT.
--
-- Qué permite demostrar:
-- - Las cuatro modalidades, los tres estados y los tres niveles de adecuación.
-- - Los seis tipos de equipamiento y horarios que cubren la semana.
-- - Paradas con hitos cercanos (HU-04) y una parada en una vía que se cierra
--   después de registrarla: se conserva y sirve para el transbordo bloqueado (HU-05).

SET search_path TO rutasvzla, public, extensions;

INSERT INTO parada_transporte (codigo_terminal, nombre_parada, modalidad, tarifa_basica, nivel_adecuacion,
                               estado_parada, frecuencia_paso, aforo_maximo) VALUES
    ('MET-CAP-01', 'Estación Capitolio', 'metro', 15.00, 'alta', 'activa', 4, 1200),
    ('BUS-BOL-02', 'Parada Avenida Bolívar', 'autobús', 10.00, 'media', 'activa', 10, 60),
    ('BUS-BUL-03', 'Parada Bulevar Central', 'autobús', 10.00, 'baja', 'en mantenimiento', 15, 40),
    ('MET-CHA-04', 'Estación Chacao', 'metro', 15.00, 'alta', 'activa', 4, 1000),
    ('BUS-CHA-05', 'Parada Plaza Chacao', 'autobús', 10.00, 'media', 'activa', 8, 50),
    ('CAB-BAR-06', 'Estación de cable El Cafetal', 'transporte por cable', 20.00, 'media', 'fuera de servicio', 6, 30),
    ('BUS-PET-07', 'Parada Casco de Petare', 'autobús', 10.00, 'baja', 'activa', 12, 45),
    ('EMB-HIG-08', 'Embarcadero de Higuerote', 'embarcadero', 50.00, 'media', 'activa', 60, 80),
    ('BUS-MER-09', 'Parada Centro de Mérida', 'autobús', 8.00, 'alta', 'activa', 10, 50),
    ('BUS-MCB-10', 'Parada Paseo Lacustre', 'autobús', 8.00, 'media', 'activa', 15, 50),
    ('BUS-VAL-11', 'Parada Calle Comercio', 'autobús', 8.00, 'media', 'activa', 12, 50),
    ('BUS-BQT-12', 'Parada Avenida Cultural', 'autobús', 8.00, 'alta', 'activa', 12, 50),
    ('BUS-GUA-13', 'Parada Puente Guaire', 'autobús', 10.00, 'baja', 'activa', 20, 40);

INSERT INTO equipamiento_urbano (codigo_terminal, tipo_equipamiento) VALUES
    ('MET-CAP-01', 'techo o marquesina'),
    ('MET-CAP-01', 'iluminación nocturna'),
    ('MET-CAP-01', 'taquilla'),
    ('MET-CAP-01', 'vigilancia'),
    ('BUS-BOL-02', 'techo o marquesina'),
    ('BUS-BOL-02', 'iluminación nocturna'),
    ('BUS-BUL-03', 'iluminación nocturna'),
    ('MET-CHA-04', 'techo o marquesina'),
    ('MET-CHA-04', 'taquilla'),
    ('MET-CHA-04', 'vigilancia'),
    ('MET-CHA-04', 'estacionamiento de transferencia'),
    ('MET-CHA-04', 'resguardo de bicicletas'),
    ('BUS-CHA-05', 'techo o marquesina'),
    ('CAB-BAR-06', 'techo o marquesina'),
    ('CAB-BAR-06', 'taquilla'),
    ('CAB-BAR-06', 'vigilancia'),
    ('BUS-PET-07', 'iluminación nocturna'),
    ('BUS-PET-07', 'vigilancia'),
    ('EMB-HIG-08', 'techo o marquesina'),
    ('EMB-HIG-08', 'taquilla'),
    ('EMB-HIG-08', 'estacionamiento de transferencia'),
    ('BUS-MER-09', 'techo o marquesina'),
    ('BUS-MER-09', 'iluminación nocturna'),
    ('BUS-MER-09', 'resguardo de bicicletas'),
    ('BUS-MCB-10', 'techo o marquesina'),
    ('BUS-MCB-10', 'iluminación nocturna'),
    ('BUS-VAL-11', 'techo o marquesina'),
    ('BUS-BQT-12', 'techo o marquesina'),
    ('BUS-BQT-12', 'iluminación nocturna');

-- Ubicación de cada parada (RR-31). Las coordenadas son aproximadas.
INSERT INTO ubicacion_geografica (latitud, longitud, elevacion) VALUES
    (10.5050, -66.9160, 905), (10.5005, -66.9010, 890), (10.4960, -66.8780, 880),
    (10.4960, -66.8540, 872), (10.4935, -66.8490, 875), (10.4690, -66.8450, 925),
    (10.4780, -66.8100, 852), (10.4840, -66.1000, 3), (8.6020, -71.1420, 1605),
    (10.6410, -71.6110, 12), (10.1850, -68.0030, 468), (10.0660, -69.3220, 562),
    (10.4880, -66.8950, 885)
ON CONFLICT DO NOTHING;

INSERT INTO se_localiza (codigo_terminal, latitud, longitud, elevacion) VALUES
    ('MET-CAP-01', 10.5050, -66.9160, 905),
    ('BUS-BOL-02', 10.5005, -66.9010, 890),
    ('BUS-BUL-03', 10.4960, -66.8780, 880),
    ('MET-CHA-04', 10.4960, -66.8540, 872),
    ('BUS-CHA-05', 10.4935, -66.8490, 875),
    ('CAB-BAR-06', 10.4690, -66.8450, 925),
    ('BUS-PET-07', 10.4780, -66.8100, 852),
    ('EMB-HIG-08', 10.4840, -66.1000, 3),
    ('BUS-MER-09', 8.6020, -71.1420, 1605),
    ('BUS-MCB-10', 10.6410, -71.6110, 12),
    ('BUS-VAL-11', 10.1850, -68.0030, 468),
    ('BUS-BQT-12', 10.0660, -69.3220, 562),
    ('BUS-GUA-13', 10.4880, -66.8950, 885);

-- Tramo de cada parada (RR-32). Todas las vías están habilitadas en este punto.
INSERT INTO esta_en (codigo_terminal, nombre_estado, nombre_municipio, nombre_via, numero_tramo) VALUES
    ('MET-CAP-01', 'Distrito Capital', 'Libertador', 'Avenida Bolívar', 1),
    ('BUS-BOL-02', 'Distrito Capital', 'Libertador', 'Avenida Bolívar', 2),
    ('BUS-BUL-03', 'Distrito Capital', 'Libertador', 'Bulevar Central', 1),
    ('MET-CHA-04', 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 1),
    ('BUS-CHA-05', 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 3),
    ('CAB-BAR-06', 'Miranda', 'Baruta', 'Sendero del Cafetal', 1),
    ('BUS-PET-07', 'Miranda', 'Sucre', 'Calle Miranda de Petare', 1),
    ('EMB-HIG-08', 'Miranda', 'Brión', 'Caminería Costera', 1),
    ('BUS-MER-09', 'Mérida', 'Libertador', 'Avenida Andina', 1),
    ('BUS-MCB-10', 'Zulia', 'Maracaibo', 'Avenida Lacustre', 1),
    ('BUS-VAL-11', 'Carabobo', 'Valencia', 'Calle Comercio', 1),
    ('BUS-BQT-12', 'Lara', 'Iribarren', 'Avenida Cultural', 1),
    ('BUS-GUA-13', 'Distrito Capital', 'Libertador', 'Puente Guaire', 1);

-- Horarios (RR-33 y RR-101): un intervalo por día, así que no se cruzan.
CREATE TEMPORARY TABLE horario_parada_demo (
    codigo_terminal VARCHAR(30),
    dias VARCHAR(30)[],
    hora_apertura TIME,
    hora_cierre TIME
) ON COMMIT DROP;

INSERT INTO horario_parada_demo VALUES
    ('MET-CAP-01', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes'], '05:30', '23:00'),
    ('MET-CAP-01', ARRAY['sábado', 'domingo'], '06:00', '22:00'),
    ('BUS-BOL-02', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'], '06:00', '21:00'),
    ('BUS-BUL-03', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'], '06:00', '20:00'),
    ('MET-CHA-04', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'], '05:30', '23:00'),
    ('BUS-CHA-05', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes'], '06:00', '22:00'),
    ('CAB-BAR-06', ARRAY['sábado', 'domingo'], '08:00', '18:00'),
    ('BUS-PET-07', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'], '06:00', '20:00'),
    ('EMB-HIG-08', ARRAY['viernes', 'sábado', 'domingo'], '07:00', '17:00'),
    ('BUS-MER-09', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'], '06:00', '21:00'),
    ('BUS-MCB-10', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'], '06:00', '21:00'),
    ('BUS-VAL-11', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes'], '06:00', '20:00'),
    ('BUS-BQT-12', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'], '06:00', '20:00'),
    ('BUS-GUA-13', ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes'], '06:00', '19:00');

INSERT INTO horario (dia_semana, hora_apertura, hora_cierre)
    SELECT DISTINCT d.dia, h.hora_apertura, h.hora_cierre
    FROM horario_parada_demo h CROSS JOIN LATERAL unnest(h.dias) AS d(dia)
ON CONFLICT DO NOTHING;

INSERT INTO funciona (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
    SELECT h.codigo_terminal, d.dia, h.hora_apertura, h.hora_cierre
    FROM horario_parada_demo h CROSS JOIN LATERAL unnest(h.dias) AS d(dia);

-- Hitos cercanos (HU-16.1, criterio 7).
INSERT INTO cercana (codigo_terminal, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) VALUES
    ('MET-CAP-01', 'Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración'),
    ('BUS-BOL-02', 'Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración'),
    ('MET-CHA-04', 'Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración'),
    ('BUS-CHA-05', 'Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración'),
    ('CAB-BAR-06', 'Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración'),
    ('BUS-PET-07', 'Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración'),
    ('EMB-HIG-08', 'Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración'),
    ('BUS-MER-09', 'Mérida', 'Libertador', 'Milla', 'Centro andino de demostración'),
    ('BUS-MCB-10', 'Zulia', 'Maracaibo', 'Bolívar', 'Paseo lacustre de demostración'),
    ('BUS-VAL-11', 'Carabobo', 'Valencia', 'Catedral', 'Museo de demostración'),
    ('BUS-BQT-12', 'Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración');

-- El Puente Guaire se cierra por mantenimiento después de registrar su parada. La
-- parada se conserva (sección 8 de la spec) y su vía queda no operativa (HU-05).
UPDATE via SET estado_via = 'cierre total por mantenimiento'
WHERE nombre_estado = 'Distrito Capital' AND nombre_municipio = 'Libertador' AND nombre_via = 'Puente Guaire';
