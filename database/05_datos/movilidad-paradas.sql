-- ============================================================
/**
 * @file database/05_datos/movilidad-paradas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Puebla paradas de transporte, equipamientos, ubicaciones,
 * horarios y asociaciones.
 *
 * @spec SDD-MR-02
 *
 * @dataset 13 paradas ficticias, cuatro modalidades, tres estados
 * operativos, tres niveles de adecuación y seis tipos de equipamiento.
 *
 * @source Paradas y datos de transporte simulados; coordenadas
 * aproximadas, tarifas y horarios de demostración, no información
 * operativa real.
 *
 * @dependencies movilidad-vias-y-tramos.sql (vías y tramos habilitados
 * inicialmente), patrimonio-hitos.sql (hitos cercanos), catálogos
 * compartidos de ubicación y horario.
 *
 * @tables parada_transporte, equipamiento_urbano, ubicacion_geografica,
 * se_localiza, esta_en, horario_parada_demo (temporal), horario,
 * funciona, cercana, via (actualización).
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details HU-16: administración de paradas y asociaciones. HU-04:
 * paradas vinculadas a hitos. HU-05: escenario de transbordo bloqueado
 * al cerrar la vía de BUS-GUA-13 después de registrarla.
 *
 * @security Carga de construcción; no se conceden permisos ni se
 * insertan cuentas.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note RR-31, RR-32 y RR-33 se comprueban al confirmar según la
 * documentación original. El uso de ON CONFLICT DO NOTHING se limita a
 * catálogos compartidos. La tabla temporal de horarios desaparece al
 * confirmar. RR-101 se relaciona con los intervalos de horario no
 * superpuestos.
 *
 * @see specs/mobility-routes/movilidad-paradas/spec.md
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/movilidad-paradas.sql
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la carga de datos.
 *
 * @details Prioriza rutasvzla para resolver los objetos no calificados.
 * Los demás esquemas conservan el orden indicado: rutasvzla, public,
 * extensions. SET configura la búsqueda de la sesión; si la transacción
 * confirma, puede persistir hasta otra modificación.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza. Esta sentencia no modifica el search_path fijado dentro de
 * las rutinas.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Catálogo de paradas.
 *
 * @details Carga trece terminales con distintas modalidades, tarifas,
 * niveles de adecuación, estados, frecuencias y aforos. Incluye
 * BUS-GUA-13 para el escenario posterior de cierre de vía.
 *
 * La clave codigo_terminal identifica las filas que se reutilizan en
 * equipamiento, ubicación, tramo, horario y cercanía. Los nombres y
 * tarifas son de demostración.
 *
 * @see parada_transporte
 */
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

/**
 * @brief Equipamiento de las paradas.
 *
 * @details Registra los tipos de equipamiento mediante el código de
 * terminal; una parada puede tener varios, y BUS-GUA-13 no recibe
 * equipamiento en este bloque.
 *
 * Las asociaciones representan seis tipos de equipamiento. La ausencia
 * de filas de equipamiento de una parada no se sustituye por un valor
 * ficticio.
 *
 * @see equipamiento_urbano
 */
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

/**
 * @brief Ubicaciones compartidas (RR-31).
 *
 * @details Crea las trece coordenadas aproximadas con elevación. ON
 * CONFLICT DO NOTHING permite reutilizar ubicaciones existentes del
 * catálogo.
 *
 * El catálogo de coordenadas se inserta antes de se_localiza para
 * satisfacer su referencia. Los conflictos se omiten únicamente en el
 * catálogo compartido.
 *
 * @see ubicacion_geografica
 */
INSERT INTO ubicacion_geografica (latitud, longitud, elevacion) VALUES
    (10.5050, -66.9160, 905), (10.5005, -66.9010, 890), (10.4960, -66.8780, 880),
    (10.4960, -66.8540, 872), (10.4935, -66.8490, 875), (10.4690, -66.8450, 925),
    (10.4780, -66.8100, 852), (10.4840, -66.1000, 3), (8.6020, -71.1420, 1605),
    (10.6410, -71.6110, 12), (10.1850, -68.0030, 468), (10.0660, -69.3220, 562),
    (10.4880, -66.8950, 885)
ON CONFLICT DO NOTHING;

/**
 * @brief Asociación de ubicación (RR-31).
 *
 * @details Relaciona cada terminal con la clave completa de su
 * ubicación: latitud, longitud y elevación.
 *
 * Se reutiliza la misma terna de coordenadas de la carga anterior. La
 * relación vincula cada terminal con su punto y no con el centro de un
 * municipio.
 *
 * @see se_localiza
 */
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

