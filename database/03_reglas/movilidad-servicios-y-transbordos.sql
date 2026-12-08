-- ============================================================
/**
 * @file database/03_reglas/movilidad-servicios-y-transbordos.sql
 * @author Sebastián Armas
 * @brief Implementa las consultas de servicios comerciales cercanos
 * a las rutas turísticas y de paradas de transporte disponibles
 * para transbordo.
 * @spec SDD-MR-06
 *
 * @views
 * 1. v_punto_ruta
 * 2. v_punto_ruta_paso
 * 3. v_punto_ruta_acumulado
 * 4. v_comercio_punto_ruta
 * 5. v_comercio_cercano_ruta
 * 6. v_comercio_horario
 * 7. v_parada_ruta
 * 8. v_parada_tramo
 * 9. v_parada_tramos_conteo
 * 10. v_parada_incidencia
 * 11. v_parada_incidencias
 * 12. v_parada_incidencias_conteo
 *
 * @functions
 * 1. fn_distancia_m
 * 2. fn_puntos_ruta
 * 3. fn_distancia_servicio
 * 4. fn_servicios_en_ruta
 * 5. fn_paradas_transbordo
 *
 * @pre Las relaciones correspondientes a rutas, movilidad,
 * patrimonio, comercios e incidencias deben existir.
 *
 * Las funciones de resolución de identidad y visibilidad de
 * rutas deben estar disponibles al ejecutar las consultas.
 *
 * @note Implementa HU-04, correspondiente a la consulta de
 * servicios durante un recorrido, y HU-05, correspondiente
 * a las paradas de transbordo.
 *
 * Esta capacidad no posee tablas propias ni realiza operaciones
 * de escritura. Construye sus resultados a partir de relaciones
 * pertenecientes a otras capacidades del sistema.
 *
 * Las vistas auxiliares permiten descomponer las consultas
 * en operaciones relacionales independientes, evitando
 * expresiones WITH y subconsultas en SELECT y FROM.
 *
 * @security Las consultas funcionales comprueban la identidad
 * del visitante y la visibilidad de la ruta solicitada.
 *
 * Las funciones y vistas auxiliares son de uso interno.
 * Los privilegios de ejecución se establecen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions para
 * los objetos compartidos y de extensiones.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog
 * y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles
 * de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- Qué hace: Calcula la distancia en metros entre dos puntos, contando la diferencia de altura.
/**
 * @brief Calcula una aproximación de la distancia geográfica
 * entre dos puntos, considerando su diferencia de elevación.
 *
 * @param p_latitud_1 Latitud del primer punto en grados
 * decimales (NUMERIC).
 *
 * @param p_longitud_1 Longitud del primer punto en grados
 * decimales (NUMERIC).
 *
 * @param p_elevacion_1 Elevación del primer punto en metros
 * (NUMERIC).
 *
 * @param p_latitud_2 Latitud del segundo punto en grados
 * decimales (NUMERIC).
 *
 * @param p_longitud_2 Longitud del segundo punto en grados
 * decimales (NUMERIC).
 *
 * @param p_elevacion_2 Elevación del segundo punto en metros
 * (NUMERIC).
 *
 * @return NUMERIC. Distancia aproximada entre los puntos,
 * expresada en metros.
 *
 * @pre Las coordenadas deben representar puntos geográficos
 * válidos y las elevaciones deben utilizar la misma unidad.
 *
 * @details Utiliza la fórmula de Haversine para calcular
 * la distancia horizontal sobre una superficie terrestre
 * aproximada mediante una esfera.
 *
 * Sea R el radio terrestre, fijado en 6 371 000 metros.
 * Sean phi_1 y phi_2 las latitudes en radianes, delta_phi
 * la diferencia de latitudes y delta_lambda la diferencia
 * de longitudes.
 *
 * El término de Haversine se obtiene mediante:
 *
 * a = sin²(delta_phi / 2)
 *     + cos(phi_1) * cos(phi_2) * sin²(delta_lambda / 2)
 *
 * La distancia horizontal se calcula mediante:
 *
 * h = 2 * R * asin(sqrt(a))
 *
 * Utiliza least() para limitar a 1 el argumento de asin(),
 * evitando valores superiores al dominio de la función
 * producidos por errores numéricos de redondeo.
 *
 * Finalmente combina la distancia horizontal con la diferencia
 * de elevación mediante una aproximación pitagórica:
 *
 * d = sqrt(h² + (elevacion_2 - elevacion_1)²)
 *
 * @note Implementa el cálculo establecido en HU-04, criterio 6.
 * Se declara IMMUTABLE porque, para los mismos argumentos,
 * produce el mismo resultado.
 *
 * No requiere PostGIS ni tipos de datos espaciales. Utiliza
 * exclusivamente las funciones matemáticas del gestor.
 *
 * La distancia obtenida es una aproximación geométrica,
 * no una distancia calculada sobre la red vial ni sobre
 * un trayecto real de desplazamiento.
 *
 * La ausencia de una elevación produce un resultado NULL.
 * La función no se declara STRICT, por lo que el tratamiento
 * de otros argumentos nulos depende de la expresión SQL.
 *
 * @security Función auxiliar de uso interno, sin concesiones
 * directas de EXECUTE a los actores de la aplicación.
 *
 * @see fn_distancia_servicio
 * @see v_punto_ruta_paso
 * @see v_comercio_punto_ruta
 */
