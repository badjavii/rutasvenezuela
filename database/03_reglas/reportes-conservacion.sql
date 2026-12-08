-- ============================================================
/**
 * @file database/03_reglas/reportes-conservacion.sql
 *
 * @author Javier Otero
 *
 * @brief Implementa los indicadores de conservación patrimonial e
 * incidencias por territorio de competencia (RP-1).
 *
 * @spec SDD-TP-08
 *
 * @functions
 * 1. fn_reporte_conservacion
 * 2. fn_consultar_territorio_conservacion
 *
 * @pre Deben existir hito, competencia e incidencia, y las funciones de
 * identidad, estado vigente y territorio de incidencia deben estar
 * disponibles al ejecutar las consultas.
 *
 * @note Capacidad de lectura que calcula por separado los indicadores
 * patrimoniales y los de incidencias. Utiliza consultas directas y
 * EXISTS, sin expresiones WITH ni subconsultas en SELECT o FROM. No
 * modifica los datos ni el estado operativo de las incidencias.
 *
 * @security Las funciones obtienen la identidad institucional mediante
 * fn_ente_actual(). La fase 04 asigna rv_reader como propietario para
 * aplicar RLS en competencia e incidencia y concede EXECUTE a rol_ente.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de pg_catalog para los objetos
 * del sistema.
 *
 * @note PostgreSQL conserva las reglas implícitas de búsqueda de
 * pg_catalog y pg_temp cuando corresponda.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

-- Qué hace: Reporte RP-1: conservación de hitos e incidencias en el territorio del ente.
/**
 * @brief Calcula los indicadores de conservación patrimonial e
 * incidencias que afectan el territorio de competencia de la
 * institución autenticada (RP-1).
 *
 * @param p_estado Nombre del estado por el cual se filtra el reporte
 * (VARCHAR). NULL no restringe el estado.
 * @param p_municipio Nombre del municipio por el cual se filtra el
 * reporte (VARCHAR). NULL no restringe el municipio.
 *
 * @return JSONB con las siguientes propiedades:
 * - disponibles: Cantidad de hitos disponibles.
 * - en_restauracion: Cantidad de hitos en restauración.
 * - clausurados_temporalmente: Cantidad de hitos clausurados
 * temporalmente.
 * - cerrados_permanentemente: Cantidad de hitos cerrados
 * permanentemente.
 * - incidencias_activas: Cantidad de incidencias con estado efectivo
 * activo.
 * - incidencias_criticas: Cantidad de incidencias activas de severidad
 * crítica.
 * - dias_promedio_resolucion: Promedio de días calendario transcurridos
 * entre detección y cierre de las incidencias resueltas que tienen
 * fechas utilizables.
 *
 * @pre La identidad de la cuenta debe corresponder a un ente público
 * válido.
 *
 * @details Resuelve el RIF institucional mediante fn_ente_actual(). Las
 * consultas se ejecutan por etapas, sin expresiones WITH ni
 * subconsultas en las listas SELECT o FROM.
 *
 * 1. Une hito y competencia mediante nombre_estado y nombre_municipio.
 * Restringe la consulta al RIF institucional y aplica
 * independientemente los filtros territoriales opcionales. COUNT(*)
 * FILTER permite calcular en una misma consulta los cuatro conteos de
 * estado operativo de los hitos.
 *
 * 2. Consulta incidencia y utiliza EXISTS con
 * fn_territorio_incidencia() y competencia. El predicado exige al menos
 * un territorio afectado que pertenezca a la competencia de la
 * institución y satisfaga los filtros solicitados. EXISTS evita
 * multiplicar una incidencia por la cantidad de territorios
 * coincidentes.
 *
 * Obtiene el estado efectivo mediante fn_estado_incidencia_vigente(),
 * no únicamente a partir de estado_operativo almacenado. Cuenta las
 * incidencias activas y el subconjunto de estas cuya severidad es
 * crítico.
 *
 * 3. Calcula la duración de resolución restando fecha_hora_deteccion
 * convertida a date de fecha_cierre. AVG considera las incidencias de
 * estado efectivo resuelto e ignora diferencias nulas. El resultado
 * mide días calendario, no horas de atención ni días hábiles.
 *
 * 4. Construye un objeto JSONB con los siete indicadores. Los conteos
 * sin coincidencias son cero. Si no hay duraciones utilizables para el
 * promedio, dias_promedio_resolucion es NULL; no se reemplaza por cero.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La fase 04 cambia el propietario de la función a rv_reader, rol
 * interno de lectura sujeto a las políticas RLS aplicables a
 * competencia e incidencia. Se consultan estas relaciones directamente
 * para conservar el efecto de dichas políticas. El filtro explícito por
 * v_ente complementa la protección por fila. La fase 04 concede EXECUTE
 * a rol_ente.
 *
 * @note Los filtros no amplían la competencia institucional; un
 * territorio ajeno no produce indicadores de otras instituciones. La
 * función no altera los estados ni ejecuta el trabajo programado de
 * vencimientos. No realiza una validación independiente de la
 * existencia de las claves territoriales recibidas.
 *
 * @see fn_ente_actual
 * @see fn_estado_incidencia_vigente
 * @see fn_territorio_incidencia
 * @see fn_consultar_territorio_conservacion
 */
