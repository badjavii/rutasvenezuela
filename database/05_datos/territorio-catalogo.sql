-- ============================================================
/**
 * @file database/05_datos/territorio-catalogo.sql
 *
 * @author Javier Otero
 *
 * @brief Carga el subconjunto territorial de referencia para el
 * catálogo del proyecto.
 *
 * @spec SDD-TP-07
 *
 * @dataset Siete entidades federales, diez municipios y 93 parroquias
 * seleccionadas.
 *
 * @source
 * https://github.com/zokeber/venezuela-json/blob/master/venezuela.json
 *
 * @dependencies Tablas y claves de estado, municipio y parroquia de las
 * fases 01 y 02.
 *
 * @tables estado, municipio, parroquia
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details Se conserva la normalización de nombres y tildes de la
 * muestra original. El conjunto proporciona claves territoriales para
 * vías, hitos, rutas, competencias y reportes. La identificación del
 * municipio incluye el estado; Libertador, por ejemplo, aparece en
 * Distrito Capital y Mérida.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. Este archivo se carga primero entre los datos de
 * build.sql, como rv_owner y con las claves foráneas ya creadas. No es
 * un censo oficial exhaustivo ni una certificación actualizada de la
 * división político-territorial.
 *
 * @note ON CONFLICT DO NOTHING permite reutilizar claves existentes sin
 * renombrarlas ni actualizar su información.
 *
 * @see specs/territory-heritage/territorio-catalogo/spec.md
 *
 * @see database/01_tablas/territorio-catalogo.sql
 *
 * @see database/02_claves/territorio-catalogo.sql
 *
 * @see database/03_reglas/territorio-catalogo.sql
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
 * @brief Registrar las siete entidades federales de referencia.
 *
 * @details Distrito Capital, Miranda, Mérida, Zulia, Carabobo, Lara y
 * Falcón forman el conjunto superior de la jerarquía. El nombre
 * constituye la clave del registro en estado. La carga omite conflictos
 * sin sustituir nombres existentes.
 *
 * Se utiliza la denominación de la muestra original y no se pretende
 * enumerar todas las entidades federales del país.
 *
 * @see estado
 *
 * @see municipio
 */
INSERT INTO estado (nombre_estado) VALUES
    ('Distrito Capital'),
    ('Miranda'),
    ('Mérida'),
    ('Zulia'),
    ('Carabobo'),
    ('Lara'),
    ('Falcón')
ON CONFLICT DO NOTHING;

/**
 * @brief Registrar los diez municipios seleccionados.
 *
 * @details Cada municipio se vincula con su entidad federal mediante
 * nombre_estado. Libertador aparece tanto en Distrito Capital como en
 * Mérida; Miranda también es el nombre de un municipio de Falcón. La
 * clave compuesta evita confundir municipios homónimos.
 *
 * Las filas deben existir antes de insertar sus parroquias y las
 * relaciones territoriales de las demás capacidades.
 *
 * @see municipio
 *
 * @see estado
 *
 * @see parroquia
 */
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

/**
 * @brief Registrar las parroquias de los municipios seleccionados.
 *
 * @details Se cargan 93 filas: 22 en Libertador de Distrito Capital,
 * una en Chacao, tres en Baruta, cinco en Sucre, tres en Brión, 15 en
 * Libertador de Mérida, 18 en Maracaibo, nueve en Valencia, diez en
 * Iribarren y siete en Miranda de Falcón.
 *
 * La clave combina estado, municipio y parroquia. Se preservan nombres
 * y tildes de la muestra normalizada, incluyendo nombres que se repiten
 * en diferentes municipios. Las claves se reutilizan en los hitos y
 * otras referencias del modelo. ON CONFLICT DO NOTHING no actualiza ni
 * elimina parroquias.
 *
 * @see parroquia
 *
 * @see municipio
 *
 * @see hito
 */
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