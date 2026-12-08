-- ============================================================
/**
 * @file database/03_reglas/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Implementa las restricciones relacionales y las operaciones
 * administrativas de las vías, sus modos de movilidad, tramos
 * y conexiones.
 * @spec SDD-MR-03
 *
 * @restriction RR-29, RR-30, RR-103
 *
 * @views
 * 1. v_via_modos
 * 2. v_via_tramos
 * 3. v_via_paradas
 * 4. v_tramo_vecino
 * 5. v_tramo_conexiones
 *
 * @functions
 * 1. tf_via_con_tramo
 * 2. tf_via_con_modo
 * 3. fn_consultar_vias
 * 4. fn_consultar_tramos
 *
 * @procedures
 * 1. sp_registrar_via
 * 2. sp_modificar_via
 * 3. sp_eliminar_via
 * 4. sp_registrar_tramo
 * 5. sp_modificar_tramo
 * 6. sp_conectar_tramos
 * 7. sp_desconectar_tramos
 * 8. sp_eliminar_tramo
 *
 * @triggers
 * 1. tg_via_con_tramo
 * 2. tg_tramo_via_con_tramo
 * 3. tg_via_con_modo
 * 4. tg_via_modo_via_con_modo
 *
 * @pre Las relaciones, claves foráneas, restricciones declarativas
 * y funciones de identidad correspondientes deben existir.
 *
 * @note Implementa las operaciones correspondientes a HU-15.1,
 * HU-15.2, HU-15.3 y HU-15.4 para la administración de vías,
 * y HU-35.1, HU-35.2, HU-35.3 y HU-35.4 para la administración
 * de tramos.
 *
 * RR-29 y RR-30 se comprueban mediante constraint triggers
 * diferidos. Esto permite registrar una vía y sus asociaciones
 * mediante sentencias independientes de una misma transacción.
 *
 * RR-103 se implementa mediante la restricción declarativa
 * ck_conecta_distintos, que impide conectar un tramo consigo mismo.
 *
 * Las conexiones representan relaciones de vecindad entre tramos.
 * Su almacenamiento utiliza los atributos de origen y destino,
 * mientras que las consultas permiten recuperar ambos sentidos.
 *
 * @security Las operaciones administrativas comprueban la identidad
 * mediante fn_administrador_actual(). Los privilegios de ejecución
 * se establecen en la fase 04.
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

-- Qué hace: Revisa que toda vía tenga al menos un tramo (RR-29).
/**
 * @brief Comprueba que cada vía existente posea al menos un tramo.
 * @restriction RR-29
 *
 * @details Obtiene los componentes de la clave natural de la vía
 * mediante las variables de contexto del trigger.
 *
 * Cuando el evento proviene de via, recupera la clave mediante
 * NEW.nombre_estado, NEW.nombre_municipio y NEW.nombre_via.
 *
 * Cuando el evento proviene de tramo, recupera mediante OLD
 * la clave de la vía que anteriormente contenía dicho tramo.
 *
 * Si la vía continúa existiendo, comprueba que tenga al menos
 * un registro asociado en tramo.
 *
 * Si la vía fue eliminada o su clave dejó de existir como
 * consecuencia de una modificación, no exige la conservación
 * de los tramos correspondientes a la clave anterior.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si la vía existe y no posee
 * ningún tramo asociado.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note La función comprueba la participación mínima de la vía.
 * No determina la cantidad máxima de tramos ni exige que su
 * numeración sea consecutiva.
 *
 * @see tg_via_con_tramo
 * @see tg_tramo_via_con_tramo
 */
CREATE FUNCTION tf_via_con_tramo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_estado via.nombre_estado%TYPE;
    v_municipio via.nombre_municipio%TYPE;
    v_via via.nombre_via%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'via' THEN
        v_estado := NEW.nombre_estado;
        v_municipio := NEW.nombre_municipio;
        v_via := NEW.nombre_via;
    ELSE
        v_estado := OLD.nombre_estado;
        v_municipio := OLD.nombre_municipio;
        v_via := OLD.nombre_via;
    END IF;

    -- RR-29: participación mínima de la vía en tramo.
    IF EXISTS (SELECT 1 FROM via
               WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio
                 AND nombre_via = v_via)
       AND NOT EXISTS (SELECT 1 FROM tramo
                       WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio
                         AND nombre_via = v_via) THEN
        RAISE EXCEPTION 'RR-29: la vía % (%, %) debe tener al menos un tramo.',
            v_via, v_municipio, v_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en via: revisa que toda vía tenga al menos un tramo (RR-29); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación mínima de una vía en tramo
 * al registrarla o modificar su clave natural.
 * @restriction RR-29
 *
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio,
 * nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar inicialmente la vía y posteriormente
 * sus tramos mediante sentencias independientes de una misma
 * transacción.
 *
 * La comprobación se realiza al confirmar la transacción,
 * salvo evaluación anticipada mediante SET CONSTRAINTS.
 *
 * También contempla las modificaciones de claves propagadas
 * hacia las relaciones dependientes mediante ON UPDATE CASCADE.
 *
 * @see tf_via_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_via_con_tramo
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_tramo();

-- Qué hace: Al borrar o modificar en tramo: revisa que toda vía tenga al menos un tramo (RR-29); se comprueba al COMMIT.
/**
 * @brief Revalida la participación mínima de una vía al eliminar
 * un tramo o modificar la vía a la que pertenece.
 * @restriction RR-29
 *
 * @event DELETE OR UPDATE OF nombre_estado, nombre_municipio,
 * nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la vía anteriormente asociada conserve
 * al menos un tramo, siempre que continúe existiendo al evaluar
 * la restricción.
 *
 * La evaluación diferida permite sustituir tramos dentro
 * de una misma transacción sin exigir que cada estado intermedio
 * satisfaga la participación mínima.
 *
 * @see tf_via_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_tramo_via_con_tramo
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON tramo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_tramo();

-- Qué hace: Revisa que toda vía permita al menos un modo de movilidad (RR-30).
/**
 * @brief Comprueba que cada vía existente permita al menos
 * un modo de movilidad.
 * @restriction RR-30
 *
 * @details Recupera la clave natural de la vía mediante NEW
 * cuando el evento proviene de via.
 *
 * Cuando el evento proviene de via_modo, recupera mediante OLD
 * la clave de la vía que anteriormente poseía dicha asociación.
 *
 * Si la vía continúa existiendo, comprueba que posea al menos
 * un modo registrado en via_modo.
 *
 * Si la vía correspondiente a la clave recuperada ya no existe,
 * finaliza sin exigir la conservación de sus asociaciones.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si la vía existe y no tiene
 * ningún modo de movilidad permitido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Esta función comprueba la participación mínima en via_modo.
 * Los valores admitidos para los modos de movilidad se establecen
 * mediante las restricciones declarativas correspondientes.
 *
 * @see tg_via_con_modo
 * @see tg_via_modo_via_con_modo
 */