CREATE FUNCTION fn_reporte_conservacion(p_estado VARCHAR,p_municipio VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_ente VARCHAR:=fn_ente_actual();
    v_disponibles BIGINT;
    v_en_restauracion BIGINT;
    v_clausurados BIGINT;
    v_cerrados BIGINT;
    v_activas BIGINT;
    v_criticas BIGINT;
    v_dias NUMERIC;
BEGIN
    -- Hitos de los municipios de competencia, agrupados por estado operativo.
    SELECT count(*) FILTER (WHERE h.estado_operativo='disponible'),
           count(*) FILTER (WHERE h.estado_operativo='en restauración'),
           count(*) FILTER (WHERE h.estado_operativo='clausurado temporalmente'),
           count(*) FILTER (WHERE h.estado_operativo='cerrado permanentemente')
    INTO v_disponibles,v_en_restauracion,v_clausurados,v_cerrados
    FROM hito h JOIN competencia t USING(nombre_estado,nombre_municipio)
    WHERE t.rif_institucional=v_ente AND (p_estado IS NULL OR t.nombre_estado=p_estado)
        AND (p_municipio IS NULL OR t.nombre_municipio=p_municipio);
    -- Incidencias del territorio, evaluadas mediante su estado vigente.
    SELECT count(*) FILTER (WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'),
           count(*) FILTER (WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'
                            AND i.nivel_severidad='crítico'),
           avg(i.fecha_cierre-i.fecha_hora_deteccion::date)
               FILTER (WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='resuelta')
    INTO v_activas,v_criticas,v_dias
    FROM incidencia i
    WHERE EXISTS (SELECT 1 FROM fn_territorio_incidencia(i.numero_reporte) a
                  JOIN competencia t USING(nombre_estado,nombre_municipio)
                  WHERE t.rif_institucional=v_ente AND (p_estado IS NULL OR t.nombre_estado=p_estado)
                      AND (p_municipio IS NULL OR t.nombre_municipio=p_municipio));
    RETURN jsonb_build_object(
        'disponibles',v_disponibles,
        'en_restauracion',v_en_restauracion,
        'clausurados_temporalmente',v_clausurados,
        'cerrados_permanentemente',v_cerrados,
        'incidencias_activas',v_activas,
        'incidencias_criticas',v_criticas,
        'dias_promedio_resolucion',v_dias);
END;
$$;

-- Qué hace: Devuelve el territorio que el ente puede usar como filtro del reporte RP-1.
/**
 * @brief Recupera las claves territoriales que la institución
 * autenticada puede utilizar como filtros de RP-1.
 *
 * @return JSONB. Arreglo de objetos con nombre_estado y
 * nombre_municipio, correspondientes a los territorios de competencia
 * de la institución. Devuelve [] si no existen filas coincidentes.
 *
 * @details Obtiene el RIF institucional mediante fn_ente_actual().
 * Consulta directamente competencia y selecciona las filas cuyo
 * rif_institucional coincide con la identidad resuelta.
 *
 * Construye un objeto JSONB por fila mediante jsonb_build_object y los
 * agrupa con jsonb_agg, ordenados por estado y municipio. COALESCE
 * sustituye el resultado NULL de la agregación sin filas por un arreglo
 * vacío.
 *
 * @note Proporciona las opciones de filtro del reporte de conservación.
 * No recibe un RIF institucional del cliente ni retorna información de
 * otras instituciones. La consulta no modifica las competencias
 * registradas.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. La fase 04
 * asigna la propiedad a rv_reader para que la lectura de competencia
 * quede sujeta a las políticas RLS correspondientes. La concesión de
 * EXECUTE corresponde a rol_ente.
 *
 * @see fn_ente_actual
 * @see fn_reporte_conservacion
 */
CREATE FUNCTION fn_consultar_territorio_conservacion() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_ente VARCHAR := fn_ente_actual();
    v_territorio JSONB;
BEGIN
    SELECT coalesce(jsonb_agg(jsonb_build_object('nombre_estado',c.nombre_estado,'nombre_municipio',c.nombre_municipio)
        ORDER BY c.nombre_estado,c.nombre_municipio),'[]'::jsonb)
    INTO v_territorio
    FROM competencia c WHERE c.rif_institucional=v_ente;
    RETURN v_territorio;
END;
$$;