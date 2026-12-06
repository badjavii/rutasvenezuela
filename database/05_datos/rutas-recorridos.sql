-- ============================================================
/**
 * @file database/05_datos/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Carga recorridos ficticios para HU-21, VA-1 y RP-3.
 * @spec SDD-MR-05
 * @dataset Recorridos completos, abandonados y en curso, con pasos y fechas de noviembre y
 * diciembre.
 * @dependencies rutas-gestion, demo-dependencias-sebastian, patrimonio-hitos.
 * @tables recorrido, realiza, sobre, transita
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @note RR-44, RR-45, RR-112, RR-114 y RR-115 se verifican al COMMIT de build.sql.
 */
-- ============================================================

-- Qué permite demostrar:
-- - HU-21: recorridos completados, abandonados y uno en curso de los visitantes DEMO-S.
-- - VA-1: en la Ruta histórica de Caracas, abandonos después del primer y del segundo
--   hito, y tiempos distintos entre hitos; en noviembre y diciembre, para el filtro
--   de fechas.
-- - RP-3: afluencia en rutas de Libertador, Baruta y Sucre, municipios de la
--   competencia de los entes DEMO-J. Se suman a los tres recorridos de Javier.
-- - Un recorrido sobre la ruta dinámica pública de otro visitante (RR-112).

SET search_path TO rutasvzla, public, extensions;

DO $$
DECLARE
    v_rec RECORD;
    v_id recorrido.id_recorrido%TYPE;
    v_n INTEGER;
BEGIN
    FOR v_rec IN SELECT * FROM (VALUES
            -- Ruta histórica de Caracas: centro histórico, galería cultural, casa patrimonial.
            ('DEMO-S-V1', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
             '2026-11-08 08:00', '2026-11-08 11:00', 'completado', ARRAY['08:15', '09:30', '10:40']),
            ('DEMO-S-V2', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
             '2026-11-14 08:30', '2026-11-14 11:45', 'completado', ARRAY['08:40', '10:05', '11:20']),
            ('DEMO-S-V3', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
             '2026-11-21 09:00', '2026-11-21 10:30', 'abandonado', ARRAY['09:10']),
            ('DEMO-S-V1', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
             '2026-11-29 08:00', '2026-11-29 10:20', 'abandonado', ARRAY['08:10', '09:40']),
            ('DEMO-S-V2', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas',
             '2026-12-04 08:00', '2026-12-04 09:00', 'abandonado', ARRAY['08:20']),
            -- Ruta verde del este: jardín, galería cultural.
            ('DEMO-S-V3', 'Miranda', 'Baruta', 'Ruta verde del este',
             '2026-11-10 07:00', '2026-11-10 09:00', 'completado', ARRAY['07:10', '08:30']),
            ('DEMO-S-V1', 'Miranda', 'Baruta', 'Ruta verde del este',
             '2026-11-22 07:30', '2026-11-22 09:15', 'completado', ARRAY['07:35', '08:50']),
            ('DEMO-S-V2', 'Miranda', 'Baruta', 'Ruta verde del este',
             '2026-11-30 07:00', '2026-11-30 08:00', 'abandonado', ARRAY['07:15']),
            -- Ruta Petare-Higuerote: sigue en curso.
            ('DEMO-S-V3', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote',
             '2026-12-04 06:30', NULL, NULL, ARRAY['06:45']),
            -- Ruta dinámica pública de DEMO-S-V1, recorrida por DEMO-S-V3.
            ('DEMO-S-V3', 'Distrito Capital', 'Libertador', 'Paseo del centro',
             '2026-11-27 15:00', '2026-11-27 16:30', 'completado', ARRAY['15:05', '16:00'])
        ) AS r(visitante, estado, municipio, ruta, inicio, fin, final, pasos) LOOP
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES (v_rec.inicio::TIMESTAMP, v_rec.fin::TIMESTAMP, v_rec.final)
            RETURNING id_recorrido INTO v_id;
        INSERT INTO realiza VALUES (v_id, v_rec.visitante);
        INSERT INTO sobre VALUES (v_id, v_rec.estado, v_rec.municipio, v_rec.ruta);
        -- Cada paso es el hito de la posición correspondiente en la secuencia de la ruta.
        FOR v_n IN 1 .. array_length(v_rec.pasos, 1) LOOP
            INSERT INTO transita (id_recorrido, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito,
                                  fecha_hora_paso)
            SELECT v_id, c.estado_hito, c.municipio_hito, c.parroquia_hito, c.nombre_hito,
                   (v_rec.inicio::DATE || ' ' || v_rec.pasos[v_n])::TIMESTAMP
            FROM conforma c
            WHERE (c.estado_ruta, c.municipio_ruta, c.nombre_ruta) = (v_rec.estado, v_rec.municipio, v_rec.ruta)
            ORDER BY c.orden
            OFFSET v_n - 1 LIMIT 1;
        END LOOP;
    END LOOP;
END
$$;
