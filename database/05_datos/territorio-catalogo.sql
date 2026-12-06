-- ============================================================
/**
 * @file database/05_datos/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Carga el subconjunto territorial de referencia.
 * @spec SDD-TP-07
 * @dataset Siete entidades federales, diez municipios y sus parroquias seleccionadas;
 * nombres normalizados.
 * @dependencies Tablas estado, municipio y parroquia; orden jerárquico.
 * @tables estado, municipio, parroquia
 * @source https://github.com/zokeber/venezuela-json/blob/master/venezuela.json
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- 05_datos/territorio-catalogo.sql
-- Responsable: Javier Otero

-- Subconjunto de la división político-territorial para los diez municipios solicitados.
-- Fuente de referencia: https://github.com/zokeber/venezuela-json/blob/master/venezuela.json
-- Normalización de nombres y tildes; no es un censo oficial exhaustivo.
-- Se ejecuta como rv_owner dentro de build.sql, después de crear las FK.

SET search_path TO rutasvzla, public, extensions;


-- Estados / entidades federales
INSERT INTO estado (nombre_estado) VALUES
    ('Distrito Capital'),
    ('Miranda'),
    ('Mérida'),
    ('Zulia'),
    ('Carabobo'),
    ('Lara'),
    ('Falcón')
ON CONFLICT DO NOTHING;


-- Municipios
INSERT INTO municipio (nombre_estado, nombre_municipio) VALUES
    ('Distrito Capital', 'Libertador'),
    ('Miranda', 'Chacao'),
    ('Miranda', 'Baruta'),
    ('Miranda', 'Sucre'),
    ('Miranda', 'Brión'),
    ('Mérida', 'Libertador'),
    ('Zulia', 'Maracaibo'),
    ('Carabobo', 'Valencia'),
    ('Lara', 'Iribarren'),
    ('Falcón', 'Miranda')
ON CONFLICT DO NOTHING;


-- Parroquias de los municipios seleccionados
INSERT INTO parroquia (nombre_estado, nombre_municipio, nombre_parroquia) VALUES
    ('Distrito Capital', 'Libertador', '23 de Enero'),
    ('Distrito Capital', 'Libertador', 'Altagracia'),
    ('Distrito Capital', 'Libertador', 'Antímano'),
    ('Distrito Capital', 'Libertador', 'Caricuao'),
    ('Distrito Capital', 'Libertador', 'Catedral'),
    ('Distrito Capital', 'Libertador', 'Coche'),
    ('Distrito Capital', 'Libertador', 'El Junquito'),
    ('Distrito Capital', 'Libertador', 'El Paraíso'),
    ('Distrito Capital', 'Libertador', 'El Recreo'),
    ('Distrito Capital', 'Libertador', 'El Valle'),
    ('Distrito Capital', 'Libertador', 'Candelaria'),
    ('Distrito Capital', 'Libertador', 'La Pastora'),
    ('Distrito Capital', 'Libertador', 'La Vega'),
    ('Distrito Capital', 'Libertador', 'Macarao'),
    ('Distrito Capital', 'Libertador', 'San Agustín'),
    ('Distrito Capital', 'Libertador', 'San Bernardino'),
    ('Distrito Capital', 'Libertador', 'San José'),
    ('Distrito Capital', 'Libertador', 'San Juan'),
    ('Distrito Capital', 'Libertador', 'San Pedro'),
    ('Distrito Capital', 'Libertador', 'Santa Rosalía'),
    ('Distrito Capital', 'Libertador', 'Santa Teresa'),
    ('Distrito Capital', 'Libertador', 'Sucre'),
    ('Miranda', 'Chacao', 'Chacao'),
    ('Miranda', 'Baruta', 'El Cafetal'),
    ('Miranda', 'Baruta', 'Las Minas de Baruta'),
    ('Miranda', 'Baruta', 'Nuestra Señora del Rosario de Baruta'),
    ('Miranda', 'Sucre', 'Leoncio Martínez'),
    ('Miranda', 'Sucre', 'Petare'),
    ('Miranda', 'Sucre', 'Caucagüita'),
    ('Miranda', 'Sucre', 'Filas de Mariche'),
    ('Miranda', 'Sucre', 'La Dolorita'),
    ('Miranda', 'Brión', 'Higuerote'),
    ('Miranda', 'Brión', 'Curiepe'),
    ('Miranda', 'Brión', 'Tacarigua'),
    ('Mérida', 'Libertador', 'Antonio Spinetti Dini'),
    ('Mérida', 'Libertador', 'Arias'),
    ('Mérida', 'Libertador', 'Caracciolo Parra Pérez'),
    ('Mérida', 'Libertador', 'Domingo Peña'),
    ('Mérida', 'Libertador', 'El Llano'),
    ('Mérida', 'Libertador', 'Gonzalo Picón Febres'),
    ('Mérida', 'Libertador', 'Jacinto Plaza'),
    ('Mérida', 'Libertador', 'Juan Rodríguez Suárez'),
    ('Mérida', 'Libertador', 'Lasso de la Vega'),
    ('Mérida', 'Libertador', 'Mariano Picón Salas'),
    ('Mérida', 'Libertador', 'Milla'),
    ('Mérida', 'Libertador', 'Osuna Rodríguez'),
    ('Mérida', 'Libertador', 'Sagrario'),
    ('Mérida', 'Libertador', 'El Morro'),
    ('Mérida', 'Libertador', 'Los Nevados'),
    ('Zulia', 'Maracaibo', 'Antonio Borjas Romero'),
    ('Zulia', 'Maracaibo', 'Bolívar'),
    ('Zulia', 'Maracaibo', 'Cacique Mara'),
    ('Zulia', 'Maracaibo', 'Caracciolo Parra Pérez'),
    ('Zulia', 'Maracaibo', 'Cecilio Acosta'),
    ('Zulia', 'Maracaibo', 'Cristo de Aranza'),
    ('Zulia', 'Maracaibo', 'Coquivacoa'),
    ('Zulia', 'Maracaibo', 'Chiquinquirá'),
    ('Zulia', 'Maracaibo', 'Francisco Eugenio Bustamante'),
    ('Zulia', 'Maracaibo', 'Idelfonso Vásquez'),
    ('Zulia', 'Maracaibo', 'Juana de Ávila'),
    ('Zulia', 'Maracaibo', 'Luis Hurtado Higuera'),
    ('Zulia', 'Maracaibo', 'Manuel Dagnino'),
    ('Zulia', 'Maracaibo', 'Olegario Villalobos'),
    ('Zulia', 'Maracaibo', 'Raúl Leoni'),
    ('Zulia', 'Maracaibo', 'Santa Lucía'),
    ('Zulia', 'Maracaibo', 'Venancio Pulgar'),
    ('Zulia', 'Maracaibo', 'San Isidro'),
    ('Carabobo', 'Valencia', 'Candelaria'),
    ('Carabobo', 'Valencia', 'Catedral'),
    ('Carabobo', 'Valencia', 'El Socorro'),
    ('Carabobo', 'Valencia', 'Miguel Peña'),
    ('Carabobo', 'Valencia', 'Rafael Urdaneta'),
    ('Carabobo', 'Valencia', 'San Blas'),
    ('Carabobo', 'Valencia', 'San José'),
    ('Carabobo', 'Valencia', 'Santa Rosa'),
    ('Carabobo', 'Valencia', 'Negro Primero'),
    ('Lara', 'Iribarren', 'Catedral'),
    ('Lara', 'Iribarren', 'Concepción'),
    ('Lara', 'Iribarren', 'El Cují'),
    ('Lara', 'Iribarren', 'Juan de Villegas'),
    ('Lara', 'Iribarren', 'Santa Rosa'),
    ('Lara', 'Iribarren', 'Tamaca'),
    ('Lara', 'Iribarren', 'Unión'),
    ('Lara', 'Iribarren', 'Águedo Felipe Alvarado'),
    ('Lara', 'Iribarren', 'Buena Vista'),
    ('Lara', 'Iribarren', 'Juárez'),
    ('Falcón', 'Miranda', 'Guzmán Guillermo'),
    ('Falcón', 'Miranda', 'Mitare'),
    ('Falcón', 'Miranda', 'Río Seco'),
    ('Falcón', 'Miranda', 'Sabaneta'),
    ('Falcón', 'Miranda', 'San Antonio'),
    ('Falcón', 'Miranda', 'San Gabriel'),
    ('Falcón', 'Miranda', 'Santa Ana')
ON CONFLICT DO NOTHING;
