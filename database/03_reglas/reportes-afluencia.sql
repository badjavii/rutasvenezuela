-- ============================================================
/**
 * @file database/03_reglas/reportes-afluencia.sql
 *
 * @author Sebastián Armas
 *
 * @brief Implementa las consultas de afluencia, finalización y calidad
 * percibida de rutas turísticas (RP-3).
 *
 * @spec SDD-MR-07
 *
 * @functions
 * 1. fn_reporte_afluencia
 * 2. fn_competencia_afluencia
 *
 * @pre Deben existir las relaciones de rutas, recorridos, evaluaciones,
 * hitos y competencia institucional. Las funciones de identidad deben
 * estar disponibles.
 *
 * @note Capacidad de lectura sin tablas propias. Implementa RP-3 y las
 * opciones de filtro de V21. Usa un cursor explícito para calcular
 * indicadores por ruta sin subconsultas en SELECT o FROM ni expresiones
 * WITH. Los límites temporales se aplican a la fecha de inicio del
 * recorrido o a la fecha de emisión de la evaluación, según el
 * indicador.
 *
 * @security Restringe el reporte a la competencia del ente autenticado
 * o de la institución a la que pertenece el funcionario. Excluye las
 * rutas dinámicas privadas. La fase 04 concede EXECUTE a rol_ente y
 * rol_funcionario.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions para los
 * objetos compartidos y de extensiones.
 *
 * @note PostgreSQL conserva las reglas implícitas de búsqueda de
 * pg_catalog y pg_temp cuando corresponda.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- Qué hace: Reporte RP-3: por ruta, recorridos iniciados, completados, abandonados y calificación, con un cursor.
/**
 * @brief Calcula los indicadores de afluencia, finalización y calidad
 * percibida de las rutas del territorio de competencia de una
 * institución (RP-3).
 *
 * @param p_estado Estado de origen de las rutas (VARCHAR DEFAULT NULL).
 * NULL incluye todos los estados de competencia.
 * @param p_municipio Municipio de origen de las rutas (VARCHAR DEFAULT
 * NULL). NULL no restringe el municipio.
 * @param p_desde Primer día del período consultado (DATE DEFAULT NULL).
 * NULL elimina el límite inferior.
 * @param p_hasta Último día del período consultado (DATE DEFAULT NULL).
 * NULL elimina el límite superior.
 *
 * @return TABLE con los siguientes atributos:
 * - nombre_estado: Estado de origen de la ruta.
 * - nombre_municipio: Municipio de origen de la ruta.
 * - nombre_ruta: Denominación de la ruta.
 * - tipo_ruta: Clasificación fija o dinámica.
 * - iniciados: Total de recorridos iniciados en el período, incluidos
 * los que permanecen en curso.
 * - completados: Recorridos de dicho conjunto con estado completado.
 * - abandonados: Recorridos de dicho conjunto con estado abandonado.
 * - porcentaje_finalizacion: Porcentaje de recorridos completados
 * respecto de los iniciados.
 * - evaluaciones: Cantidad de evaluaciones emitidas en el período.
 * - calificacion_promedio: Promedio de las calificaciones.
 * - seguridad_promedio: Promedio de los índices de seguridad.
 * - hito_mas_visitado: Nombre del hito con mayor conteo de pasos
 * registrados.
 * - visitas_hito: Cantidad de registros de paso del hito seleccionado.
 *
 * @pre La cuenta debe corresponder a un ente público o a un
 * funcionario. Si se proporcionan ambos límites temporales, la fecha
 * inicial no debe superar la final.
 *
 * @details Examina current_setting('role', true). Para rol_ente obtiene
 * el RIF mediante fn_ente_actual(). Para rol_funcionario identifica al
 * funcionario mediante fn_funcionario_actual() y consulta pertenece_a
 * para recuperar el RIF de su institución. No recibe el RIF de la
 * institución como argumento.
 *
 * Valida el rango de fechas antes de abrir el cursor c_rutas. Este
 * cursor une ruta_turistica con competencia para seleccionar las rutas
 * de los municipios de la institución y aplica los filtros
 * territoriales opcionales. LEFT JOIN con ruta_dinamica permite
 * clasificar las rutas y excluir aquellas cuya visibilidad es privada
 * mediante IS DISTINCT FROM.
 *
 * Recorre el cursor en orden territorial y nominal. Para cada ruta
 * ejecuta consultas independientes con SELECT INTO, evitando
 * subconsultas en SELECT y FROM y expresiones WITH. No combina en una
 * sola unión los recorridos, evaluaciones y pasos, evitando que
 * relaciones de cardinalidades diferentes multipliquen sus indicadores
 * entre sí.
 *
 * 1. Criterios 1 y 3: une recorrido con sobre y filtra por la clave de
 * ruta y la fecha de inicio del recorrido convertida a DATE. COUNT(*)
 * obtiene los recorridos iniciados; FILTER permite obtener los
 * completados y abandonados dentro del mismo conjunto.
 *
 * Calcula el porcentaje de finalización mediante:
 *
 * porcentaje = round(100 * completados / iniciados, 2)
 *
 * Cuando iniciados es cero, el CASE sin ELSE devuelve NULL. Los
 * recorridos en curso forman parte del denominador. No se restringe la
 * fecha de cierre del recorrido.
 *
 * 2. Criterios 2 y 3: une evalua_ruta con evaluacion_experiencia.
 * Filtra mediante fecha_emision, que no tiene por qué coincidir con la
 * fecha de inicio de un recorrido. Calcula COUNT y AVG de calificación
 * e índice de seguridad, redondeando los promedios a dos decimales. Sin
 * evaluaciones, el conteo es cero y los promedios son NULL.
 *
 * 3. Criterio 4: recupera los registros de transita de los recorridos
 * iniciados en el período. LEFT JOIN con conforma busca la posición del
 * hito mediante las claves completas de ruta e hito. Agrupa por la
 * clave del hito y co.orden, y cuenta las filas de la unión.
 *
 * Ordena por cantidad descendente; en caso de empate prioriza el menor
 * orden de la ruta (NULLS LAST) y luego el nombre del hito. LIMIT 1
 * selecciona un resultado. Si no hay pasos, el nombre y conteo
 * permanecen NULL. El indicador no cuenta visitantes únicos; mide
 * registros resultantes de la unión y agrupación. Si un hito tuviera
 * varias posiciones, estas se agruparían separadamente.
 *
 * 4. RETURN NEXT incorpora los valores calculados a la tabla de
 * resultados y continúa con la siguiente ruta. Las rutas sin actividad
 * siguen apareciendo con sus indicadores vacíos o en cero, según la
 * agregación.
 *
 * @exception insufficient_privilege (42501) Si el rol no corresponde al
 * ente o funcionario; también pueden propagarse errores de identidad.
 *
 * @exception invalid_parameter_value (22023) Si ambos límites se
 * proporcionan y p_desde es posterior a p_hasta.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. La
 * identidad se resuelve antes de consultar el cursor. El filtro por
 * v_ente y la exclusión de rutas dinámicas privadas restringen el
 * alcance. La fase 04 concede EXECUTE a rol_ente y rol_funcionario.
 *
 * @note Implementa RP-3, criterios 1 a 6. Los límites de fechas son
 * inclusivos y se aplican independientemente. La conversión a DATE de
 * fecha_hora_inicio usa la semántica del tipo de dato y la sesión
 * PostgreSQL; no se fuerza otra zona horaria. El funcionario consulta
 * la competencia del ente al que pertenece, no una competencia
 * individual.
 *
 * @see fn_ente_actual
 * @see fn_funcionario_actual
 * @see fn_competencia_afluencia
 */