CREATE FUNCTION fn_distancia_m(
    p_latitud_1 NUMERIC, p_longitud_1 NUMERIC, p_elevacion_1 NUMERIC,
    p_latitud_2 NUMERIC, p_longitud_2 NUMERIC, p_elevacion_2 NUMERIC
) RETURNS NUMERIC
LANGUAGE sql IMMUTABLE
AS $$
    SELECT sqrt(
               (2 * 6371000 * asin(least(1, sqrt(
                    sin(radians(p_latitud_2 - p_latitud_1) / 2) ^ 2
                    + cos(radians(p_latitud_1)) * cos(radians(p_latitud_2))
                      * sin(radians(p_longitud_2 - p_longitud_1) / 2) ^ 2)))) ^ 2
               + (p_elevacion_2 - p_elevacion_1) ^ 2
           )::NUMERIC
$$;

/**
 * @brief Unifica los hitos patrimoniales y las paradas de
 * transporte que integran la secuencia de cada ruta turística.
 *
 * @details Recupera los hitos asociados mediante conforma
 * y sus coordenadas geográficas mediante registra.
 *
 * Recupera las paradas asociadas mediante usa, su denominación
 * mediante parada_transporte y sus coordenadas mediante
 * se_localiza.
 *
 * Utiliza UNION ALL para integrar ambos tipos de puntos
 * en una relación común con los siguientes atributos:
 *
 * - estado_ruta: Estado de origen de la ruta.
 * - municipio_ruta: Municipio de origen de la ruta.
 * - nombre_ruta: Identificador nominal de la ruta.
 * - orden: Posición del punto dentro de la secuencia.
 * - tipo: Identifica si el punto es un hito o una parada.
 * - nombre: Denominación del punto.
 * - latitud: Latitud geográfica.
 * - longitud: Longitud geográfica.
 * - elevacion: Elevación geográfica.
 *
 * @note Constituye la primera etapa del cálculo de distancias
 * acumuladas de las rutas.
 *
 * UNION ALL conserva las ocurrencias de los puntos en sus
 * respectivas posiciones, sin aplicar una eliminación global
 * de registros duplicados.
 *
 * @security Vista convencional de uso interno. La visibilidad
 * de las rutas se comprueba en las funciones de consulta.
 *
 * @see v_punto_ruta_paso
 * @see v_punto_ruta_acumulado
 */
CREATE VIEW v_punto_ruta AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta, c.orden, 'hito'::TEXT AS tipo,
       c.nombre_hito AS nombre, r.latitud, r.longitud, r.elevacion
FROM conforma c
JOIN registra r ON r.nombre_estado = c.estado_hito AND r.nombre_municipio = c.municipio_hito
               AND r.nombre_parroquia = c.parroquia_hito AND r.nombre_hito = c.nombre_hito
UNION ALL
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta, u.orden, 'parada'::TEXT,
       p.nombre_parada, s.latitud, s.longitud, s.elevacion
FROM usa u
JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal
JOIN se_localiza s ON s.codigo_terminal = u.codigo_terminal;

/**
 * @brief Calcula la distancia entre cada punto de una ruta
 * turística y su punto inmediatamente anterior.
 *
 * @details Utiliza la función de ventana lag() para recuperar
 * la latitud, longitud y elevación del punto precedente.
 *
 * La ventana se particiona mediante la clave natural de
 * la ruta y se ordena mediante el atributo orden.
 *
 * De esta forma, cada punto se compara exclusivamente con
 * su predecesor dentro de la misma ruta.
 *
 * Delega el cálculo de la distancia en fn_distancia_m()
 * y almacena el resultado de cada desplazamiento en paso.
 *
 * El primer punto de cada ruta no posee predecesor y,
 * por tanto, su distancia de paso es NULL.
 *
 * @note Constituye la segunda etapa del cálculo de distancias
 * acumuladas. Las funciones de ventana permiten recuperar
 * el punto anterior sin realizar una autoasociación explícita
 * ni una subconsulta por cada punto.
 *
 * @security Vista convencional de uso interno.
 *
 * @see fn_distancia_m
 * @see v_punto_ruta
 * @see v_punto_ruta_acumulado
 */
CREATE VIEW v_punto_ruta_paso AS
SELECT pt.estado_ruta, pt.municipio_ruta, pt.nombre_ruta, pt.orden, pt.tipo, pt.nombre,
       pt.latitud, pt.longitud, pt.elevacion,
       fn_distancia_m(lag(pt.latitud) OVER w, lag(pt.longitud) OVER w, lag(pt.elevacion) OVER w,
                      pt.latitud, pt.longitud, pt.elevacion) AS paso
FROM v_punto_ruta pt
WINDOW w AS (PARTITION BY pt.estado_ruta, pt.municipio_ruta, pt.nombre_ruta ORDER BY pt.orden);

/**
 * @brief Calcula la distancia acumulada desde el inicio de
 * cada ruta turística hasta sus respectivos puntos.
 *
 * @details Utiliza sum() como función de ventana para acumular
 * las distancias de los desplazamientos consecutivos
 * calculados en v_punto_ruta_paso.
 *
 * La ventana se particiona mediante la clave natural de
 * la ruta y se ordena mediante el atributo orden.
 *
 * El atributo acumulado_m representa la suma de las
 * distancias de los pasos hasta la posición correspondiente.
 *
 * Utiliza COALESCE para asignar una distancia inicial de
 * cero cuando todavía no existe una distancia acumulada.
 *
 * @note Constituye la tercera etapa del cálculo establecido
 * en HU-04, criterio 4.
 *
 * La distancia acumulada representa la suma de aproximaciones
 * geométricas entre puntos consecutivos, no la longitud
 * exacta de la infraestructura vial recorrida.
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_punto_ruta_paso
 * @see fn_puntos_ruta
 * @see v_comercio_punto_ruta
 */