CREATE FUNCTION tf_via_con_modo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_estado via.nombre_estado%TYPE;
    v_municipio via.nombre_municipio%TYPE;
    v_via via.nombre_via%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'via' THEN
        v_estado := NEW.nombre_estado;
        v_municipio := NEW.nombre_municipio;
        v_via := NEW.nombre_via;
    ELSE
        v_estado := OLD.nombre_estado;
        v_municipio := OLD.nombre_municipio;
        v_via := OLD.nombre_via;
    END IF;

    -- RR-30: participación mínima de la vía en via_modo.
    IF EXISTS (SELECT 1 FROM via
               WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio
                 AND nombre_via = v_via)
       AND NOT EXISTS (SELECT 1 FROM via_modo
                       WHERE nombre_estado = v_estado AND nombre_municipio = v_municipio
                         AND nombre_via = v_via) THEN
        RAISE EXCEPTION 'RR-30: la vía % (%, %) debe tener al menos un modo permitido.',
            v_via, v_municipio, v_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en via: revisa que toda vía permita al menos un modo de movilidad (RR-30); se comprueba al COMMIT.
/**
 * @brief Comprueba la participación mínima de una vía en via_modo
 * al registrarla o modificar su clave natural.
 * @restriction RR-30
 *
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio,
 * nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar la vía antes de incorporar sus modos
 * de movilidad dentro de la misma transacción.
 *
 * La restricción se comprueba utilizando las asociaciones
 * existentes al momento de su evaluación.
 *
 * @see tf_via_con_modo
 */
CREATE CONSTRAINT TRIGGER tg_via_con_modo
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_modo();

-- Qué hace: Al borrar o modificar en via_modo: revisa que toda vía permita al menos un modo de movilidad (RR-30); se comprueba al COMMIT.
/**
 * @brief Revalida los modos obligatorios de una vía al retirar
 * o modificar sus asociaciones de movilidad.
 * @restriction RR-30
 *
 * @event DELETE OR UPDATE OF nombre_estado, nombre_municipio,
 * nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la vía anteriormente asociada conserve
 * al menos un modo de movilidad permitido al evaluar la restricción.
 *
 * La evaluación diferida permite sustituir completamente
 * los modos asociados mediante operaciones coordinadas
 * de eliminación e inserción.
 *
 * @see tf_via_con_modo
 */
CREATE CONSTRAINT TRIGGER tg_via_modo_via_con_modo
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON via_modo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_modo();

-- Qué hace: Registra una vía con sus modos y sus primeros tramos (RR-29, RR-30).
/**
 * @brief Registra una vía junto con sus modos de movilidad
 * permitidos y sus tramos iniciales.
 * @restriction RR-29, RR-30
 *
 * @param p_nombre_estado Estado al que pertenece la vía (VARCHAR).
 * @param p_nombre_municipio Municipio de la vía (VARCHAR).
 * @param p_nombre_via Denominación de la vía (VARCHAR).
 * @param p_tipo_via Tipo de infraestructura vial (VARCHAR).
 * @param p_condicion_terreno Condición del terreno (VARCHAR).
 * @param p_estado_via Estado operativo de la vía (VARCHAR).
 *
 * @param p_modos Arreglo de modos de movilidad permitidos
 * en la vía (VARCHAR[]).
 *
 * @param p_tramos_escalinata Arreglo de indicadores que establece
 * si cada tramo inicial posee escalinatas (BOOLEAN[]).
 *
 * @param p_tramos_desnivel Arreglo de indicadores que establece
 * si cada tramo inicial posee desniveles (BOOLEAN[]).
 *
 * Los arreglos de características de los tramos deben tener
 * la misma cardinalidad. Los elementos de una misma posición
 * representan las características de un mismo tramo.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El municipio indicado debe existir.
 *
 * @details La operación comprende las siguientes etapas:
 *
 * 1. Comprueba la identidad administrativa y la correspondencia
 *    entre los arreglos de características de los tramos.
 *
 * 2. Registra los atributos principales de la vía utilizando
 *    su clave natural compuesta.
 *
 * 3. Incorpora los modos de movilidad mediante unnest()
 *    y SELECT DISTINCT, evitando duplicados en la entrada.
 *
 * 4. Convierte los arreglos de características de los tramos
 *    en registros mediante unnest() WITH ORDINALITY.
 *
 * WITH ORDINALITY incorpora una posición consecutiva, comenzando
 * en 1, que se utiliza como número identificador de cada tramo
 * dentro de la nueva vía.
 *
 * Las participaciones mínimas en tramo y via_modo se comprueban
 * mediante los constraint triggers correspondientes.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, la vía queda registrada con al menos un tramo
 * y un modo de movilidad permitido.
 *
 * @exception invalid_parameter_value (22023) Si los arreglos
 * de características de los tramos tienen cardinalidades distintas.
 *
 * @exception unique_violation (23505) Si ya existe una vía
 * con la misma clave natural.
 *
 * @exception foreign_key_violation (23503) Si el municipio
 * indicado no existe.
 *
 * @exception check_violation (23514) Si se incumplen las
 * restricciones declarativas o las participaciones obligatorias.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-15.1. Todas las escrituras participan
 * en la transacción del llamador.
 *
 * Las conexiones entre tramos se registran mediante
 * sp_conectar_tramos().
 *
 * @see fn_administrador_actual
 * @see tf_via_con_tramo
 * @see tf_via_con_modo
 * @see sp_conectar_tramos
 */