CREATE FUNCTION fn_reporte_afluencia(p_estado VARCHAR DEFAULT NULL, p_municipio VARCHAR DEFAULT NULL,
                                     p_desde DATE DEFAULT NULL, p_hasta DATE DEFAULT NULL)
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, tipo_ruta VARCHAR,
               iniciados INTEGER, completados INTEGER, abandonados INTEGER, porcentaje_finalizacion NUMERIC,
               evaluaciones INTEGER, calificacion_promedio NUMERIC, seguridad_promedio NUMERIC,
               hito_mas_visitado VARCHAR, visitas_hito INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_ente ente_publico.rif_institucional%TYPE;
    -- Las rutas de la competencia del ente, sin las dinámicas privadas.
    c_rutas CURSOR FOR
        SELECT ru.nombre_estado AS re, ru.nombre_municipio AS rm, ru.nombre_ruta AS rn,
               CASE WHEN d.nombre_ruta IS NULL THEN 'fija' ELSE 'dinámica' END::VARCHAR AS tipo
        FROM ruta_turistica ru
        JOIN competencia c ON c.nombre_estado = ru.nombre_estado AND c.nombre_municipio = ru.nombre_municipio
        LEFT JOIN ruta_dinamica d ON d.nombre_estado = ru.nombre_estado AND d.nombre_municipio = ru.nombre_municipio
                                 AND d.nombre_ruta = ru.nombre_ruta
        WHERE c.rif_institucional = v_ente
          AND (p_estado IS NULL OR ru.nombre_estado = p_estado)
          AND (p_municipio IS NULL OR ru.nombre_municipio = p_municipio)
          AND d.visibilidad IS DISTINCT FROM 'privada'
        ORDER BY ru.nombre_estado, ru.nombre_municipio, ru.nombre_ruta;
    r RECORD;