CREATE VIEW v_punto_ruta_acumulado AS
SELECT ps.estado_ruta, ps.municipio_ruta, ps.nombre_ruta, ps.orden, ps.tipo, ps.nombre,
       ps.latitud, ps.longitud, ps.elevacion,
       COALESCE(sum(ps.paso) OVER (PARTITION BY ps.estado_ruta, ps.municipio_ruta, ps.nombre_ruta
                                   ORDER BY ps.orden), 0) AS acumulado_m
FROM v_punto_ruta_paso ps;

-- Qué hace: Devuelve los hitos y paradas de una ruta en orden, con la distancia acumulada.
/**
 * @brief Consulta los puntos ordenados de una ruta turística
 * junto con sus coordenadas y distancias acumuladas.
 *
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - orden: Posición del punto dentro de la ruta.
 * - tipo: Indica si corresponde a un hito o una parada.
 * - nombre: Denominación del punto.
 * - latitud: Latitud geográfica.
 * - longitud: Longitud geográfica.
 * - elevacion: Elevación geográfica.
 * - acumulado_m: Distancia acumulada desde el inicio,
 *   expresada en metros.
 *
 * @details Restringe v_punto_ruta_acumulado mediante los
 * tres componentes de la clave natural de la ruta.
 *
 * Ordena los registros mediante el atributo orden para
 * conservar la secuencia de desplazamiento.
 *
 * Si no existen puntos asociados a la ruta indicada,
 * devuelve un conjunto vacío.
 *
 * @note Se declara STABLE porque realiza una consulta
 * sobre relaciones existentes sin modificar sus datos.
 *
 * Implementa el contrato auxiliar de HU-04, criterio 4.
 *
 * @security Utiliza los privilegios del invocador y fija
 * search_path a rutasvzla, pg_temp.
 *
 * Es una función de uso interno. No comprueba directamente
 * la identidad del visitante ni la visibilidad de la ruta.
 *
 * @see v_punto_ruta_acumulado
 */
CREATE FUNCTION fn_puntos_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (orden INTEGER, tipo TEXT, nombre VARCHAR, latitud NUMERIC, longitud NUMERIC,
               elevacion NUMERIC, acumulado_m NUMERIC)
LANGUAGE sql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
    SELECT a.orden, a.tipo, a.nombre, a.latitud, a.longitud, a.elevacion, a.acumulado_m
    FROM v_punto_ruta_acumulado a
    WHERE a.estado_ruta = p_estado AND a.municipio_ruta = p_municipio AND a.nombre_ruta = p_ruta
    ORDER BY a.orden
$$;

-- Qué hace: Calcula la distancia hasta un comercio desde el inicio de la ruta o desde la posición del visitante.
/**
 * @brief Estima la distancia de llegada a un establecimiento
 * comercial desde el inicio de una ruta o desde la posición
 * actual del visitante.
 *
 * @param p_acumulado_m Distancia acumulada desde el inicio
 * de la ruta hasta el punto más cercano al comercio (NUMERIC).
 *
 * @param p_al_punto Distancia entre dicho punto de la ruta
 * y el comercio, expresada en metros (NUMERIC).
 *
 * @param p_latitud Latitud actual del visitante (NUMERIC).
 * NULL indica que la distancia debe calcularse desde el
 * inicio de la ruta.
 *
 * @param p_longitud Longitud actual del visitante (NUMERIC).
 *
 * @param p_latitud_comercio Latitud geográfica del comercio
 * (NUMERIC).
 *
 * @param p_longitud_comercio Longitud geográfica del comercio
 * (NUMERIC).
 *
 * @param p_elevacion_comercio Elevación geográfica del comercio
 * en metros (NUMERIC).
 *
 * @return NUMERIC. Distancia estimada de llegada al comercio,
 * expresada en metros.
 *
 * @details Aplica dos criterios de cálculo:
 *
 * 1. Desde el inicio de la ruta:
 *
 *    d = acumulado_m + al_punto
 *
 *    Suma la distancia acumulada hasta el punto de la ruta
 *    más cercano al comercio y la distancia desde dicho
 *    punto hasta el establecimiento.
 *
 * 2. Desde la posición actual del visitante:
 *
 *    Calcula la distancia horizontal entre las coordenadas
 *    proporcionadas y las coordenadas del comercio mediante
 *    fn_distancia_m().
 *
 *    Como la posición actual no incluye una elevación,
 *    utiliza la elevación del comercio en ambos puntos.
 *    De esta forma, la diferencia de elevación es cero.
 *
 * @note Se declara IMMUTABLE porque no consulta relaciones
 * ni depende del reloj del servidor.
 *
 * La elección del criterio depende de p_latitud. La función
 * que la invoca debe comprobar que las coordenadas actuales
 * se proporcionen conjuntamente.
 *
 * El resultado constituye una estimación geométrica y
 * no representa necesariamente un trayecto transitable.
 *
 * @security Función auxiliar de uso interno, sin concesiones
 * directas de EXECUTE a los actores de la aplicación.
 *
 * @see fn_distancia_m
 * @see fn_servicios_en_ruta
 */
CREATE FUNCTION fn_distancia_servicio(
    p_acumulado_m NUMERIC, p_al_punto NUMERIC, p_latitud NUMERIC, p_longitud NUMERIC,
    p_latitud_comercio NUMERIC, p_longitud_comercio NUMERIC, p_elevacion_comercio NUMERIC
) RETURNS NUMERIC
LANGUAGE sql IMMUTABLE
AS $$
    SELECT CASE WHEN p_latitud IS NULL THEN p_acumulado_m + p_al_punto
                ELSE fn_distancia_m(p_latitud, p_longitud, p_elevacion_comercio,
                                    p_latitud_comercio, p_longitud_comercio, p_elevacion_comercio)
           END