CREATE PROCEDURE sp_registrar_via(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR,
    p_tipo_via VARCHAR, p_condicion_terreno VARCHAR, p_estado_via VARCHAR,
    p_modos VARCHAR[], p_tramos_escalinata BOOLEAN[], p_tramos_desnivel BOOLEAN[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();

    -- Comprueba la correspondencia posicional de los atributos de los tramos.
    IF cardinality(p_tramos_escalinata) IS DISTINCT FROM cardinality(p_tramos_desnivel) THEN
        RAISE EXCEPTION 'Cada tramo indica si tiene escalinata y si tiene desnivel.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    BEGIN
        INSERT INTO via (nombre_estado, nombre_municipio, nombre_via, tipo_via, condicion_terreno, estado_via)
            VALUES (p_nombre_estado, p_nombre_municipio, p_nombre_via, p_tipo_via, p_condicion_terreno, p_estado_via);

    -- HU-15.1, criterio 3: unicidad de la vía dentro del municipio.
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe la vía % en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_via';

    -- HU-15.1, criterio 2: existencia del municipio correspondiente.
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'El municipio % de % no existe.', p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_via_municipio';
    END;

    -- RR-30: establece los modos de movilidad permitidos.
    INSERT INTO via_modo (nombre_estado, nombre_municipio, nombre_via, modo)
        SELECT DISTINCT p_nombre_estado, p_nombre_municipio, p_nombre_via, m.modo
        FROM unnest(p_modos) AS m(modo);

    -- RR-29: registra los tramos iniciales mediante numeración posicional.
    INSERT INTO tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo, tiene_escalinata, tiene_desnivel)
        SELECT p_nombre_estado, p_nombre_municipio, p_nombre_via, t.numero, t.escalinata, t.desnivel
        FROM unnest(p_tramos_escalinata, p_tramos_desnivel) WITH ORDINALITY AS t(escalinata, desnivel, numero);
END;
$$;

/**
 * @brief Agrupa los modos de movilidad permitidos para cada vía.
 *
 * @details Consulta via_modo y agrupa sus registros mediante
 * los tres componentes de la clave natural de la vía:
 *
 * - nombre_estado.
 * - nombre_municipio.
 * - nombre_via.
 *
 * Utiliza array_agg() para construir un arreglo de modos
 * ordenado mediante el atributo modo.
 *
 * @note La agregación previa permite incorporar los modos
 * mediante LEFT JOIN sin multiplicar los registros de vías,
 * tramos y paradas.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_vias
 */
CREATE VIEW v_via_modos AS
SELECT m.nombre_estado, m.nombre_municipio, m.nombre_via, array_agg(m.modo ORDER BY m.modo) AS modos
FROM via_modo m
GROUP BY m.nombre_estado, m.nombre_municipio, m.nombre_via;

/**
 * @brief Calcula la cantidad de tramos registrados en cada vía.
 *
 * @details Agrupa tramo mediante la clave natural de la vía
 * y utiliza count() para obtener la cantidad de registros
 * correspondientes a cada agrupación.
 *
 * El resultado se convierte a INTEGER y se representa
 * mediante el atributo tramos.
 *
 * @note El conteo representa la cantidad de tramos existentes,
 * no el mayor número de tramo registrado. Ambos valores pueden
 * ser diferentes cuando se eliminan tramos intermedios.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_vias
 */
CREATE VIEW v_via_tramos AS
SELECT t.nombre_estado, t.nombre_municipio, t.nombre_via, count(*)::INTEGER AS tramos
FROM tramo t
GROUP BY t.nombre_estado, t.nombre_municipio, t.nombre_via;

/**
 * @brief Calcula la cantidad de paradas de transporte asociadas
 * a los tramos de cada vía.
 *
 * @details Consulta esta_en y agrupa las asociaciones mediante
 * nombre_estado, nombre_municipio y nombre_via.
 *
 * Utiliza count() para determinar la cantidad de asociaciones
 * de paradas correspondientes a los tramos de cada vía.
 *
 * @note La vista no aplica filtros sobre el estado operativo
 * de las paradas ni sobre el estado de la vía.
 *
 * Permite incorporar el indicador de paradas en los listados
 * administrativos de infraestructura vial.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see fn_consultar_vias
 */
CREATE VIEW v_via_paradas AS
SELECT e.nombre_estado, e.nombre_municipio, e.nombre_via, count(*)::INTEGER AS paradas
FROM esta_en e
GROUP BY e.nombre_estado, e.nombre_municipio, e.nombre_via;

/**
 * @brief Representa las conexiones entre tramos en ambos sentidos.
 *
 * @details Consulta conecta y construye una relación auxiliar
 * que permite recuperar los vecinos de cada tramo.
 *
 * La primera consulta representa las conexiones almacenadas
 * desde el tramo de origen hacia el tramo de destino.
 *
 * La segunda consulta invierte los extremos, representando
 * las conexiones desde el destino hacia el origen.
 *
 * Utiliza UNION ALL para combinar ambas representaciones.
 *
 * Los atributos nombre_estado, nombre_municipio, nombre_via
 * y numero_tramo identifican al tramo consultado.
 *
 * Los atributos estado, municipio, via y tramo identifican
 * al tramo vecino.
 *
 * @note La representación bidireccional evita almacenar
 * intencionalmente dos asociaciones para una misma conexión.
 *
 * UNION ALL no elimina duplicados. Si existen conexiones
 * almacenadas en ambos sentidos, sus representaciones pueden
 * aparecer repetidas en esta vista.
 *
 * La vista únicamente representa vecinos directamente conectados.
 * No realiza una búsqueda recursiva ni calcula caminos dentro
 * del grafo de movilidad.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see sp_conectar_tramos
 * @see sp_desconectar_tramos
 * @see v_tramo_conexiones
 */
CREATE VIEW v_tramo_vecino AS
SELECT c.estado_origen AS nombre_estado, c.municipio_origen AS nombre_municipio,
       c.via_origen AS nombre_via, c.tramo_origen AS numero_tramo,
       c.estado_destino AS estado, c.municipio_destino AS municipio, c.via_destino AS via,
       c.tramo_destino AS tramo
FROM conecta c
UNION ALL
SELECT c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino,
       c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen
FROM conecta c;

/**
 * @brief Agrupa los tramos vecinos de cada tramo de la
 * infraestructura vial.
 *
 * @details Consulta v_tramo_vecino y agrupa sus registros
 * mediante la clave natural completa del tramo.
 *
 * Construye un arreglo JSONB de objetos con las siguientes
 * propiedades:
 *
 * - estado: Estado al que pertenece el tramo vecino.
 * - municipio: Municipio del tramo vecino.
 * - via: Denominación de la vía correspondiente.
 * - tramo: Número identificador del tramo vecino.
 *
 * Los elementos se ordenan mediante los componentes de
 * la clave natural de los tramos conectados.
 *
 * @note La vista consolida las conexiones en una sola fila
 * por tramo que posea vecinos.
 *
 * Los tramos sin conexiones se incorporan posteriormente
 * mediante LEFT JOIN y sus colecciones se representan
 * mediante arreglos JSONB vacíos.
 *
 * @security Vista convencional de uso interno, sin concesiones
 * directas de privilegios a los actores de la aplicación.
 *
 * @see v_tramo_vecino
 * @see fn_consultar_tramos
 */
CREATE VIEW v_tramo_conexiones AS
SELECT o.nombre_estado, o.nombre_municipio, o.nombre_via, o.numero_tramo,
       jsonb_agg(jsonb_build_object('estado', o.estado, 'municipio', o.municipio, 'via', o.via, 'tramo', o.tramo)
                 ORDER BY o.estado, o.municipio, o.via, o.tramo) AS conexiones
FROM v_tramo_vecino o
GROUP BY o.nombre_estado, o.nombre_municipio, o.nombre_via, o.numero_tramo;

-- Qué hace: Lista las vías con sus características y número de tramos y paradas (V16).
/**
 * @brief Consulta las vías registradas, sus características
 * operativas y sus indicadores de infraestructura.
 *
 * @param p_nombre_estado Estado al que pertenecen las vías
 * solicitadas (VARCHAR). NULL omite el filtro por estado.
 *
 * @param p_nombre_municipio Municipio al que pertenecen las vías
 * solicitadas (VARCHAR). NULL omite el filtro por municipio.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_via: Denominación de la vía.
 * - tipo_via: Tipo de infraestructura vial.
 * - condicion_terreno: Condición registrada del terreno.
 * - estado_via: Estado operativo de la vía.
 * - modos: Arreglo de modos de movilidad permitidos.
 * - tramos: Cantidad de tramos registrados.
 * - nombre_estado: Estado al que pertenece la vía.
 * - nombre_municipio: Municipio al que pertenece la vía.
 * - paradas: Cantidad de paradas asociadas a sus tramos.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera los atributos principales de via e incorpora
 * mediante LEFT JOIN las vistas auxiliares de modos, tramos
 * y paradas.
 *
 * Cada vista agrega previamente sus registros mediante la clave
 * natural de la vía, evitando la multiplicación de filas entre
 * asociaciones independientes.
 *
 * Utiliza COALESCE para representar la ausencia de modos mediante
 * un arreglo vacío y la ausencia de tramos o paradas mediante cero.
 *
 * Aplica los filtros de estado y municipio de manera independiente.
 * Si ambos parámetros son NULL, recupera todas las vías registradas.
 *
 * Ordena los resultados mediante estado, municipio y nombre de vía.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-15.2 y el contrato de lectura utilizado
 * por la vista administrativa V16.
 *
 * Las vistas auxiliares permiten construir los indicadores
 * sin utilizar subconsultas en la lista SELECT.
 *
 * @see fn_administrador_actual
 * @see v_via_modos
 * @see v_via_tramos
 * @see v_via_paradas
 * @see fn_consultar_tramos
 */
CREATE FUNCTION fn_consultar_vias(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
RETURNS TABLE (nombre_via VARCHAR, tipo_via VARCHAR, condicion_terreno VARCHAR, estado_via VARCHAR,
               modos VARCHAR[], tramos INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR,
               paradas INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT v.nombre_via, v.tipo_via, v.condicion_terreno, v.estado_via,
               coalesce(m.modos, '{}'), coalesce(t.tramos, 0),
               v.nombre_estado, v.nombre_municipio, coalesce(e.paradas, 0)
        FROM via v
        LEFT JOIN v_via_modos m ON m.nombre_estado = v.nombre_estado AND m.nombre_municipio = v.nombre_municipio
                               AND m.nombre_via = v.nombre_via
        LEFT JOIN v_via_tramos t ON t.nombre_estado = v.nombre_estado AND t.nombre_municipio = v.nombre_municipio
                                AND t.nombre_via = v.nombre_via
        LEFT JOIN v_via_paradas e ON e.nombre_estado = v.nombre_estado AND e.nombre_municipio = v.nombre_municipio
                                 AND e.nombre_via = v.nombre_via
        WHERE (p_nombre_estado IS NULL OR v.nombre_estado = p_nombre_estado)
          AND (p_nombre_municipio IS NULL OR v.nombre_municipio = p_nombre_municipio)
        ORDER BY v.nombre_estado, v.nombre_municipio, v.nombre_via;
END;
$$;

-- Qué hace: Edita una vía: clave, tipo, terreno, estado y modos.
/**
 * @brief Modifica la identidad territorial, las características
 * operativas y los modos de movilidad permitidos de una vía.
 * @restriction RR-29, RR-30
 *
 * @param p_nombre_estado Estado actual de la vía (VARCHAR).
 * @param p_nombre_municipio Municipio actual de la vía (VARCHAR).
 * @param p_nombre_via Denominación actual de la vía (VARCHAR).
 *
 * @param p_nuevo_estado Nuevo estado al que pertenece la vía
 * (VARCHAR).
 *
 * @param p_nuevo_municipio Nuevo municipio al que pertenece
 * la vía (VARCHAR).
 *
 * @param p_nuevo_nombre Nueva denominación de la vía (VARCHAR).
 * @param p_tipo_via Nuevo tipo de infraestructura vial (VARCHAR).
 * @param p_condicion_terreno Nueva condición del terreno (VARCHAR).
 * @param p_estado_via Nuevo estado operativo de la vía (VARCHAR).
 *
 * @param p_modos Arreglo completo de modos de movilidad que
 * deben permanecer permitidos en la vía (VARCHAR[]).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La vía que se desea modificar debe existir.
 * @pre El nuevo municipio indicado debe existir.
 *
 * @details Localiza la vía mediante los componentes de su clave
 * natural anterior y actualiza sus atributos.
 *
 * Los cambios de estado, municipio o nombre que afectan la clave
 * natural se propagan hacia las relaciones correspondientes
 * mediante las acciones referenciales ON UPDATE CASCADE.
 *
 * Utiliza la nueva clave natural para actualizar los modos
 * de movilidad asociados.
 *
 * Elimina los modos que no pertenecen al nuevo conjunto
 * e incorpora aquellos que todavía no están registrados.
 *
 * Utiliza SELECT DISTINCT para evitar duplicados en el arreglo
 * de entrada y ON CONFLICT DO NOTHING para conservar las
 * asociaciones que ya existen.
 *
 * La participación mínima en via_modo se comprueba mediante
 * los constraint triggers diferidos.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, la vía conserva sus relaciones dependientes
 * y presenta los datos y modos de movilidad actualizados.
 *
 * @exception unique_violation (23505) Si la nueva clave natural
 * coincide con la de una vía existente.
 *
 * @exception foreign_key_violation (23503) Si el nuevo municipio
 * indicado no existe.
 *
 * @exception no_data_found (P0002) Si la vía correspondiente
 * a la clave anterior no existe.
 *
 * @exception check_violation (23514) Si los nuevos atributos
 * incumplen restricciones declarativas o la vía queda sin
 * modos de movilidad permitidos.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-15.3. El arreglo p_modos representa
 * el conjunto final deseado, no únicamente los nuevos modos
 * que se quieren agregar.
 *
 * La modificación de estado_via no elimina directamente los
 * tramos ni las paradas que pertenecen a la vía.
 *
 * Todas las escrituras participan en la transacción del llamador.
 *
 * @see fn_administrador_actual
 * @see tf_via_con_tramo
 * @see tf_via_con_modo
 */
CREATE PROCEDURE sp_modificar_via(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_tipo_via VARCHAR, p_condicion_terreno VARCHAR, p_estado_via VARCHAR, p_modos VARCHAR[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();

    -- ON UPDATE CASCADE propaga las modificaciones de la clave natural.
    BEGIN
        UPDATE via
        SET nombre_estado = p_nuevo_estado, nombre_municipio = p_nuevo_municipio, nombre_via = p_nuevo_nombre,
            tipo_via = p_tipo_via, condicion_terreno = p_condicion_terreno, estado_via = p_estado_via
        WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
          AND nombre_via = p_nombre_via;
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe la vía % en %, %.', p_nuevo_nombre, p_nuevo_municipio, p_nuevo_estado
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_via';
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'El municipio % de % no existe.', p_nuevo_municipio, p_nuevo_estado
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_via_municipio';
    END;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vía % no existe en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'no_data_found';
    END IF;

    -- RR-30: retira los modos que no pertenecen al nuevo conjunto.
    DELETE FROM via_modo m
    WHERE m.nombre_estado = p_nuevo_estado AND m.nombre_municipio = p_nuevo_municipio
      AND m.nombre_via = p_nuevo_nombre
      AND NOT (m.modo = ANY (coalesce(p_modos, ARRAY[]::VARCHAR[])));

    -- Incorpora los modos nuevos y conserva las asociaciones existentes.
    INSERT INTO via_modo (nombre_estado, nombre_municipio, nombre_via, modo)
        SELECT DISTINCT p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, m.modo
        FROM unnest(p_modos) AS m(modo)
        ON CONFLICT DO NOTHING;
END;
$$;

-- Qué hace: Borra una vía con sus tramos si ninguno tiene paradas ni incidencias.
/**
 * @brief Elimina una vía y sus relaciones dependientes cuando
 * las restricciones de integridad referencial lo permiten.
 *
 * @param p_nombre_estado Estado al que pertenece la vía (VARCHAR).
 * @param p_nombre_municipio Municipio de la vía (VARCHAR).
 * @param p_nombre_via Denominación de la vía (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La vía indicada debe existir.
 *
 * @details Elimina el registro correspondiente en via utilizando
 * su clave natural compuesta.
 *
 * Las acciones referenciales ON DELETE CASCADE permiten eliminar
 * los modos de movilidad, tramos y conexiones dependientes
 * que admiten dicha operación.
 *
 * Las referencias protegidas mediante ON DELETE RESTRICT
 * impiden eliminar la vía cuando alguno de sus tramos posee
 * asociaciones incompatibles con el borrado.
 *
 * Captura las violaciones de integridad referencial y recupera
 * el nombre de la restricción mediante GET STACKED DIAGNOSTICS.
 *
 * Traduce los conflictos de eliminación según la restricción:
 *
 * - fk_esta_en_tramo: Existen paradas asociadas.
 * - fk_afecta_tramo_tramo: Existen incidencias asociadas.
 * - fk_se_ubica_en_tramo: Existen hitos asociados.
 *
 * Para las demás restricciones utiliza un mensaje genérico
 * de registros asociados.
 *
 * Conserva el código de error original mediante SQLSTATE
 * y el nombre de la restricción mediante CONSTRAINT.
 *
 * @post Si la eliminación y las restricciones de la transacción
 * se satisfacen, la vía y sus asociaciones eliminables
 * dejan de existir.
 *
 * @exception no_data_found (P0002) Si la vía indicada no existe.
 *
 * @exception foreign_key_violation (23503) Si una referencia
 * impide eliminar la vía o alguno de sus tramos.
 *
 * @exception restrict_violation (23001) Si se incumple una
 * restricción referencial de tipo RESTRICT.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-15.4. La eliminación completa de una vía
 * no exige conservar sus participaciones en tramo y via_modo,
 * puesto que RR-29 y RR-30 solo comprueban vías existentes.
 *
 * La operación participa en la transacción del llamador y
 * no confirma parcialmente sus eliminaciones.
 *
 * @see fn_administrador_actual
 * @see sp_eliminar_tramo
 */
CREATE PROCEDURE sp_eliminar_via(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM via
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vía % no existe en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'no_data_found';
    END IF;

-- Identifica las referencias que impiden eliminar la infraestructura vial.
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'La vía % no se elimina porque tiene % en sus tramos.', p_nombre_via,
        CASE v_clave
            WHEN 'fk_esta_en_tramo' THEN 'paradas'
            WHEN 'fk_afecta_tramo_tramo' THEN 'incidencias'
            WHEN 'fk_se_ubica_en_tramo' THEN 'hitos'
            ELSE 'registros asociados'
        END
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- Qué hace: Agrega un tramo al final de una vía y le asigna el siguiente número.
/**
 * @brief Incorpora un nuevo tramo a una vía existente y genera
 * su número identificador dentro de dicha vía.
 *
 * @param p_nombre_estado Estado al que pertenece la vía (VARCHAR).
 * @param p_nombre_municipio Municipio de la vía (VARCHAR).
 * @param p_nombre_via Denominación de la vía (VARCHAR).
 *
 * @param p_tiene_escalinata Indica si el nuevo tramo posee
 * escalinatas (BOOLEAN).
 *
 * @param p_tiene_desnivel Indica si el nuevo tramo posee
 * desniveles (BOOLEAN).
 *
 * @param[out] p_numero_tramo Número asignado al nuevo tramo
 * dentro de la vía (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre La vía a la que se desea incorporar el tramo debe existir.
 *
 * @details Recupera la vía mediante su clave natural y bloquea
 * su fila utilizando FOR NO KEY UPDATE.
 *
 * El bloqueo coordina las ejecuciones concurrentes de este
 * procedimiento sobre la misma vía.
 *
 * Obtiene el mayor número de tramo actualmente registrado
 * mediante max(numero_tramo) y agrega una unidad.
 *
 * Si la vía todavía no posee tramos visibles para la transacción,
 * utiliza COALESCE para establecer el primer número en 1.
 *
 * Bajo READ COMMITTED, las ejecuciones concurrentes que adquieren
 * este mismo bloqueo pueden observar los tramos confirmados
 * por las transacciones anteriores antes de calcular el número.
 *
 * Finalmente registra el nuevo tramo con las características
 * proporcionadas.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, el nuevo tramo queda asociado a la vía
 * y su número se devuelve mediante p_numero_tramo.
 *
 * @exception no_data_found (P0002) Si la vía indicada no existe.
 *
 * @exception check_violation (23514) Si los atributos del tramo
 * incumplen alguna restricción declarativa.
 *
 * @exception unique_violation (23505) Si el número generado
 * entra en conflicto con una clave de tramo existente.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-35.1, criterios 1 y 2.
 *
 * La numeración se calcula independientemente para cada vía.
 * No utiliza una secuencia global ni renumera los tramos existentes.
 *
 * Si se elimina el tramo de mayor número, dicho número puede
 * volver a asignarse posteriormente.
 *
 * La coordinación mediante el bloqueo depende de que las
 * operaciones concurrentes utilicen el mismo mecanismo.
 *
 * Las conexiones del nuevo tramo se registran posteriormente
 * mediante sp_conectar_tramos().
 *
 * @see fn_administrador_actual
 * @see sp_conectar_tramos
 */
CREATE PROCEDURE sp_registrar_tramo(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR,
    p_tiene_escalinata BOOLEAN, p_tiene_desnivel BOOLEAN, OUT p_numero_tramo INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();

    -- Coordina la generación concurrente de números de tramo por vía.
    PERFORM 1 FROM via
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via
    FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vía % no existe en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'no_data_found';
    END IF;

    -- Calcula el siguiente número a partir del mayor tramo existente.
    SELECT coalesce(max(t.numero_tramo), 0) + 1 INTO p_numero_tramo
    FROM tramo t
    WHERE t.nombre_estado = p_nombre_estado AND t.nombre_municipio = p_nombre_municipio
      AND t.nombre_via = p_nombre_via;

    INSERT INTO tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo, tiene_escalinata, tiene_desnivel)
        VALUES (p_nombre_estado, p_nombre_municipio, p_nombre_via, p_numero_tramo, p_tiene_escalinata, p_tiene_desnivel);
END;
$$;

-- Qué hace: Lista los tramos de una vía y con qué otros tramos se conectan.
/**
 * @brief Consulta los tramos de una vía y sus conexiones
 * con otros tramos de la infraestructura vial.
 *
 * @param p_nombre_estado Estado al que pertenece la vía (VARCHAR).
 * @param p_nombre_municipio Municipio de la vía (VARCHAR).
 * @param p_nombre_via Denominación de la vía (VARCHAR).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - numero_tramo: Número identificador del tramo.
 * - tiene_escalinata: Indica si posee escalinatas.
 * - tiene_desnivel: Indica si posee desniveles.
 * - conexiones: Arreglo JSONB de tramos vecinos.
 *
 * Cada conexión se representa mediante las propiedades estado,
 * municipio, via y tramo.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera los registros de tramo correspondientes
 * a los tres componentes de la clave natural de la vía.
 *
 * Incorpora mediante LEFT JOIN los vecinos agrupados previamente
 * en v_tramo_conexiones.
 *
 * Utiliza COALESCE para representar los tramos sin conexiones
 * mediante un arreglo JSONB vacío.
 *
 * Ordena los registros por numero_tramo.
 *
 * Si la vía indicada no posee tramos o no existe, devuelve
 * un conjunto vacío.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-35.2. Las conexiones se presentan en ambos
 * sentidos, independientemente del orden de los extremos
 * utilizado durante su registro.
 *
 * La consulta devuelve exclusivamente los vecinos inmediatos
 * de cada tramo, no todos los tramos alcanzables mediante
 * conexiones sucesivas.
 *
 * @see fn_administrador_actual
 * @see v_tramo_vecino
 * @see v_tramo_conexiones
 */
CREATE FUNCTION fn_consultar_tramos(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR)
RETURNS TABLE (numero_tramo INTEGER, tiene_escalinata BOOLEAN, tiene_desnivel BOOLEAN, conexiones JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT t.numero_tramo, t.tiene_escalinata, t.tiene_desnivel, coalesce(o.conexiones, '[]'::jsonb)
        FROM tramo t
        LEFT JOIN v_tramo_conexiones o ON o.nombre_estado = t.nombre_estado AND o.nombre_municipio = t.nombre_municipio
                                      AND o.nombre_via = t.nombre_via AND o.numero_tramo = t.numero_tramo
        WHERE t.nombre_estado = p_nombre_estado AND t.nombre_municipio = p_nombre_municipio
          AND t.nombre_via = p_nombre_via
        ORDER BY t.numero_tramo;
END;
$$;

-- Qué hace: Cambia si un tramo tiene escalinata o desnivel.
/**
 * @brief Modifica las características de accesibilidad
 * de un tramo de la infraestructura vial.
 *
 * @param p_nombre_estado Estado al que pertenece el tramo (VARCHAR).
 * @param p_nombre_municipio Municipio del tramo (VARCHAR).
 * @param p_nombre_via Denominación de la vía correspondiente
 * (VARCHAR).
 *
 * @param p_numero_tramo Número identificador del tramo (INTEGER).
 *
 * @param p_tiene_escalinata Nuevo indicador de presencia
 * de escalinatas (BOOLEAN).
 *
 * @param p_tiene_desnivel Nuevo indicador de presencia
 * de desniveles (BOOLEAN).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El tramo que se desea modificar debe existir.
 *
 * @details Localiza el tramo mediante los cuatro componentes
 * de su clave natural y actualiza los atributos tiene_escalinata
 * y tiene_desnivel.
 *
 * No modifica la identidad del tramo, la vía a la que pertenece
 * ni sus asociaciones con otros registros.
 *
 * Utiliza FOUND para comprobar si la sentencia UPDATE afectó
 * algún registro.
 *
 * @post Si la operación se confirma, el tramo conserva su
 * identidad y presenta las características actualizadas.
 *
 * @exception no_data_found (P0002) Si el tramo indicado no existe.
 *
 * @exception check_violation (23514) Si los nuevos atributos
 * incumplen alguna restricción declarativa.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-35.3, criterio 1.
 *
 * Los indicadores describen las características registradas
 * del tramo. El procedimiento no calcula pendientes ni
 * determina automáticamente su accesibilidad.
 *
 * Las conexiones se administran por separado mediante
 * sp_conectar_tramos() y sp_desconectar_tramos().
 *
 * @see fn_administrador_actual
 * @see sp_conectar_tramos
 * @see sp_desconectar_tramos
 */
CREATE PROCEDURE sp_modificar_tramo(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR, p_numero_tramo INTEGER,
    p_tiene_escalinata BOOLEAN, p_tiene_desnivel BOOLEAN)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE tramo
    SET tiene_escalinata = p_tiene_escalinata, tiene_desnivel = p_tiene_desnivel
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via AND numero_tramo = p_numero_tramo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El tramo % de la vía % no existe.', p_numero_tramo, p_nombre_via
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- Qué hace: Conecta dos tramos; la conexión se guarda una sola vez (RR-103).
/**
 * @brief Registra una conexión entre dos tramos de la
 * infraestructura vial.
 * @restriction RR-103
 *
 * @param p_estado_a Estado del primer tramo (VARCHAR).
 * @param p_municipio_a Municipio del primer tramo (VARCHAR).
 * @param p_via_a Denominación de la vía del primer tramo (VARCHAR).
 * @param p_tramo_a Número identificador del primer tramo (INTEGER).
 *
 * @param p_estado_b Estado del segundo tramo (VARCHAR).
 * @param p_municipio_b Municipio del segundo tramo (VARCHAR).
 * @param p_via_b Denominación de la vía del segundo tramo (VARCHAR).
 * @param p_tramo_b Número identificador del segundo tramo (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre Ambos tramos deben existir y representar claves distintas.
 *
 * @details Representa la conexión mediante las claves naturales
 * completas de los dos tramos.
 *
 * Antes de insertar, comprueba si existe una conexión almacenada
 * desde el segundo tramo hacia el primero.
 *
 * Si encuentra dicha asociación, finaliza sin registrar
 * nuevamente la conexión.
 *
 * En caso contrario, inserta la asociación desde el primer
 * tramo hacia el segundo utilizando ON CONFLICT DO NOTHING
 * para evitar repetir una conexión que produzca un conflicto
 * de unicidad.
 *
 * RR-103 se comprueba mediante la restricción declarativa
 * ck_conecta_distintos, que impide utilizar el mismo tramo
 * como ambos extremos de la conexión.
 *
 * Las claves foráneas comprueban la existencia de los tramos
 * relacionados.
 *
 * @post Si la operación y las restricciones se satisfacen,
 * existe una conexión entre ambos tramos.
 *
 * @exception check_violation (23514) Si se intenta conectar
 * un tramo consigo mismo.
 *
 * @exception foreign_key_violation (23503) Si alguno de los
 * tramos indicados no existe.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-35.1, criterio 3, y HU-35.3, criterio 2.
 *
 * Los tramos pueden pertenecer a vías diferentes. La orientación
 * de almacenamiento no representa necesariamente una restricción
 * sobre el sentido de desplazamiento.
 *
 * La operación procura ser idempotente respecto de las conexiones
 * existentes, independientemente del orden de sus extremos.
 *
 * @warning La comprobación de la conexión inversa y la inserción
 * se realizan mediante sentencias independientes, sin adquirir
 * explícitamente un bloqueo común sobre los extremos.
 *
 * La prevención de conexiones inversas concurrentes depende
 * también de las restricciones de unicidad disponibles y del
 * aislamiento de la transacción.
 *
 * @see fn_administrador_actual
 * @see v_tramo_vecino
 * @see sp_desconectar_tramos
 */
CREATE PROCEDURE sp_conectar_tramos(
    p_estado_a VARCHAR, p_municipio_a VARCHAR, p_via_a VARCHAR, p_tramo_a INTEGER,
    p_estado_b VARCHAR, p_municipio_b VARCHAR, p_via_b VARCHAR, p_tramo_b INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();

    -- Evita registrar nuevamente una conexión almacenada en sentido inverso.
    IF EXISTS (SELECT 1 FROM conecta c
               WHERE c.estado_origen = p_estado_b AND c.municipio_origen = p_municipio_b
                 AND c.via_origen = p_via_b AND c.tramo_origen = p_tramo_b
                 AND c.estado_destino = p_estado_a AND c.municipio_destino = p_municipio_a
                 AND c.via_destino = p_via_a AND c.tramo_destino = p_tramo_a) THEN
        RETURN;
    END IF;

    -- Registra la conexión sin repetir asociaciones que produzcan conflictos.
    INSERT INTO conecta VALUES (p_estado_a, p_municipio_a, p_via_a, p_tramo_a,
                                p_estado_b, p_municipio_b, p_via_b, p_tramo_b)
        ON CONFLICT DO NOTHING;

-- RR-103: traduce el rechazo de una conexión de un tramo consigo mismo.
EXCEPTION WHEN check_violation THEN
    RAISE EXCEPTION 'Un tramo no se conecta consigo mismo.'
        USING ERRCODE = 'check_violation', CONSTRAINT = 'ck_conecta_distintos';
WHEN foreign_key_violation THEN
    RAISE EXCEPTION 'El tramo % de la vía % o el tramo % de la vía % no existe.',
        p_tramo_a, p_via_a, p_tramo_b, p_via_b
        USING ERRCODE = 'foreign_key_violation';
END;
$$;

-- Qué hace: Quita la conexión entre dos tramos, sin importar el orden en que se den.
/**
 * @brief Elimina la conexión existente entre dos tramos,
 * independientemente del orden utilizado para registrar
 * sus extremos.
 *
 * @param p_estado_a Estado del primer tramo (VARCHAR).
 * @param p_municipio_a Municipio del primer tramo (VARCHAR).
 * @param p_via_a Denominación de la vía del primer tramo (VARCHAR).
 * @param p_tramo_a Número identificador del primer tramo (INTEGER).
 *
 * @param p_estado_b Estado del segundo tramo (VARCHAR).
 * @param p_municipio_b Municipio del segundo tramo (VARCHAR).
 * @param p_via_b Denominación de la vía del segundo tramo (VARCHAR).
 * @param p_tramo_b Número identificador del segundo tramo (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre Debe existir una conexión entre ambos tramos.
 *
 * @details Elimina las asociaciones correspondientes en conecta
 * considerando las dos orientaciones posibles:
 *
 * - El primer tramo como origen y el segundo como destino.
 * - El segundo tramo como origen y el primero como destino.
 *
 * Utiliza FOUND para comprobar si se eliminó al menos
 * una asociación.
 *
 * La operación modifica únicamente la relación de conexión,
 * conservando los tramos y sus respectivas vías.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, deja de existir la conexión entre ambos tramos.
 *
 * @exception no_data_found (P0002) Si no existe una conexión
 * entre los tramos indicados.
 *
 * @exception check_violation (23514) Si una restricción
 * dependiente impide confirmar la eliminación de la conexión.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-35.3, criterio 2.
 *
 * La eliminación de una conexión puede requerir la revalidación
 * de incidencias que afectan los tramos correspondientes.
 *
 * RR-85 se comprueba mediante las restricciones implementadas
 * en incidencias-gestion. La eliminación puede rechazarse
 * al evaluar dichas restricciones diferidas.
 *
 * @see fn_administrador_actual
 * @see sp_conectar_tramos
 * @see tf_conecta_verificar_incidencias
 */
CREATE PROCEDURE sp_desconectar_tramos(
    p_estado_a VARCHAR, p_municipio_a VARCHAR, p_via_a VARCHAR, p_tramo_a INTEGER,
    p_estado_b VARCHAR, p_municipio_b VARCHAR, p_via_b VARCHAR, p_tramo_b INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();

    -- Elimina la conexión considerando ambas orientaciones de almacenamiento.
    DELETE FROM conecta c
    WHERE (c.estado_origen = p_estado_a AND c.municipio_origen = p_municipio_a
           AND c.via_origen = p_via_a AND c.tramo_origen = p_tramo_a
           AND c.estado_destino = p_estado_b AND c.municipio_destino = p_municipio_b
           AND c.via_destino = p_via_b AND c.tramo_destino = p_tramo_b)
       OR (c.estado_origen = p_estado_b AND c.municipio_origen = p_municipio_b
           AND c.via_origen = p_via_b AND c.tramo_origen = p_tramo_b
           AND c.estado_destino = p_estado_a AND c.municipio_destino = p_municipio_a
           AND c.via_destino = p_via_a AND c.tramo_destino = p_tramo_a);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El tramo % de la vía % no está conectado con el tramo % de la vía %.',
            p_tramo_a, p_via_a, p_tramo_b, p_via_b
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- Qué hace: Borra un tramo si no deja la vía sin tramos y no tiene paradas (RR-29).
/**
 * @brief Elimina un tramo de la infraestructura vial cuando
 * las restricciones relacionales y referenciales lo permiten.
 * @restriction RR-29
 *
 * @param p_nombre_estado Estado al que pertenece el tramo (VARCHAR).
 * @param p_nombre_municipio Municipio del tramo (VARCHAR).
 * @param p_nombre_via Denominación de la vía correspondiente
 * (VARCHAR).
 *
 * @param p_numero_tramo Número identificador del tramo (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El tramo que se desea eliminar debe existir.
 *
 * @details Localiza y elimina el tramo mediante los cuatro
 * componentes de su clave natural.
 *
 * Las acciones referenciales ON DELETE CASCADE permiten
 * eliminar las conexiones dependientes del tramo.
 *
 * Las restricciones ON DELETE RESTRICT impiden eliminar
 * el tramo cuando posee referencias que deben conservarse,
 * como las asociaciones con paradas, incidencias o hitos.
 *
 * Captura las violaciones de integridad referencial y recupera
 * el nombre de la restricción mediante GET STACKED DIAGNOSTICS.
 *
 * Traduce los conflictos de eliminación según la restricción:
 *
 * - fk_esta_en_tramo: Existen paradas asociadas.
 * - fk_afecta_tramo_tramo: Existen incidencias asociadas.
 * - fk_se_ubica_en_tramo: Existen hitos asociados.
 *
 * Para otras restricciones utiliza un mensaje genérico
 * de registros asociados.
 *
 * Conserva el código SQLSTATE y el nombre de la restricción
 * que produjo el rechazo.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, el tramo y sus conexiones eliminables
 * dejan de existir.
 *
 * @exception no_data_found (P0002) Si el tramo indicado no existe.
 *
 * @exception foreign_key_violation (23503) Si una referencia
 * impide eliminar el tramo.
 *
 * @exception restrict_violation (23001) Si se incumple una
 * restricción referencial de tipo RESTRICT.
 *
 * @exception check_violation (23514) Si la eliminación deja
 * una vía existente sin tramos o incumple alguna otra
 * restricción relacional diferida.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un administrador válido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-35.4.
 *
 * RR-29 se comprueba mediante un constraint trigger diferido.
 * Por tanto, eliminar el último tramo de una vía puede completar
 * la sentencia DELETE, pero la transacción no podrá confirmarse
 * mientras dicha vía continúe existiendo sin tramos.
 *
 * La eliminación no renumera los tramos restantes de la vía.
 *
 * @see fn_administrador_actual
 * @see tf_via_con_tramo
 * @see tg_tramo_via_con_tramo
 * @see sp_eliminar_via
 */
CREATE PROCEDURE sp_eliminar_tramo(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR, p_numero_tramo INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();

    -- RR-29: la participación mínima de la vía se revalida de forma diferida.
    DELETE FROM tramo
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via AND numero_tramo = p_numero_tramo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El tramo % de la vía % no existe.', p_numero_tramo, p_nombre_via
            USING ERRCODE = 'no_data_found';
    END IF;

-- Identifica las referencias que impiden eliminar el tramo.
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'El tramo % de la vía % no se elimina porque tiene %.', p_numero_tramo, p_nombre_via,
        CASE v_clave
            WHEN 'fk_esta_en_tramo' THEN 'paradas'
            WHEN 'fk_afecta_tramo_tramo' THEN 'incidencias'
            WHEN 'fk_se_ubica_en_tramo' THEN 'hitos'
            ELSE 'registros asociados'
        END
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;