BEGIN
    -- Comprobar la identidad del actor según el rol de la sesión.
    CASE current_setting('role', true)
        WHEN 'rol_ente' THEN
            v_ente := fn_ente_actual();
        WHEN 'rol_funcionario' THEN
            SELECT pa.rif_institucional INTO v_ente
            FROM pertenece_a pa
            WHERE pa.cedula_funcionario = fn_funcionario_actual();
        ELSE
            RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE = 'insufficient_privilege';
    END CASE;
    IF p_desde > p_hasta THEN
        RAISE EXCEPTION 'La fecha inicial del rango es posterior a la final.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    -- Un renglón por ruta con un cursor explícito: para cada ruta, cada dato del reporte
    -- se calcula con su propio SELECT … INTO, sin subconsultas en el SELECT ni en el FROM.
    FOR r IN c_rutas LOOP
        nombre_estado := r.re;
        nombre_municipio := r.rm;
        nombre_ruta := r.rn;
        tipo_ruta := r.tipo;
        -- Criterio 1: recorridos iniciados en el rango, completados y abandonados.
        SELECT count(*), count(*) FILTER (WHERE rc.estado_recorrido = 'completado'),
               count(*) FILTER (WHERE rc.estado_recorrido = 'abandonado')
        INTO iniciados, completados, abandonados
        FROM recorrido rc
        JOIN sobre so ON so.id_recorrido = rc.id_recorrido
        WHERE so.nombre_estado = r.re AND so.nombre_municipio = r.rm AND so.nombre_ruta = r.rn
          AND (p_desde IS NULL OR rc.fecha_hora_inicio::DATE >= p_desde)
          AND (p_hasta IS NULL OR rc.fecha_hora_inicio::DATE <= p_hasta);
        porcentaje_finalizacion := CASE WHEN iniciados > 0 THEN round(100.0 * completados / iniciados, 2) END;
        -- Criterio 2: promedio de calificación y de índice de seguridad.
        SELECT count(*), round(avg(e.calificacion), 2), round(avg(e.indice_seguridad), 2)
        INTO evaluaciones, calificacion_promedio, seguridad_promedio
        FROM evalua_ruta er
        JOIN evaluacion_experiencia e ON e.codigo_resena = er.codigo_resena
        WHERE er.nombre_estado = r.re AND er.nombre_municipio = r.rm AND er.nombre_ruta = r.rn
          AND (p_desde IS NULL OR e.fecha_emision >= p_desde)
          AND (p_hasta IS NULL OR e.fecha_emision <= p_hasta);
        -- Criterio 4: el hito con más pasos; si empatan, el de menor orden en la ruta.
        hito_mas_visitado := NULL;
        visitas_hito := NULL;
        SELECT t.nombre_hito, count(*)
        INTO hito_mas_visitado, visitas_hito
        FROM recorrido rc
        JOIN sobre so ON so.id_recorrido = rc.id_recorrido
        JOIN transita t ON t.id_recorrido = rc.id_recorrido
        LEFT JOIN conforma co ON co.estado_ruta = so.nombre_estado AND co.municipio_ruta = so.nombre_municipio
                             AND co.nombre_ruta = so.nombre_ruta
                             AND co.estado_hito = t.nombre_estado AND co.municipio_hito = t.nombre_municipio
                             AND co.parroquia_hito = t.nombre_parroquia AND co.nombre_hito = t.nombre_hito
        WHERE so.nombre_estado = r.re AND so.nombre_municipio = r.rm AND so.nombre_ruta = r.rn
          AND (p_desde IS NULL OR rc.fecha_hora_inicio::DATE >= p_desde)
          AND (p_hasta IS NULL OR rc.fecha_hora_inicio::DATE <= p_hasta)
        GROUP BY t.nombre_estado, t.nombre_municipio, t.nombre_parroquia, t.nombre_hito, co.orden
        ORDER BY count(*) DESC, co.orden NULLS LAST, t.nombre_hito
        LIMIT 1;
        RETURN NEXT;
    END LOOP;