$$;

/**
 * @brief Determina la distancia entre los comercios registrados
 * y cada punto de las rutas turísticas.
 *
 * @details Recupera los establecimientos comerciales y sus
 * ubicaciones geográficas mediante comercio y ubicado.
 *
 * Utiliza CROSS JOIN con v_punto_ruta_acumulado para generar
 * las combinaciones entre cada comercio ubicado y los puntos
 * de las rutas turísticas.
 *
 * Calcula la distancia de cada combinación mediante
 * fn_distancia_m() y la representa en el atributo al_punto.
 *
 * Utiliza row_number() para asignar una posición a cada
 * punto dentro de su combinación de ruta y comercio.
 *
 * La numeración se ordena por distancia ascendente y,
 * cuando existen distancias iguales, por la posición del
 * punto dentro de la ruta.
 *
 * El atributo puesto identifica el orden de proximidad.
 * El valor 1 corresponde al punto más cercano al comercio
 * dentro de la ruta correspondiente.
 *
 * @note Constituye la primera etapa de la selección de
 * comercios cercanos establecida en HU-04.
 *
 * CROSS JOIN genera combinaciones entre todos los comercios
 * ubicados y todos los puntos disponibles. Su costo depende
 * de la cardinalidad de ambas relaciones.
 *
 * @security Vista convencional de uso interno. No comprueba
 * directamente la visibilidad de las rutas.
 *
 * @see fn_distancia_m
 * @see v_punto_ruta_acumulado
 * @see v_comercio_cercano_ruta
 */
CREATE VIEW v_comercio_punto_ruta AS
SELECT p.estado_ruta, p.municipio_ruta, p.nombre_ruta, c.rif_juridico, c.razon_social, c.categoria_comercial,
       u.latitud, u.longitud, u.elevacion, p.nombre, p.tipo, p.acumulado_m,
       fn_distancia_m(p.latitud, p.longitud, p.elevacion, u.latitud, u.longitud, u.elevacion) AS al_punto,
       row_number() OVER (PARTITION BY p.estado_ruta, p.municipio_ruta, p.nombre_ruta, c.rif_juridico
                          ORDER BY fn_distancia_m(p.latitud, p.longitud, p.elevacion,
                                                  u.latitud, u.longitud, u.elevacion), p.orden) AS puesto
FROM comercio c
JOIN ubicado u ON u.rif_juridico = c.rif_juridico
CROSS JOIN v_punto_ruta_acumulado p;

/**
 * @brief Identifica los comercios situados a una distancia
 * máxima de 500 metros de algún punto de una ruta turística.
 *
 * @details Consulta v_comercio_punto_ruta y selecciona
 * exclusivamente los registros cuyo atributo puesto es 1.
 *
 * De esta forma, conserva el punto más cercano a cada
 * comercio dentro de su respectiva ruta.
 *
 * Aplica posteriormente el límite de distancia al_punto <= 500,
 * incluyendo los comercios situados exactamente a 500 metros.
 *
 * @note Implementa HU-04, criterio 2.
 *
 * La proximidad se calcula respecto de los hitos y paradas
 * que forman parte de la secuencia de la ruta, no respecto
 * de todos los puntos intermedios de la infraestructura vial.
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_comercio_punto_ruta
 * @see fn_servicios_en_ruta
 */
CREATE VIEW v_comercio_cercano_ruta AS
SELECT k.estado_ruta, k.municipio_ruta, k.nombre_ruta, k.rif_juridico, k.razon_social, k.categoria_comercial,
       k.latitud, k.longitud, k.elevacion, k.nombre, k.tipo, k.acumulado_m, k.al_punto
FROM v_comercio_punto_ruta k
WHERE k.puesto = 1 AND k.al_punto <= 500;

/**
 * @brief Agrupa los horarios de disponibilidad de cada
 * establecimiento comercial.
 *
 * @details Agrupa disponible mediante rif_juridico y
 * construye un arreglo JSONB de objetos con las siguientes
 * propiedades:
 *
 * - dia: Día de la semana.
 * - apertura: Hora de apertura.
 * - cierre: Hora de cierre.
 *
 * Los elementos se ordenan mediante dia_semana y hora_apertura,
 * conforme al orden SQL de dichas columnas.
 *
 * @note Permite incorporar los horarios de cada comercio
 * mediante LEFT JOIN sin multiplicar los registros de
 * establecimientos cercanos a la ruta.
 *
 * La vista proporciona los horarios registrados, pero
 * no determina si el comercio se encuentra abierto
 * en el instante actual.
 *
 * @security Vista convencional de uso interno.
 *
 * @see fn_servicios_en_ruta
 */
CREATE VIEW v_comercio_horario AS
SELECT d.rif_juridico,
       jsonb_agg(jsonb_build_object('dia', d.dia_semana, 'apertura', d.hora_apertura, 'cierre', d.hora_cierre)
                 ORDER BY d.dia_semana, d.hora_apertura) AS horario
FROM disponible d
GROUP BY d.rif_juridico;

