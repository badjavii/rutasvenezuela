-- ============================================================
/**
 * @file database/05_datos/patrimonio-eventos.sql
 *
 * @author Javier Otero
 *
 * @brief Carga el calendario ficticio de actividades patrimoniales de
 * HU-24.
 *
 * @spec SDD-TP-05
 *
 * @dataset Seis eventos del 8 al 13 de diciembre de 2026, uno en cada
 * uno de seis hitos.
 *
 * @source Actividades, denominaciones y fechas simuladas; no son
 * anuncios de eventos reales.
 *
 * @dependencies patrimonio-hitos.sql: claves completas de los seis
 * hitos de destino.
 *
 * @tables evento
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details La denominación común permite comprobar que un evento se
 * identifica en el contexto de su hito y fecha. Los datos alimentan las
 * consultas y el mantenimiento administrativo, además de la información
 * de la ficha patrimonial.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. Las fechas son literales fijos, no se ajustan a la
 * fecha de reconstrucción.
 *
 * @note La carga omite conflictos mediante ON CONFLICT DO NOTHING; no
 * actualiza eventos existentes.
 *
 * @see specs/territory-heritage/patrimonio-eventos/spec.md
 *
 * @see database/05_datos/patrimonio-hitos.sql
 *
 * @see database/03_reglas/patrimonio-eventos.sql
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
 * @brief Registrar las seis jornadas culturales simuladas.
 *
 * @details Se reutiliza el nombre Jornada cultural de demostración para
 * seis hitos distintos: Centro histórico, Galería cultural, Jardín,
 * Casa patrimonial, Mirador costero y Centro andino. Las fechas de
 * inicio son consecutivas del 8 al 13 de diciembre de 2026.
 *
 * La referencia al hito usa los cuatro componentes de su clave. El
 * nombre repetido no identifica por sí solo un evento; la fecha y el
 * hito forman parte del contexto de identificación. ON CONFLICT DO
 * NOTHING conserva cualquier registro que ya tenga una clave en
 * conflicto.
 *
 * @see evento
 *
 * @see hito
 *
 * @see fn_consultar_eventos
 *
 * @see fn_ficha_hito
 */
INSERT INTO evento (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, nombre_evento, fecha_inicio) VALUES
    ('Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 'Jornada cultural de demostración', '2026-12-08'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'Jornada cultural de demostración', '2026-12-09'),
    ('Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 'Jornada cultural de demostración', '2026-12-10'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'Jornada cultural de demostración', '2026-12-11'),
    ('Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración', 'Jornada cultural de demostración', '2026-12-12'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'Jornada cultural de demostración', '2026-12-13')
ON CONFLICT DO NOTHING;