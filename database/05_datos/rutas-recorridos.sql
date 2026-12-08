-- ============================================================
/**
 * @file database/05_datos/rutas-recorridos.sql
 *
 * @author Sebastián Armas
 *
 * @brief Carga recorridos y pasos para HU-21, VA-1 y RP-3.
 *
 * @spec SDD-MR-05
 *
 * @dataset Diez recorridos: cinco completados, cuatro abandonados y uno
 * en curso. Se registran 18 pasos por hitos.
 *
 * @source Historial ficticio con fechas fijas de noviembre y diciembre
 * de 2026.
 *
 * @dependencies rutas-gestion.sql, demo-dependencias-sebastian.sql,
 * patrimonio-hitos.sql.
 *
 * @tables recorrido, realiza, sobre, transita
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details La Ruta histórica de Caracas incluye abandonos tras el
 * primer y segundo hito y tiempos de paso diferentes. La Ruta verde del
 * este aporta recorridos completos y abandonados; Petare-Higuerote
 * conserva un recorrido en curso. Paseo del centro muestra que otro
 * visitante puede recorrer una ruta dinámica pública. El conjunto se
 * complementa con los tres recorridos de demo-dependencias-javier.sql.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. RR-44, RR-45, RR-112 y RR-115 se comprueban mediante
 * restricciones diferidas. RR-114 comprueba los pasos al escribir y al
 * modificar los límites del recorrido; no se difiere al COMMIT por ese
 * motivo.
 *
 * @note No usa ON CONFLICT; repetir la carga puede crear nuevos
 * recorridos con identificadores generados y alterar los reportes.
 *
 * @see specs/mobility-routes/rutas-recorridos/spec.md
 *
 * @see database/05_datos/demo-dependencias-javier.sql
 *
 * @see database/03_reglas/rutas-recorridos.sql
 *
 * @see database/03_reglas/rutas-tiempos-y-desvios.sql
 *
 * @see database/03_reglas/reportes-afluencia.sql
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
 * @brief Construir el historial de recorridos de los visitantes DEMO-S.
 *
 * @details El bloque recorre una matriz VALUES con visitante, clave de
 * ruta, inicio, fin, estado final y arreglo de horas de paso. Los
 * registros históricos no se recalculan al día de carga. El recorrido
 * en curso conserva fin y estado nulos.
 *
 * RETURNING recupera el identificador generado y permite vincular
 * realiza, sobre y transita sin suponer valores de secuencia. Los pasos
 * se obtienen de los hitos de conforma ordenados por posición, no de
 * las paradas.
 *
 * La matriz permite contrastar el historial personal, los tiempos entre
 * hitos, el último paso antes del abandono y los agregados
 * territoriales de afluencia.
 *
 * @see recorrido
 *
 * @see realiza
 *
 * @see sobre
 *
 * @see transita
 *
 * @see fn_tiempos_ruta
 *
 * @see fn_reporte_afluencia
 */
DO $$
DECLARE
    v_rec RECORD;
    v_id recorrido.id_recorrido%TYPE;
    v_n INTEGER;
BEGIN
    /**
     * @brief Definir los diez recorridos de la muestra.
     *
     * @details Cinco pertenecen a Ruta histórica de Caracas, tres a
     * Ruta verde del este, uno a Ruta Petare-Higuerote y uno a Paseo
     * del centro. Los viajes de la ruta histórica cubren noviembre y
     * diciembre, con abandonos tras uno o dos hitos.
     *
     * @see recorrido
     */
    FOR v_rec IN SELECT * FROM (VALUES
            -- Ruta histórica: dos completos y tres abandonados.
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
            -- Ruta verde: dos completos y un abandonado.
            ('DEMO-S-V3', 'Miranda', 'Baruta', 'Ruta verde del este',
             '2026-11-10 07:00', '2026-11-10 09:00', 'completado', ARRAY['07:10', '08:30']),
            ('DEMO-S-V1', 'Miranda', 'Baruta', 'Ruta verde del este',
             '2026-11-22 07:30', '2026-11-22 09:15', 'completado', ARRAY['07:35', '08:50']),
            ('DEMO-S-V2', 'Miranda', 'Baruta', 'Ruta verde del este',
             '2026-11-30 07:00', '2026-11-30 08:00', 'abandonado', ARRAY['07:15']),
            -- Recorrido en curso, sin fin ni estado final.
            ('DEMO-S-V3', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote',
             '2026-12-04 06:30', NULL, NULL, ARRAY['06:45']),
            -- Ruta dinámica pública recorrida por otro visitante.
            ('DEMO-S-V3', 'Distrito Capital', 'Libertador', 'Paseo del centro',
             '2026-11-27 15:00', '2026-11-27 16:30', 'completado', ARRAY['15:05', '16:00'])
        ) AS r(visitante, estado, municipio, ruta, inicio, fin, final, pasos) LOOP
        /**
         * @brief Registrar la cabecera y las asociaciones obligatorias.
         *
         * @details Los textos de inicio y fin se convierten a
         * TIMESTAMP; un fin nulo permanece nulo. RETURNING recupera el
         * ID para identificar el visitante y la ruta en realiza y
         * sobre. La ruta pública de DEMO-S-V1 se recorre con DEMO-S-V3,
         * escenario de RR-112.
         *
         * @see realiza
         *
         * @see sobre
         */
        INSERT INTO recorrido (fecha_hora_inicio, fecha_hora_fin, estado_recorrido)
            VALUES (v_rec.inicio::TIMESTAMP, v_rec.fin::TIMESTAMP, v_rec.final)
            RETURNING id_recorrido INTO v_id;
        INSERT INTO realiza VALUES (v_id, v_rec.visitante);
        INSERT INTO sobre VALUES (v_id, v_rec.estado, v_rec.municipio, v_rec.ruta);
        /**
         * @brief Registrar los pasos por los hitos en su orden
         * relativo.
         *
         * @details El arreglo contiene las horas de los pasos
         * efectivamente registrados. En cada iteración, ORDER BY
         * c.orden con OFFSET v_n - 1 LIMIT 1 selecciona el hito
         * correspondiente dentro de conforma; no usa la numeración de
         * usa. La fecha del inicio se concatena con la hora del arreglo
         * y se convierte a TIMESTAMP.
         *
         * La sentencia supone que existen suficientes hitos para los
         * pasos enumerados. Si OFFSET supera las filas disponibles,
         * SELECT no devuelve una fila y no se inserta ese paso. Los
         * datos originales se diseñaron para evitar ese caso.
         *
         * @see conforma
         *
         * @see transita
         *
         * @see RR-114
         */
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