-- Qué hace: Lista los comercios de un tipo cerca de la ruta con su distancia y tiempo de llegada (HU-04).
/**
 * @brief Consulta los servicios comerciales de una categoría
 * determinada que se encuentran próximos a una ruta turística,
 * incluyendo sus distancias y tiempos estimados de llegada.
 *
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @param p_categoria Categoría comercial solicitada (VARCHAR).
 * Las tipologías previstas son gastronómico, sanitario
 * y alquiler de equipos.
 *
 * @param p_modo Modalidad de desplazamiento (VARCHAR).
 * NULL permite utilizar la preferencia recuperada de la
 * ruta dinámica, cuando corresponda.
 *
 * @param p_latitud Latitud actual del visitante (NUMERIC).
 * NULL, junto con p_longitud, indica que la distancia debe
 * estimarse desde el inicio de la ruta.
 *
 * @param p_longitud Longitud actual del visitante (NUMERIC).
 * Debe proporcionarse conjuntamente con p_latitud.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - rif_juridico: Identificador del comercio.
 * - razon_social: Denominación del establecimiento.
 * - punto_cercano: Nombre del punto más cercano de la ruta.
 * - tipo_punto: Indica si el punto es un hito o una parada.
 * - distancia_m: Distancia estimada de llegada en metros.
 * - tiempo_min: Tiempo estimado de llegada en minutos.
 * - horario: Arreglo JSONB de horarios de disponibilidad.
 *
 * Si no existen comercios que satisfagan las condiciones
 * de proximidad y categoría, devuelve un conjunto vacío.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre La ruta solicitada debe existir y ser visible para
 * el visitante actual.
 *
 * @details Recupera la identidad del visitante mediante
 * fn_visitante_actual() y comprueba la visibilidad de la
 * ruta mediante fn_ruta_visible().
 *
 * La comprobación de visibilidad se ejecuta incluso cuando
 * el visitante proporciona explícitamente el modo de transporte.
 *
 * Determina el modo de desplazamiento mediante COALESCE,
 * priorizando el parámetro recibido sobre la preferencia
 * recuperada de la ruta.
 *
 * Utiliza las siguientes velocidades de referencia:
 *
 * - A pie: 5 km/h.
 * - Bicicleta: 15 km/h.
 * - Transporte público: 20 km/h.
 * - Vehículo adaptado: 20 km/h.
 *
 * Comprueba que las coordenadas de la posición actual
 * sean proporcionadas conjuntamente o ambas sean NULL.
 *
 * Recupera los comercios situados a 500 metros o menos
 * de algún punto de la ruta mediante v_comercio_cercano_ruta.
 *
 * Restringe los resultados a la categoría comercial solicitada
 * y calcula la distancia de llegada mediante
 * fn_distancia_servicio().
 *
 * El tiempo estimado se obtiene mediante la relación:
 *
 * t = (d / 1000) / v * 60
 *
 * Donde d representa la distancia en metros, v representa
 * la velocidad en kilómetros por hora y t representa
 * el tiempo estimado en minutos.
 *
 * La distancia se redondea a un decimal y el tiempo
 * estimado a dos decimales.
 *
 * Incorpora los horarios mediante LEFT JOIN y ordena
 * los resultados por distancia ascendente y RIF jurídico.
 *
 * @exception invalid_parameter_value (22023) Si el modo
 * de transporte no corresponde a los valores previstos
 * o la posición actual se proporciona de forma incompleta.
 *
 * @exception no_data_found (P0002) Si la ruta solicitada
 * no existe o no es visible para el visitante actual.
 *
 * @exception insufficient_privilege (42501) Si la cuenta
 * actual no corresponde a un visitante válido.
 *
 * @security Ejecuta con los privilegios del propietario
 * mediante SECURITY DEFINER y fija search_path a
 * rutasvzla, pg_temp.
 *
 * La identidad y autorización se comprueban antes de
 * recuperar los establecimientos asociados a la ruta.
 *
 * @note Implementa HU-04 y el contrato de lectura utilizado
 * por la pestaña Servicios de V04.
 *
 * Las velocidades son constantes de referencia. La estimación
 * no considera tráfico, tiempos de espera, interrupciones,
 * pendientes ni condiciones reales de desplazamiento.
 *
 * La posición actual modifica la estimación de llegada,
 * pero no el criterio inicial de selección de comercios
 * cercanos a los puntos de la ruta.
 *
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 * @see fn_distancia_servicio
 * @see v_comercio_cercano_ruta
 * @see v_comercio_horario
 */
CREATE FUNCTION fn_servicios_en_ruta(
    p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, p_categoria VARCHAR,
    p_modo VARCHAR DEFAULT NULL, p_latitud NUMERIC DEFAULT NULL, p_longitud NUMERIC DEFAULT NULL)
