-- ============================================================
/**
 * @file database/05_datos/patrimonio-hitos.sql
 *
 * @author Javier Otero
 *
 * @brief Carga el catálogo patrimonial y sus asociaciones obligatorias.
 *
 * @spec SDD-TP-06
 *
 * @dataset Cinco categorías, diez ubicaciones, siete franjas de
 * horario, diez hitos, diez clasificaciones, diez registros de
 * ubicación y 35 asociaciones de apertura.
 *
 * @source Nombres ficticios, coordenadas y elevaciones aproximadas y
 * horarios simulados. No constituyen lugares turísticos verificados.
 *
 * @dependencies territorio-catalogo.sql: estados, municipios y
 * parroquias; la asociación SE_UBICA_EN se completa con la
 * infraestructura vial en una fase posterior.
 *
 * @tables categoria, ubicacion_geografica, horario, hito, clasifica,
 * registra, abre
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details Cinco hitos son de libre acceso y cinco tienen horario
 * diario de 09:00 a 17:00. Todos se cargan disponibles, sin altura
 * dentro de estructura. La clasificación y ubicación permiten
 * reutilizar el catálogo en rutas, servicios cercanos, credenciales,
 * anclajes, eventos y reportes.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. RR-13, RR-14, RR-75 y RR-77 se relacionan con la
 * categoría, ubicación y coherencia del horario respecto al libre
 * acceso. Se conservan las asociaciones originales.
 *
 * @note Todas las inserciones omiten conflictos; la carga no reconcilia
 * datos existentes ni garantiza corregir estados previos.
 *
 * @see specs/territory-heritage/patrimonio-hitos/spec.md
 *
 * @see database/05_datos/territorio-catalogo.sql
 *
 * @see database/05_datos/patrimonio-anclajes-3d.sql
 *
 * @see database/05_datos/rutas-gestion.sql
 *
 * @see database/03_reglas/patrimonio-hitos.sql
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
 * @brief Registrar el catálogo compartido de categorías patrimoniales.
 *
 * @details Las cinco denominaciones se insertan antes de clasifica.
 * Pueden reutilizarse para varios hitos y sirven de opciones de
 * clasificación y exploración. ON CONFLICT DO NOTHING conserva las
 * denominaciones existentes.
 *
 * @see categoria
 *
 * @see clasifica
 *
 * @see fn_consultar_categorias
 */
INSERT INTO categoria (denominacion) VALUES
    ('Patrimonio histórico'),
    ('Arte y cultura'),
    ('Naturaleza'),
    ('Paisaje'),
    ('Museo')
ON CONFLICT DO NOTHING;

/**
 * @brief Registrar las ubicaciones geográficas de referencia.
 *
 * @details Las diez ternas de latitud, longitud y elevación se insertan
 * antes de registra. La ubicación se identifica por sus tres atributos
 * y no por el nombre del hito.
 *
 * Las coordenadas son aproximadas, no mediciones de campo. La omisión
 * de conflictos permite compartir este catálogo con comercios y
 * paradas, sin modificar las coordenadas de una fila existente.
 *
 * @see ubicacion_geografica
 *
 * @see registra
 */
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

/**
 * @brief Registrar las franjas de apertura del catálogo común.
 *
 * @details Se carga una franja de 09:00 a 17:00 por cada día de la
 * semana. La clave del horario combina día, apertura y cierre. Estas
 * siete filas se reutilizan en abre para los hitos que requieren
 * horario.
 *
 * La carga del catálogo no asigna todavía horarios a un hito concreto y
 * no implica que los hitos de libre acceso tengan una restricción
 * horaria.
 *
 * @see horario
 *
 * @see abre
 */
INSERT INTO horario (dia_semana, hora_apertura, hora_cierre) VALUES
    ('lunes', '09:00', '17:00'),
    ('martes', '09:00', '17:00'),
    ('miércoles', '09:00', '17:00'),
    ('jueves', '09:00', '17:00'),
    ('viernes', '09:00', '17:00'),
    ('sábado', '09:00', '17:00'),
    ('domingo', '09:00', '17:00')
ON CONFLICT DO NOTHING;

/**
 * @brief Registrar los diez hitos de demostración.
 *
 * @details Cada hito se identifica por estado, municipio, parroquia y
 * nombre. Los cinco de libre acceso son Centro histórico, Jardín,
 * Mirador costero, Paseo lacustre y Plaza; los cinco restantes
 * requieren franjas de apertura.
 *
 * Todos se insertan con estado operativo disponible y
 * altura_dentro_estructura nula. La descripción común explicita su
 * naturaleza ficticia. Las categorías y ubicaciones se vinculan en las
 * siguientes sentencias.
 *
 * @see hito
 *
 * @see parroquia
 *
 * @see clasifica
 *
 * @see registra
 */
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

/**
 * @brief Clasificar los hitos del catálogo.
 *
 * @details Se crea una asociación por cada hito con una de las cinco
 * categorías previamente registradas. Patrimonio histórico y Arte y
 * cultura se reutilizan en varios hitos. La relación clasifica permite
 * representar las categorías sin duplicar su denominación en la entidad
 * hito.
 *
 * La muestra carga una categoría por hito; no afirma que el modelo
 * limite cada hito a una única categoría.
 *
 * @see clasifica
 *
 * @see categoria
 *
 * @see hito
 */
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

/**
 * @brief Vincular cada hito con su ubicación.
 *
 * @details Las diez asociaciones reutilizan exactamente las ternas de
 * coordenadas cargadas en ubicacion_geografica. Cada referencia
 * identifica el hito mediante sus cuatro atributos territoriales y
 * nominales.
 *
 * Registrar una ubicación no equivale a asociar un tramo vial: la
 * relación se_ubica_en pertenece a la integración posterior de la
 * infraestructura.
 *
 * @see registra
 *
 * @see ubicacion_geografica
 *
 * @see hito
 */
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

/**
 * @brief Asignar horarios únicamente a los hitos de acceso restringido.
 *
 * @details Galería cultural, Casa patrimonial, Centro andino, Museo y
 * Espacio cultural reciben siete asociaciones cada uno, para 35 filas
 * en total. Todos los intervalos son de 09:00 a 17:00, uno por día para
 * cada hito.
 *
 * Los cinco hitos de libre acceso no aparecen en abre. La separación
 * mantiene el significado de libre_acceso y permite demostrar la
 * validación de horarios en las reservas. No se añaden filas de horario
 * para días no enumerados.
 *
 * @see abre
 *
 * @see horario
 *
 * @see fn_horario_credencial
 */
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