/**
 * @brief Asignación al tramo (RR-32).
 *
 * @details Relaciona cada terminal con el estado, municipio, vía y
 * número de tramo previamente cargado. Las vías están habilitadas en
 * este punto; el cierre de Puente Guaire se realiza al final.
 *
 * La asociación identifica un tramo por cuatro atributos. La vía Puente
 * Guaire se cierra después de registrar esta relación para representar
 * un cambio posterior de disponibilidad.
 *
 * @see esta_en
 */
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

/**
 * @brief Tabla de preparación de horarios.
 *
 * @details Almacena arreglos de días y sus intervalos para evitar
 * repetir manualmente cada día. ON COMMIT DROP elimina esta tabla
 * temporal al confirmar la transacción.
 *
 * La tabla temporal agrupa días que comparten horario; no forma parte
 * del catálogo persistente. Su ciclo de vida exige ejecutar los bloques
 * dentro de una transacción común.
 *
 * @see horario_parada_demo
 */
CREATE TEMPORARY TABLE horario_parada_demo (
    codigo_terminal VARCHAR(30),
    dias VARCHAR(30)[],
    hora_apertura TIME,
    hora_cierre TIME
) ON COMMIT DROP;

/**
 * @brief Franjas de funcionamiento (RR-33 y RR-101).
 *
 * @details Cada terminal dispone de uno o varios grupos de días. Los
 * grupos no se superponen para una misma parada; hay como máximo un
 * intervalo por día.
 *
 * Capitolio diferencia días laborables de fines de semana. Otras
 * paradas funcionan solo determinados días; no se presupone que cada
 * terminal tenga servicio toda la semana.
 *
 * @see horario_parada_demo
 */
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

/**
 * @brief Expansión del catálogo de horarios.
 *
 * @details CROSS JOIN LATERAL unnest transforma cada arreglo de días en
 * filas. DISTINCT reduce las franjas repetidas y ON CONFLICT DO NOTHING
 * reutiliza las ya existentes.
 *
 * LATERAL permite que unnest lea el arreglo de la fila de origen.
 * DISTINCT opera sobre día y horas, sin el código de terminal, para
 * compartir claves de horario.
 *
 * @see horario
 */
INSERT INTO horario (dia_semana, hora_apertura, hora_cierre)
    SELECT DISTINCT d.dia, h.hora_apertura, h.hora_cierre
    FROM horario_parada_demo h CROSS JOIN LATERAL unnest(h.dias) AS d(dia)
ON CONFLICT DO NOTHING;

/**
 * @brief Asociación de los horarios a las paradas.
 *
 * @details La misma expansión conserva el código de terminal para crear
 * la relación funciona con cada franja del catálogo.
 *
 * A diferencia del catálogo, esta proyección conserva codigo_terminal.
 * La misma franja puede quedar asociada a varias paradas sin crear otra
 * fila de horario.
 *
 * @see funciona
 */
INSERT INTO funciona (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
    SELECT h.codigo_terminal, d.dia, h.hora_apertura, h.hora_cierre
    FROM horario_parada_demo h CROSS JOIN LATERAL unnest(h.dias) AS d(dia);

/**
 * @brief Hitos cercanos (HU-16.1, criterio 7).
 *
 * @details Asocia terminales con hitos existentes utilizando las cuatro
 * columnas de la clave patrimonial. Las relaciones permiten consultar
 * paradas cercanas durante HU-04.
 *
 * Se registran once asociaciones de cercanía explícitas. No se calculan
 * distancias geográficas en esta sentencia; se conservan las relaciones
 * del escenario.
 *
 * @see cercana
 */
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

/**
 * @brief Cierre posterior de Puente Guaire (HU-05).
 *
 * @details Cambia estado_via a cierre total por mantenimiento una vez
 * registrada BUS-GUA-13. La parada conserva su relación con el tramo;
 * el escenario permite observar el transbordo bloqueado por el estado
 * de la vía.
 *
 * El UPDATE afecta a la vía identificada por estado, municipio y
 * nombre. No elimina el tramo ni la parada; las consultas de transbordo
 * deben distinguir existencia de disponibilidad operativa.
 *
 * @see via
 *
 * @see fn_paradas_transbordo
 */
UPDATE via SET estado_via = 'cierre total por mantenimiento'
WHERE nombre_estado = 'Distrito Capital' AND nombre_municipio = 'Libertador' AND nombre_via = 'Puente Guaire';