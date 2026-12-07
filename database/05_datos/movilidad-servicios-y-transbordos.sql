-- ============================================================
/**
 * @file database/05_datos/movilidad-servicios-y-transbordos.sql
 *
 * @author Sebastián Armas
 *
 * @brief Prepara incidencias en tramos para demostrar transbordos y
 * desvíos.
 *
 * @spec SDD-MR-06
 *
 * @dataset Dos incidencias: una activa sobre el tramo de MET-CHA-04 y
 * otra preliminar sobre el tramo de BUS-PET-07.
 *
 * @source Narrativas ficticias con prefijo DEMO-S; fechas calculadas en
 * Caracas.
 *
 * @dependencies movilidad-paradas.sql, movilidad-vias-y-tramos.sql,
 * demo-dependencias-javier.sql (funcionario),
 * demo-dependencias-sebastian.sql (visitante).
 *
 * @tables incidencia, genera, afecta_tramo
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details HU-05 y VA-2: distinguir un bloqueo activo de un aviso
 * preliminar. La incidencia de Chacao afecta la Ruta histórica de
 * Caracas y la Ruta verde del este; los tramos conectados de Avenida
 * Principal de Chacao 2 y Bulevar Central 2 son alternativas del
 * escenario original.
 *
 * @security No crea actores ni cambia sus permisos. Los reportes se
 * vinculan a cuentas de demostración ya cargadas.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note Esta capacidad no tiene tablas propias; utiliza las de
 * incidencias-gestion. RR-18, RR-84 a RR-89 y RR-92 se verifican
 * conforme a las restricciones del modelo. Los plazos relativos no
 * garantizan vigencia indefinida después de cargar. Las fechas
 * relativas no garantizan vigencia indefinida; se conservan los plazos
 * originales.
 *
 * @see specs/mobility-routes/movilidad-servicios-y-transbordos/spec.md
 *
 * @see database/05_datos/incidencias-gestion.sql
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/movilidad-servicios-y-transbordos.sql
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
 * @brief Preparación de fechas y número de reporte.
 *
 * @details v_hoy representa el día de carga en Caracas. El número
 * generado en cada INSERT se reutiliza en genera y afecta_tramo.
 *
 * La carga reutiliza las tablas de incidencias y las identidades ya
 * pobladas. No crea una estructura propia de la capacidad de
 * transbordos.
 *
 * @see incidencia
 *
 * @see genera
 *
 * @see afecta_tramo
 */
DO $$
DECLARE
    v_hoy DATE := (statement_timestamp() AT TIME ZONE 'America/Caracas')::date;
    v_numero incidencia.numero_reporte%TYPE;
BEGIN

    /**
     * @brief Incidencia activa de Chacao (RR-86).
     *
     * @details Reportada por DEMO-J-F, con detección dos días antes a
     * las 07:30 y plazo diez días después. Afecta el tramo 1 de Avenida
     * Principal de Chacao, donde se sitúa MET-CHA-04. En el escenario
     * original bloquea el transbordo y permite consultar alternativas
     * conectadas; no requiere verificación por su origen institucional.
     *
     * El escenario prevé como alternativas Avenida Principal de Chacao
     * 2 y Bulevar Central 2. La selección efectiva depende de la
     * conectividad, estado de vía y demás filtros de las consultas.
     *
     * @see fn_paradas_transbordo
     *
     * @see fn_desvios_ruta
     */
    INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo,
                            fecha_estimada_resolucion)
        VALUES ((v_hoy - 2) + TIME '07:30', 'medio', 'DEMO-S: Obras en la avenida, paso cerrado', 'activa', v_hoy + 10)
        RETURNING numero_reporte INTO v_numero;
    INSERT INTO genera SELECT v_numero, f.id_cuenta FROM cuenta_funcionario f WHERE f.cedula_funcionario = 'DEMO-J-F';
    INSERT INTO afecta_tramo VALUES (v_numero, 'Miranda', 'Chacao', 'Avenida Principal de Chacao', 1);

    /**
     * @brief Incidencia preliminar de Petare (RR-87).
     *
     * @details Reportada por DEMO-S-V1, con detección un día antes a
     * las 18:00 y plazo tres días después. Afecta el tramo 1 de Calle
     * Miranda de Petare, donde está BUS-PET-07. Se presenta como aviso,
     * sin registrar verificación ni cierre.
     *
     * La incidencia preliminar se conserva como tal y no se convierte
     * en activa durante la carga. La asociación se realiza por la clave
     * completa del tramo, no por el código de parada.
     *
     * @see fn_paradas_transbordo
     *
     * @see fn_desvios_ruta
     */
    INSERT INTO incidencia (fecha_hora_deteccion, nivel_severidad, narrativa_evento, estado_operativo,
                            fecha_estimada_resolucion)
        VALUES ((v_hoy - 1) + TIME '18:00', 'bajo', 'DEMO-S: Semáforo intermitente', 'preliminar', v_hoy + 3)
        RETURNING numero_reporte INTO v_numero;
    INSERT INTO genera SELECT v_numero, v.id_cuenta FROM cuenta_visitante v WHERE v.cedula_pasaporte = 'DEMO-S-V1';
    INSERT INTO afecta_tramo VALUES (v_numero, 'Miranda', 'Sucre', 'Calle Miranda de Petare', 1);
END
$$;