RETURNS TABLE (rif_juridico VARCHAR, razon_social VARCHAR, punto_cercano VARCHAR, tipo_punto TEXT,
               distancia_m NUMERIC, tiempo_min NUMERIC, horario JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_preferencia VARCHAR;
    v_modo VARCHAR;
    v_velocidad NUMERIC;
BEGIN
    v_visitante := fn_visitante_actual();

    -- Comprueba la visibilidad independientemente del modo proporcionado.
    v_preferencia := fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    v_modo := COALESCE(p_modo, v_preferencia);

    -- HU-04, criterio 5: velocidades de referencia expresadas en km/h.
    v_velocidad := CASE v_modo WHEN 'a pie' THEN 5 WHEN 'bicicleta' THEN 15
                               WHEN 'transporte público' THEN 20 WHEN 'vehículo adaptado' THEN 20 END;
    IF v_velocidad IS NULL THEN
        RAISE EXCEPTION 'Elija el modo de transporte: a pie, bicicleta, transporte público o vehículo adaptado.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Exige que las coordenadas actuales se proporcionen conjuntamente.
    IF (p_latitud IS NULL) <> (p_longitud IS NULL) THEN
        RAISE EXCEPTION 'La posición actual necesita latitud y longitud.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Estima la distancia y el tiempo de llegada a cada comercio cercano.
    RETURN QUERY
        SELECT k.rif_juridico, k.razon_social, k.nombre, k.tipo,
               round(fn_distancia_servicio(k.acumulado_m, k.al_punto, p_latitud, p_longitud,
                                           k.latitud, k.longitud, k.elevacion), 1),
               round(fn_distancia_servicio(k.acumulado_m, k.al_punto, p_latitud, p_longitud,
                                           k.latitud, k.longitud, k.elevacion) / 1000 / v_velocidad * 60, 2),
               COALESCE(h.horario, '[]'::jsonb)
        FROM v_comercio_cercano_ruta k
        LEFT JOIN v_comercio_horario h ON h.rif_juridico = k.rif_juridico
        WHERE k.estado_ruta = p_estado AND k.municipio_ruta = p_municipio AND k.nombre_ruta = p_ruta
          AND k.categoria_comercial = p_categoria
        ORDER BY fn_distancia_servicio(k.acumulado_m, k.al_punto, p_latitud, p_longitud,
                                       k.latitud, k.longitud, k.elevacion), k.rif_juridico;
END;
$$;

/**
 * @brief Identifica las paradas de transporte que forman parte
 * de la secuencia de cada ruta turística.
 *
 * @details Recupera las asociaciones entre rutas y paradas
 * mediante usa.
 *
 * Incorpora los datos de parada_transporte, el tramo asociado
 * mediante esta_en y el estado operativo de la vía mediante via.
 *
 * Conserva la identidad natural de la ruta y la posición
 * de la parada dentro de su secuencia.
 *
 * @note Constituye la relación base para las consultas de
 * transbordo correspondientes a HU-05.
 *
 * La vista recupera tanto las paradas situadas en vías
 * habilitadas como aquellas situadas en vías cerradas.
 * La disponibilidad de transbordo se determina posteriormente.
 *
 * @security Vista convencional de uso interno. No comprueba
 * directamente la visibilidad de las rutas.
 *
 * @see fn_paradas_transbordo
 */
CREATE VIEW v_parada_ruta AS
SELECT u.nombre_estado AS estado_ruta, u.nombre_municipio AS municipio_ruta, u.nombre_ruta,
       u.orden, p.codigo_terminal, p.nombre_parada, p.modalidad, p.estado_parada,
       e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo, v.estado_via
FROM usa u
JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal
JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal
JOIN via v ON v.nombre_estado = e.nombre_estado AND v.nombre_municipio = e.nombre_municipio
          AND v.nombre_via = e.nombre_via;

/**
 * @brief Identifica el tramo de cada parada de transporte
 * y los tramos conectados directamente con él.
 *
 * @details Construye una relación mediante la unión de
 * tres conjuntos:
 *
 * 1. El tramo al que pertenece directamente la parada,
 *    recuperado mediante esta_en.
 *
 * 2. Los tramos que aparecen como destino de una conexión
 *    cuyo origen es el tramo de la parada.
 *
 * 3. Los tramos que aparecen como origen de una conexión
 *    cuyo destino es el tramo de la parada.
 *
 * Utiliza UNION para eliminar registros duplicados y
 * representar cada tramo mediante su clave natural completa.
 *
 * Los atributos te, tm, tv y tn corresponden respectivamente
 * al estado, municipio, vía y número de tramo.
 *
 * @note Implementa el criterio de conectividad establecido
 * en HU-05, considerando ambos sentidos de conecta.
 *
 * No realiza una búsqueda recursiva sobre el grafo vial.
 * Únicamente incluye el tramo de la parada y sus vecinos
 * directamente conectados.
 *
 * Tampoco utiliza esta relación para determinar si un
 * desplazamiento entre los tramos está autorizado.
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_parada_tramos_conteo
 * @see v_parada_incidencia
 * @see v_parada_incidencias_conteo
 */
CREATE VIEW v_parada_tramo AS
SELECT e.codigo_terminal, e.nombre_estado AS te, e.nombre_municipio AS tm, e.nombre_via AS tv,
       e.numero_tramo AS tn
FROM esta_en e
UNION
SELECT e.codigo_terminal, c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino
FROM esta_en e
JOIN conecta c ON c.estado_origen = e.nombre_estado AND c.municipio_origen = e.nombre_municipio
              AND c.via_origen = e.nombre_via AND c.tramo_origen = e.numero_tramo
UNION
SELECT e.codigo_terminal, c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen
FROM esta_en e
JOIN conecta c ON c.estado_destino = e.nombre_estado AND c.municipio_destino = e.nombre_municipio
              AND c.via_destino = e.nombre_via AND c.tramo_destino = e.numero_tramo;

/**
 * @brief Calcula la cantidad de tramos asociados directa
 * o indirectamente por una conexión inmediata a cada parada.
 *
 * @details Agrupa v_parada_tramo mediante codigo_terminal
 * y contabiliza los registros mediante count().
 *
 * El conjunto contabilizado incluye el tramo propio de
 * la parada y sus vecinos directamente conectados.
 *
 * @note Para obtener exclusivamente la cantidad de tramos
 * conectados, fn_paradas_transbordo() resta una unidad
 * al resultado de esta vista.
 *
 * La eliminación de duplicados se realiza previamente
 * mediante UNION en v_parada_tramo.
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_parada_tramo
 * @see fn_paradas_transbordo
 */
CREATE VIEW v_parada_tramos_conteo AS
SELECT t.codigo_terminal, count(*)::INTEGER AS tramos
FROM v_parada_tramo t
GROUP BY t.codigo_terminal;

/**
 * @brief Identifica las incidencias activas y preliminares
 * que afectan el tramo de una parada de transporte o
 * alguno de sus tramos directamente conectados.
 *
 * @details Recupera los tramos relacionados con cada parada
 * mediante v_parada_tramo.
 *
 * Utiliza afecta_tramo para identificar las incidencias
 * asociadas a dichos tramos y recupera sus atributos
 * mediante incidencia.
 *
 * Restringe los resultados a los estados operativos
 * almacenados activa y preliminar.
 *
 * Compara la clave del tramo afectado con la clave del
 * tramo propio de la parada mediante una comparación
 * de valores compuestos.
 *
 * El atributo conectado indica si la incidencia corresponde
 * a un tramo vecino, en lugar del tramo propio de la parada.
 *
 * Utiliza SELECT DISTINCT para eliminar registros idénticos
 * en la proyección resultante.
 *
 * @note Implementa la consulta de incidencias de HU-05.
 *
 * Una misma incidencia puede afectar varios tramos y,
 * por tanto, aparecer en más de un registro cuando sus
 * atributos proyectados son diferentes.
 *
 * Las incidencias preliminares se incluyen como avisos
 * pendientes de verificación.
 *
 * La vista consulta estado_operativo directamente. No
 * calcula el estado efectivo mediante
 * fn_estado_incidencia_vigente().
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_parada_tramo
 * @see v_parada_incidencias
 */
CREATE VIEW v_parada_incidencia AS
SELECT DISTINCT t.codigo_terminal, i.numero_reporte, i.nivel_severidad, i.estado_operativo,
       i.narrativa_evento, i.fecha_estimada_resolucion, t.tv, t.tn,
       (t.te, t.tm, t.tv, t.tn) <> (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)
           AS conectado
FROM v_parada_tramo t
JOIN esta_en e ON e.codigo_terminal = t.codigo_terminal
JOIN afecta_tramo a ON a.nombre_estado = t.te AND a.nombre_municipio = t.tm
                   AND a.nombre_via = t.tv AND a.numero_tramo = t.tn
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
WHERE i.estado_operativo IN ('activa', 'preliminar');

/**
 * @brief Agrupa las incidencias relacionadas con cada parada
 * de transporte y sus tramos conectados.
 *
 * @details Agrupa v_parada_incidencia mediante codigo_terminal
 * y construye un arreglo JSONB de objetos con las siguientes
 * propiedades:
 *
 * - numero: Número identificador del reporte.
 * - severidad: Nivel de severidad de la incidencia.
 * - estado: Estado operativo almacenado.
 * - narrativa: Descripción textual del evento.
 * - fecha_estimada: Fecha estimada de resolución original.
 * - via: Nombre de la vía afectada.
 * - tramo: Número del tramo afectado.
 * - conectado: Indica si el tramo es un vecino del tramo
 *   propio de la parada.
 *
 * Los elementos se ordenan mediante numero_reporte.
 *
 * @note La agregación conserva los registros diferenciados
 * por sus atributos de tramo. No constituye un conteo
 * de incidencias únicas.
 *
 * Permite incorporar el detalle de incidencias mediante
 * LEFT JOIN sin multiplicar los registros de paradas.
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_parada_incidencia
 * @see fn_paradas_transbordo
 */
CREATE VIEW v_parada_incidencias AS
SELECT d.codigo_terminal,
       jsonb_agg(jsonb_build_object(
           'numero', d.numero_reporte, 'severidad', d.nivel_severidad, 'estado', d.estado_operativo,
           'narrativa', d.narrativa_evento, 'fecha_estimada', d.fecha_estimada_resolucion,
           'via', d.tv, 'tramo', d.tn, 'conectado', d.conectado) ORDER BY d.numero_reporte) AS incidencias
FROM v_parada_incidencia d
GROUP BY d.codigo_terminal;

/**
 * @brief Calcula la cantidad de incidencias activas y preliminares
 * relacionadas con cada parada de transporte.
 *
 * @details Recupera el tramo propio de la parada y sus
 * vecinos directamente conectados mediante v_parada_tramo.
 *
 * Identifica los reportes que afectan dichos tramos
 * mediante afecta_tramo e incidencia.
 *
 * Utiliza count(DISTINCT numero_reporte) para evitar
 * contabilizar repetidamente una incidencia que afecta
 * varios tramos relacionados con la misma parada.
 *
 * Aplica FILTER para obtener dos indicadores independientes:
 *
 * - activas: Cantidad de incidencias almacenadas como activas.
 * - preliminares: Cantidad de incidencias almacenadas
 *   como preliminares.
 *
 * @note Implementa los indicadores correspondientes a HU-05,
 * criterio 4.
 *
 * La búsqueda se realiza mediante las claves de los tramos,
 * no únicamente mediante el nombre de la vía. Esto evita
 * incorporar incidencias de tramos no relacionados con
 * la parada consultada.
 *
 * Los conteos utilizan el estado operativo almacenado,
 * sin recalcular el vencimiento de las incidencias.
 *
 * @security Vista convencional de uso interno.
 *
 * @see v_parada_tramo
 * @see fn_paradas_transbordo
 */
CREATE VIEW v_parada_incidencias_conteo AS
SELECT t.codigo_terminal,
       count(DISTINCT i.numero_reporte) FILTER (WHERE i.estado_operativo = 'activa') AS activas,
       count(DISTINCT i.numero_reporte) FILTER (WHERE i.estado_operativo = 'preliminar') AS preliminares
FROM v_parada_tramo t
JOIN afecta_tramo a ON a.nombre_estado = t.te AND a.nombre_municipio = t.tm
                   AND a.nombre_via = t.tv AND a.numero_tramo = t.tn
JOIN incidencia i ON i.numero_reporte = a.numero_reporte
GROUP BY t.codigo_terminal;

-- Qué hace: Lista las paradas de la ruta, si sirven para transbordo y sus incidencias (HU-05).
/**
 * @brief Consulta las paradas de transporte de una ruta
 * turística, su disponibilidad para transbordo y las
 * incidencias relacionadas con sus tramos.
 *
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - orden: Posición de la parada dentro de la ruta.
 * - codigo_terminal: Identificador de la parada.
 * - nombre_parada: Denominación de la parada.
 * - modalidad: Modalidad de transporte.
 * - estado_parada: Estado operativo de la parada.
 * - nombre_via: Denominación de la vía asociada.
 * - numero_tramo: Número del tramo de la parada.
 * - estado_via: Estado operativo de la vía.
 * - incidencias_activas: Cantidad de incidencias activas.
 * - incidencias_preliminares: Cantidad de incidencias
 *   preliminares pendientes de verificación.
 * - disponible_transbordo: Indicador de disponibilidad
 *   según el estado de la vía.
 * - tramos_conectados: Cantidad de vecinos directamente
 *   conectados con el tramo de la parada.
 * - incidencias: Arreglo JSONB con el detalle de los
 *   reportes relacionados.
 *
 * Si la ruta es visible y no posee paradas de transporte,
 * devuelve un conjunto vacío.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre La ruta solicitada debe existir y ser visible para
 * el visitante actual.
 *
 * @details Recupera la identidad del visitante mediante
 * fn_visitante_actual() y comprueba la visibilidad de
 * la ruta mediante fn_ruta_visible().
 *
 * Consulta v_parada_ruta para identificar las paradas
 * que pertenecen a la secuencia de la ruta solicitada.
 *
 * Incorpora la cantidad de tramos relacionados mediante
 * v_parada_tramos_conteo. Resta una unidad al resultado
 * para excluir el tramo propio de la parada.
 *
 * Incorpora los conteos y detalles de incidencias mediante
 * LEFT JOIN con las vistas auxiliares correspondientes.
 *
 * Utiliza COALESCE para representar la ausencia de incidencias
 * mediante conteos iguales a cero y arreglos JSONB vacíos.
 *
 * Determina disponible_transbordo comprobando que estado_via
 * sea diferente de cierre total por mantenimiento.
 *
 * Las paradas situadas en vías con dicho estado permanecen
 * en el conjunto de resultados, pero se identifican como
 * no disponibles para transbordo.
 *
 * Ordena los registros mediante la posición de cada parada
 * dentro de la secuencia de la ruta.
 *
 * @exception no_data_found (P0002) Si la ruta solicitada
 * no existe o no es visible para el visitante actual.
 *
 * @exception insufficient_privilege (42501) Si la cuenta
 * actual no corresponde a un visitante válido.
 *
 * @security Ejecuta con los privilegios del propietario
 * mediante SECURITY DEFINER y fija search_path a
 * rutasvzla, pg_temp.
 *
 * La consulta se restringe a la ruta cuya visibilidad fue
 * comprobada previamente para el visitante actual.
 *
 * @note Implementa HU-05 y el contrato de lectura utilizado
 * por la pestaña Paradas de V04.
 *
 * El indicador disponible_transbordo depende exclusivamente
 * del estado de la vía en esta implementación.
 *
 * El estado propio de la parada y las incidencias se
 * proporcionan como información adicional, pero no intervienen
 * directamente en el cálculo de dicho indicador.
 *
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 * @see v_parada_ruta
 * @see v_parada_tramos_conteo
 * @see v_parada_incidencias_conteo
 * @see v_parada_incidencias
 */
CREATE FUNCTION fn_paradas_transbordo(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (orden INTEGER, codigo_terminal VARCHAR, nombre_parada VARCHAR, modalidad VARCHAR,
               estado_parada VARCHAR, nombre_via VARCHAR, numero_tramo INTEGER, estado_via VARCHAR,
               incidencias_activas INTEGER, incidencias_preliminares INTEGER, disponible_transbordo BOOLEAN,
               tramos_conectados INTEGER, incidencias JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    v_visitante := fn_visitante_actual();
    PERFORM fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);

    -- Recupera las paradas, su conectividad y los reportes relacionados.
    RETURN QUERY
        SELECT pa.orden, pa.codigo_terminal, pa.nombre_parada, pa.modalidad, pa.estado_parada,
               pa.nombre_via, pa.numero_tramo, pa.estado_via,
               COALESCE(i.activas, 0)::INTEGER, COALESCE(i.preliminares, 0)::INTEGER,
               pa.estado_via <> 'cierre total por mantenimiento',
               t.tramos - 1, COALESCE(d.incidencias, '[]'::jsonb)
        FROM v_parada_ruta pa
        JOIN v_parada_tramos_conteo t ON t.codigo_terminal = pa.codigo_terminal
        LEFT JOIN v_parada_incidencias_conteo i ON i.codigo_terminal = pa.codigo_terminal
        LEFT JOIN v_parada_incidencias d ON d.codigo_terminal = pa.codigo_terminal
        WHERE pa.estado_ruta = p_estado AND pa.municipio_ruta = p_municipio AND pa.nombre_ruta = p_ruta
        ORDER BY pa.orden;
END;
$$;