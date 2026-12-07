-- ============================================================
/**
 * @file database/05_datos/rutas-gestion.sql
 *
 * @author Sebastián Armas
 *
 * @brief Carga rutas fijas y dinámicas con sus secuencias para HU-17,
 * HU-03 y HU-25.
 *
 * @spec SDD-MR-04
 *
 * @dataset Cuatro rutas fijas y dos dinámicas, 13 asociaciones de hito,
 * diez asociaciones de parada y dos creadores.
 *
 * @source Rutas, duraciones, preferencias y secuencias ficticias para
 * demostrar el modelo; no son recomendaciones reales de viaje.
 *
 * @dependencies patrimonio-hitos.sql, movilidad-paradas.sql y
 * demo-dependencias-sebastian.sql: hitos, terminales y visitantes
 * existentes.
 *
 * @tables ruta_turistica, ruta_fija, conforma, usa, ruta_dinamica, crea
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details Las rutas fijas cubren dificultad baja, media y alta, y
 * cruzan límites municipales. Las secuencias comparten paradas y
 * contienen paradas consecutivas entre hitos. Las rutas dinámicas
 * tienen visibilidad pública o privada y se componen únicamente de
 * hitos en esta muestra.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. RR-34, RR-35, RR-36 y RR-108 a RR-111 se comprueban
 * mediante restricciones diferidas; RR-107 se comprueba al escribir.
 * Las rutas se construyen mediante varias inserciones en una misma
 * transacción.
 *
 * @note No se crean visitantes en este archivo ni se omiten conflictos;
 * requiere un conjunto de rutas no poblado.
 *
 * @see specs/mobility-routes/rutas-gestion/spec.md
 *
 * @see database/05_datos/rutas-recorridos.sql
 *
 * @see database/05_datos/guias-contrataciones.sql
 *
 * @see database/03_reglas/rutas-gestion.sql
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
 * @brief Registrar las cuatro rutas fijas en la entidad general.
 *
 * @details Las duraciones estimadas son 180, 150, 360 y 300 minutos.
 * Las horas recomendadas de inicio y las dificultades se conservan
 * según el escenario. La clave de cada ruta identifica su estado y
 * municipio de origen, no todos los territorios que recorre.
 *
 * @see ruta_turistica
 *
 * @see municipio
 */
INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta, duracion_estimada,
                            mejor_horario_inicio, nivel_dificultad) VALUES
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', 180, '08:00', 'baja'),
    ('Miranda', 'Baruta', 'Ruta verde del este', 150, '07:00', 'media'),
    ('Miranda', 'Sucre', 'Ruta Petare-Higuerote', 360, '06:00', 'alta'),
    ('Carabobo', 'Valencia', 'Ruta cultural del centro-occidente', 300, '08:00', 'media');

/**
 * @brief Especializar las cuatro rutas como fijas.
 *
 * @details Se reutilizan las claves previamente insertadas en
 * ruta_turistica. La relación ruta_fija representa la especialización;
 * las filas no deben coexistir con su contraparte dinámica para la
 * misma clave (RR-35).
 *
 * @see ruta_fija
 *
 * @see fn_verificar_tipo_ruta
 */
INSERT INTO ruta_fija (nombre_estado, nombre_municipio, nombre_ruta) VALUES
    ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas'),
    ('Miranda', 'Baruta', 'Ruta verde del este'),
    ('Miranda', 'Sucre', 'Ruta Petare-Higuerote'),
    ('Carabobo', 'Valencia', 'Ruta cultural del centro-occidente');

/**
 * @brief Asociar los hitos de las rutas fijas en orden de recorrido.
 *
 * @details Se registran nueve hitos: tres para la Ruta histórica y dos
 * para cada una de las otras tres rutas. El primero ocupa el orden 1 y
 * pertenece al municipio de origen. Las posiciones 4 y 7, según la
 * ruta, reservan espacios para las paradas de usa.
 *
 * La secuencia todavía está incompleta al terminar este INSERT. Las
 * comprobaciones diferidas permiten completarla dentro de la misma
 * transacción.
 *
 * @see conforma
 *
 * @see fn_verificar_secuencia_ruta
 */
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

/**
 * @brief Completar las secuencias fijas con paradas de transporte.
 *
 * @details Las diez asociaciones ocupan los órdenes libres de conforma.
 * La Ruta histórica queda con siete elementos y las restantes con
 * cuatro, sin huecos ni repeticiones de posición entre hitos y paradas.
 * Cada parada queda entre un hito anterior y uno posterior.
 *
 * MET-CHA-04 y BUS-PET-07 aparecen en dos rutas distintas. Esta
 * reutilización permite demostrar referencias que impiden eliminar una
 * parada mientras esté en uso. No se presupone que todas las paradas de
 * la secuencia estén operativas.
 *
 * @see usa
 *
 * @see conforma
 *
 * @see sp_eliminar_parada
 *
 * @see fn_paradas_transbordo
 */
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

/**
 * @brief Registrar la entidad general de las rutas dinámicas.
 *
 * @details Paseo del centro y Vuelta en bici por Baruta no declaran
 * duración estimada, horario recomendado ni dificultad: esos tres
 * atributos se insertan como NULL. La especialización y el creador se
 * establecen en los bloques siguientes.
 *
 * @see ruta_turistica
 *
 * @see ruta_dinamica
 */
INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta, duracion_estimada,
                            mejor_horario_inicio, nivel_dificultad) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro', NULL, NULL, NULL),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta', NULL, NULL, NULL);

/**
 * @brief Especializar las rutas dinámicas y declarar su visibilidad.
 *
 * @details Paseo del centro es pública y prefiere desplazamiento a pie.
 * Vuelta en bici por Baruta es privada y prefiere bicicleta. La
 * visibilidad es una propiedad de la ruta dinámica; no concede por sí
 * misma acceso a tablas ni permite a otros visitantes editarla.
 *
 * @see ruta_dinamica
 *
 * @see fn_ruta_visible
 */
INSERT INTO ruta_dinamica (nombre_estado, nombre_municipio, nombre_ruta, visibilidad, preferencia_transporte) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro', 'pública', 'a pie'),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta', 'privada', 'bicicleta');

/**
 * @brief Asociar cada ruta dinámica con su visitante creador.
 *
 * @details DEMO-S-V1 crea la ruta pública y DEMO-S-V2 la privada. Los
 * documentos proceden de la carga de actores auxiliares. La asociación
 * crea permite comprobar propiedad y visibilidad; no crea cuentas ni
 * asigna roles PostgreSQL.
 *
 * @see crea
 *
 * @see fn_verificar_creador_ruta
 *
 * @see fn_visitante_actual
 */
INSERT INTO crea (nombre_estado, nombre_municipio, nombre_ruta, cedula_pasaporte) VALUES
    ('Distrito Capital', 'Libertador', 'Paseo del centro', 'DEMO-S-V1'),
    ('Miranda', 'Baruta', 'Vuelta en bici por Baruta', 'DEMO-S-V2');

/**
 * @brief Completar la secuencia de hitos de las rutas dinámicas.
 *
 * @details Cada ruta recibe dos hitos con órdenes 1 y 2. El origen
 * pertenece a su propio municipio y el destino es la Galería cultural
 * de Chacao. No se insertan paradas en las rutas dinámicas de esta
 * muestra.
 *
 * Las secuencias satisfacen el diseño de al menos dos hitos, orden
 * inicial y continuidad; la verificación efectiva queda a cargo de las
 * restricciones de la fase 03.
 *
 * @see conforma
 *
 * @see fn_verificar_secuencia_ruta
 */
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