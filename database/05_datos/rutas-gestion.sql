-- ============================================================
/**
 * @file database/05_datos/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Carga rutas fijas y dinámicas ficticias con sus secuencias.
 * @spec SDD-MR-04
 * @dataset Rutas de distintos niveles de dificultad y secuencias de hitos y paradas; incluye
 * rutas dinámicas y sus creadores.
 * @dependencies patrimonio-hitos, movilidad-paradas, demo-dependencias-sebastian.
 * @tables ruta_turistica, ruta_fija, conforma, usa, ruta_dinamica, crea
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- 05_datos/rutas-gestion.sql
-- Responsable: Sebastián Armas

-- Rutas fijas FICTICIAS para la demostración (HU-17 y HU-03). Usan los hitos de
-- patrimonio-hitos.sql (Javier) y las paradas de movilidad-paradas.sql.
-- RR-34, RR-35 y RR-108 a RR-111 se verifican al COMMIT; RR-107, al escribir.
-- Las rutas dinámicas (HU-25) y su creador (crea) esperan los visitantes de
-- actores-identidades (Valeria): no se insertan visitantes desde aquí.
--
-- Qué permite demostrar:
-- - Rutas de las tres dificultades, con origen en su municipio y destino en otro.
-- - Secuencias que alternan hitos y paradas, y paradas seguidas entre dos hitos.
-- - Una parada usada por dos rutas (MET-CHA-04): no se puede eliminar (HU-16.4).

SET search_path TO rutasvzla, public, extensions;

INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta, duracion_estimada,
                            mejor_horario_inicio, nivel_dificultad) VALUES
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', 180, '08:00', 'baja'),
    ('Miranda', 'Baruta', 'Ruta verde del este', 150, '07:00', 'media'),
    ('Miranda', 'Sucre', 'Ruta Petare-Higuerote', 360, '06:00', 'alta'),
    ('Carabobo', 'Valencia', 'Ruta cultural del centro-occidente', 300, '08:00', 'media');

INSERT INTO ruta_fija (nombre_estado, nombre_municipio, nombre_ruta) VALUES
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas'),
    ('Miranda', 'Baruta', 'Ruta verde del este'),
    ('Miranda', 'Sucre', 'Ruta Petare-Higuerote'),
    ('Carabobo', 'Valencia', 'Ruta cultural del centro-occidente');

-- Hitos de cada ruta. El de orden 1 es el origen y está en el municipio de la ruta.
INSERT INTO conforma (estado_ruta, municipio_ruta, nombre_ruta,
                      estado_hito, municipio_hito, parroquia_hito, nombre_hito, orden) VALUES
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
     'Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 1),
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
     'Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 4),
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
     'Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 7),
    ('Miranda', 'Baruta', 'Ruta verde del este',
     'Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 1),
    ('Miranda', 'Baruta', 'Ruta verde del este',
     'Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 4),
    ('Miranda', 'Sucre', 'Ruta Petare-Higuerote',
     'Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 1),
    ('Miranda', 'Sucre', 'Ruta Petare-Higuerote',
     'Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración', 4),
    ('Carabobo', 'Valencia', 'Ruta cultural del centro-occidente',
     'Carabobo', 'Valencia', 'Catedral', 'Museo de demostración', 1),
    ('Carabobo', 'Valencia', 'Ruta cultural del centro-occidente',
     'Lara', 'Iribarren', 'Catedral', 'Espacio cultural de demostración', 4);

-- Paradas entre los hitos, en los órdenes que quedan libres (RR-108 a RR-110).
INSERT INTO usa (codigo_terminal, nombre_estado, nombre_municipio, nombre_ruta, orden) VALUES
    ('MET-CAP-01', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', 2),
    ('MET-CHA-04', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', 3),
    ('BUS-CHA-05', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', 5),
    ('BUS-PET-07', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', 6),
    ('CAB-BAR-06', 'Miranda', 'Baruta', 'Ruta verde del este', 2),
    ('MET-CHA-04', 'Miranda', 'Baruta', 'Ruta verde del este', 3),
    ('BUS-PET-07', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote', 2),
    ('EMB-HIG-08', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote', 3),
    ('BUS-VAL-11', 'Carabobo', 'Valencia', 'Ruta cultural del centro-occidente', 2),
    ('BUS-BQT-12', 'Carabobo', 'Valencia', 'Ruta cultural del centro-occidente', 3);

-- HU-25: rutas dinámicas de los visitantes de apoyo DEMO-S (demo-dependencias-sebastian.sql).
-- Una pública a pie, que otro visitante puede recorrer (RR-112), y una privada en
-- bicicleta, que solo ve quien la creó. Solo hitos, sin paradas (sección 8), y el
-- primer hito en el municipio de la ruta (RR-111).
INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta, duracion_estimada,
                            mejor_horario_inicio, nivel_dificultad) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro', NULL, NULL, NULL),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta', NULL, NULL, NULL);

INSERT INTO ruta_dinamica (nombre_estado, nombre_municipio, nombre_ruta, visibilidad, preferencia_transporte) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro', 'pública', 'a pie'),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta', 'privada', 'bicicleta');

INSERT INTO crea (nombre_estado, nombre_municipio, nombre_ruta, cedula_pasaporte) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro', 'DEMO-S-V1'),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta', 'DEMO-S-V2');

INSERT INTO conforma (estado_ruta, municipio_ruta, nombre_ruta,
                      estado_hito, municipio_hito, parroquia_hito, nombre_hito, orden) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro',
     'Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 1),
    ('Distrito Capital', 'Libertador', 'Paseo del centro',
     'Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 2),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta',
     'Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 1),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta',
     'Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 2);
