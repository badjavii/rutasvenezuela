-- ============================================================
/**
 * @file database/05_datos/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Carga incidencias ficticias para transbordos y desvíos.
 * @spec SDD-MR-06
 * @dataset Incidencias activa y preliminar sobre tramos de paradas; fechas relativas a la
 * carga.
 * @dependencies movilidad-paradas, movilidad-vias-y-tramos, demo-dependencias-javier.
 * @tables incidencia, genera, afecta_tramo
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @note La capacidad no tiene tablas: inserta en incidencias-gestion (Javier) con las
 * mismas reglas y actores que demo-dependencias-javier.sql. RR-18, RR-84 a RR-89
 * y RR-92 se verifican al COMMIT de build.sql. Narrativas con prefijo DEMO-S.
 */
-- ============================================================

-- Qué permite demostrar:
-- - HU-05 y VA-2: la parada MET-CHA-04 (Ruta histórica de Caracas y Ruta verde del
--   este) está en el tramo 1 de la Avenida Principal de Chacao, con una incidencia
--   activa. Sus tramos conectados (Avenida Principal de Chacao 2 y Bulevar Central 2)
--   no tienen incidencias activas: son los desvíos.
-- - HU-05 y VA-2: la parada BUS-PET-07 está en un tramo con una incidencia preliminar,
--   que solo se muestra como aviso.
-- Las fechas se calculan desde hoy, como en los datos de Javier, para que la activa no
-- venza antes de la defensa.

SET search_path TO rutasvzla, public, extensions;

DO $$
DECLARE
    v_hoy DATE := (statement_timestamp() AT TIME ZONE 'America/Caracas')::date;
    v_numero incidencia.numero_reporte%TYPE;
BEGIN
    -- Activa, reportada por el funcionario de demostración (RR-86): no requiere verificación.
    INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo,
                            fecha_estimada_resolucion)
        VALUES ((v_hoy - 2) + TIME '07:30', 'medio', 'DEMO-S: Obras en la avenida, paso cerrado', 'activa', v_hoy + 10)
        RETURNING numero_reporte INTO v_numero;
    INSERT INTO genera SELECT v_numero, f.id_cuenta FROM cuenta_funcionario f WHERE f.cedula_funcionario = 'DEMO-J-F';
    INSERT INTO afecta_tramo VALUES (v_numero, 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 1);

    -- Preliminar, reportada por un visitante (RR-87): sin verificación ni cierre.
    INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo,
                            fecha_estimada_resolucion)
        VALUES ((v_hoy - 1) + TIME '18:00', 'bajo', 'DEMO-S: Semáforo intermitente', 'preliminar', v_hoy + 3)
        RETURNING numero_reporte INTO v_numero;
    INSERT INTO genera SELECT v_numero, v.id_cuenta FROM cuenta_visitante v WHERE v.cedula_pasaporte = 'DEMO-S-V1';
    INSERT INTO afecta_tramo VALUES (v_numero, 'Miranda', 'Sucre', 'Calle Miranda de Petare', 1);
END
$$;