END;
$$;

-- Qué hace: Devuelve el nombre del ente y sus municipios para los filtros del reporte RP-3.
/**
 * @brief Consulta la denominación de la institución y los municipios de
 * su competencia para identificar y filtrar RP-3 en V21.
 *
 * @return TABLE (denominacion VARCHAR, nombre_estado VARCHAR,
 * nombre_municipio VARCHAR). Cada fila identifica a la institución y
 * uno de sus territorios de competencia.
 *
 * @details Examina current_setting('role', true). Para rol_ente obtiene
 * el RIF mediante fn_ente_actual(). Para rol_funcionario identifica al
 * funcionario mediante fn_funcionario_actual() y consulta pertenece_a
 * para recuperar el RIF de su institución. No recibe el RIF de la
 * institución como argumento.
 *
 * Une ente_publico con competencia mediante rif_institucional y
 * restringe el resultado a la institución identificada. Ordena los
 * registros por estado y municipio. INNER JOIN implica que una
 * institución sin filas de competencia no produce resultados, incluso
 * si su denominación está registrada.
 *
 * @exception insufficient_privilege (42501) Si el rol no corresponde a
 * un ente o funcionario. Los errores de resolución de identidad pueden
 * propagarse.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. La fase 04
 * concede EXECUTE a rol_ente y rol_funcionario. El funcionario recibe
 * los municipios de la institución a la que está adscrito.
 *
 * @note Comparte el criterio de resolución institucional con
 * fn_reporte_afluencia(). Proporciona las opciones territoriales sin
 * calcular los indicadores de recorridos o evaluaciones.
 *
 * @see fn_ente_actual
 * @see fn_funcionario_actual
 * @see fn_reporte_afluencia
 */
CREATE FUNCTION fn_competencia_afluencia()
RETURNS TABLE (denominacion VARCHAR, nombre_estado VARCHAR, nombre_municipio VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_ente ente_publico.rif_institucional%TYPE;
BEGIN
    -- Comprobar la identidad del actor según el rol de la sesión.
    CASE current_setting('role', true)
        WHEN 'rol_ente' THEN
            v_ente := fn_ente_actual();
        WHEN 'rol_funcionario' THEN
            SELECT pa.rif_institucional INTO v_ente
            FROM pertenece_a pa
            WHERE pa.cedula_funcionario = fn_funcionario_actual();
        ELSE
            RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE = 'insufficient_privilege';
    END CASE;
    RETURN QUERY
        SELECT e.denominacion, c.nombre_estado, c.nombre_municipio
        FROM ente_publico e
        JOIN competencia c ON c.rif_institucional = e.rif_institucional
        WHERE e.rif_institucional = v_ente
        ORDER BY c.nombre_estado, c.nombre_municipio;
END;
$$;