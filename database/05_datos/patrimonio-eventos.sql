-- ============================================================
/**
 * @file database/05_datos/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Carga eventos ficticios asociados a hitos.
 * @spec SDD-TP-05
 * @dataset Seis eventos entre el 8 y el 13 de diciembre de 2026; no son actividades reales.
 * @dependencies patrimonio-hitos.
 * @tables evento
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 */
-- ============================================================

-- 05_datos/patrimonio-eventos.sql
-- Responsable: Javier Otero

-- Eventos ficticios para la demostración; no son actividades reales.
SET search_path TO rutasvzla, public, extensions;

INSERT INTO evento (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, nombre_evento, fecha_inicio) VALUES
    ('Distrito Capital', 'Libertador', 'Catedral', 'Centro histórico de demostración', 'Jornada cultural de demostración', '2026-12-08'),
    ('Miranda', 'Chacao', 'Chacao', 'Galería cultural de demostración', 'Jornada cultural de demostración', '2026-12-09'),
    ('Miranda', 'Baruta', 'El Cafetal', 'Jardín de demostración', 'Jornada cultural de demostración', '2026-12-10'),
    ('Miranda', 'Sucre', 'Petare', 'Casa patrimonial de demostración', 'Jornada cultural de demostración', '2026-12-11'),
    ('Miranda', 'Brión', 'Higuerote', 'Mirador costero de demostración', 'Jornada cultural de demostración', '2026-12-12'),
    ('Mérida', 'Libertador', 'Milla', 'Centro andino de demostración', 'Jornada cultural de demostración', '2026-12-13')
ON CONFLICT DO NOTHING;
