-- ============================================================
/**
 * @file database/03_reglas/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Reglas y operaciones de movilidad vias y tramos.
 * @note Las restricciones conservan la autoridad del gestor.
 * @spec SDD-MR-03
 */
-- ============================================================

-- 03_reglas/movilidad-vias-y-tramos.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/movilidad-vias-y-tramos/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- RR-29 y RR-30 se verifican al confirmar la transacción (sección 8 de la spec):
-- registrar una vía envía la vía, sus modos y sus tramos juntos, y la vía se
-- inserta antes que ellos. Por eso son triggers de restricción diferidos.
--
-- Cada trigger revisa una sola vía: la de la fila insertada o actualizada en `via`,
-- o la que tenía la fila eliminada o movida en `tramo` o `via_modo`. Si esa vía
-- ya no existe (se eliminó o se renombró), no hay nada que exigir: sus tramos y
-- modos se fueron con ella por las claves foráneas.

-- RR-29
-- ------------------------------------------------------------
/**
 * @brief Comprueba que la vía conserve al menos un tramo.
 * @spec SDD-MR-03
 * @restriction RR-29
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: via, tramo.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-29: la vía % (%, %) debe tener al menos un tramo..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-29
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

-- RR-29: una vía nueva, o renombrada, sin tramos.
/**
 * @brief Ejecuta tf_via_con_tramo ante cambios en via.
 * @spec SDD-MR-03
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_via_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_via_con_tramo
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_tramo();

-- RR-29: el último tramo de una vía, eliminado o pasado a otra vía.
/**
 * @brief Ejecuta tf_via_con_tramo ante cambios en tramo.
 * @spec SDD-MR-03
 * @event DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_via_con_tramo
 */
CREATE CONSTRAINT TRIGGER tg_tramo_via_con_tramo
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON tramo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_tramo();

-- RR-30
-- ------------------------------------------------------------
/**
 * @brief Comprueba que la vía conserve al menos un modo de movilidad.
 * @spec SDD-MR-03
 * @restriction RR-30
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: via, via_modo.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-30: la vía % (%, %) debe tener al menos un modo permitido..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-30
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

-- RR-30: una vía nueva, o renombrada, sin modos.
/**
 * @brief Ejecuta tf_via_con_modo ante cambios en via.
 * @spec SDD-MR-03
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_via_con_modo
 */
CREATE CONSTRAINT TRIGGER tg_via_con_modo
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_modo();

-- RR-30: el último modo de una vía, quitado o pasado a otra vía.
/**
 * @brief Ejecuta tf_via_con_modo ante cambios en via_modo.
 * @spec SDD-MR-03
 * @event DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_via
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_via_con_modo
 */
CREATE CONSTRAINT TRIGGER tg_via_modo_via_con_modo
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_via ON via_modo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_via_con_modo();

-- ==========================================
-- Rutinas de HU-15.1 a HU-15.4 (vías) y HU-35.1 a HU-35.4 (tramos)
-- ==========================================
-- Solo el administrador las ejecuta (04_seguridad/movilidad-vias-y-tramos.sql). Cada
-- una empieza por fn_administrador_actual(), de actores-identidades (Valeria), que
-- rechaza una cuenta que no sea de administrador. Las reglas siguen en las
-- restricciones y los triggers de arriba; las rutinas traducen sus rechazos a
-- mensajes que la interfaz puede mostrar, con el mismo código de error y la misma
-- restricción.

-- ------------------------------------------
-- HU-15.1. La vía se registra con sus modos y sus tramos en la misma operación
-- (sección 8 de la spec): p_tramos_escalinata[i] y p_tramos_desnivel[i] son los datos
-- del tramo i, que se numera i. RR-29 y RR-30 se verifican al confirmar.
-- ------------------------------------------------------------
/**
 * @brief Registra la vía con sus modos y tramos iniciales.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_tipo_via tipo via (VARCHAR).
 * @param p_condicion_terreno condicion terreno (VARCHAR).
 * @param p_estado_via estado via (VARCHAR).
 * @param p_modos modos (VARCHAR[]).
 * @param p_tramos_escalinata tramos escalinata (BOOLEAN[]).
 * @param p_tramos_desnivel tramos desnivel (BOOLEAN[]).
 * @details Orígenes consultados: cardinality, unnest. Escrituras declaradas: INSERT INTO via;
 * INSERT INTO via_modo; INSERT INTO tramo. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception invalid_parameter_value Cada tramo indica si tiene escalinata y si tiene
 * desnivel..
 * @exception unique_violation Ya existe la vía % en %, %..
 * @exception foreign_key_violation El municipio % de % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_tipo_via Valor de tipo via utilizado en la operación.
 * param[in] p_condicion_terreno Valor de condicion terreno utilizado en la operación.
 * param[in] p_estado_via Valor de estado via utilizado en la operación.
 * param[in] p_modos Valor de modos utilizado en la operación.
 * param[in] p_tramos_escalinata Valor de tramos escalinata utilizado en la operación.
 * param[in] p_tramos_desnivel Valor de tramos desnivel utilizado en la operación.
 * throws 22023: parámetro no válido.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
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
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    IF cardinality(p_tramos_escalinata) IS DISTINCT FROM cardinality(p_tramos_desnivel) THEN
        RAISE EXCEPTION 'Cada tramo indica si tiene escalinata y si tiene desnivel.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    BEGIN
        -- Registrar datos o asociaciones en via.
        INSERT INTO via (nombre_estado, nombre_municipio, nombre_via, tipo_via, condicion_terreno, estado_via)
            VALUES (p_nombre_estado, p_nombre_municipio, p_nombre_via, p_tipo_via, p_condicion_terreno, p_estado_via);
    -- HU-15.1, criterio 3.
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe la vía % en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'unique_violation', CONSTRAINT = 'pk_via';
    -- HU-15.1, criterio 2.
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION 'El municipio % de % no existe.', p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'foreign_key_violation', CONSTRAINT = 'fk_via_municipio';
    END;

    -- Registrar datos o asociaciones en via_modo.
    INSERT INTO via_modo (nombre_estado, nombre_municipio, nombre_via, modo)
        SELECT DISTINCT p_nombre_estado, p_nombre_municipio, p_nombre_via, m.modo
        FROM unnest(p_modos) AS m(modo);

    -- Registrar datos o asociaciones en tramo.
    INSERT INTO tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo, tiene_escalinata, tiene_desnivel)
        SELECT p_nombre_estado, p_nombre_municipio, p_nombre_via, t.numero, t.escalinata, t.desnivel
        FROM unnest(p_tramos_escalinata, p_tramos_desnivel) WITH ORDINALITY AS t(escalinata, desnivel, numero);
END;
$$;

-- ------------------------------------------
-- Vistas de apoyo de los listados de vías y tramos: cada lista hija resumida por vía o
-- por tramo, para unirlas con LEFT JOIN en vez de poner una subconsulta en el SELECT.
-- Sin GRANT: solo las leen las funciones SECURITY DEFINER.
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de via modos.
 * @spec SDD-MR-03
 * @details Vista convencional. Orígenes expresos: via_modo. Agrupa filas por clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_via_modos AS
SELECT m.nombre_estado, m.nombre_municipio, m.nombre_via, array_agg(m.modo ORDER BY m.modo) AS modos
FROM via_modo m
GROUP BY m.nombre_estado, m.nombre_municipio, m.nombre_via;

/**
 * @brief Expone la relación auxiliar de via tramos.
 * @spec SDD-MR-03
 * @details Vista convencional. Orígenes expresos: tramo. Agrupa filas por clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_via_tramos AS
SELECT t.nombre_estado, t.nombre_municipio, t.nombre_via, count(*)::INTEGER AS tramos
FROM tramo t
GROUP BY t.nombre_estado, t.nombre_municipio, t.nombre_via;

/**
 * @brief Expone la relación auxiliar de via paradas.
 * @spec SDD-MR-03
 * @details Vista convencional. Orígenes expresos: esta_en. Agrupa filas por clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_via_paradas AS
SELECT e.nombre_estado, e.nombre_municipio, e.nombre_via, count(*)::INTEGER AS paradas
FROM esta_en e
GROUP BY e.nombre_estado, e.nombre_municipio, e.nombre_via;

-- Cada conexión se guarda una vez (origen → destino); la vista la da en los dos
-- sentidos, con UNION ALL, para leer los vecinos de un tramo.
/**
 * @brief Expone la relación auxiliar de tramo vecino.
 * @spec SDD-MR-03
 * @details Vista convencional. Orígenes expresos: conecta.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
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
 * @brief Expone la relación auxiliar de tramo conexiones.
 * @spec SDD-MR-03
 * @details Vista convencional. Orígenes expresos: v_tramo_vecino. Agrupa filas por clave.
 * Construye agregados JSONB.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_tramo_conexiones AS
SELECT o.nombre_estado, o.nombre_municipio, o.nombre_via, o.numero_tramo,
       jsonb_agg(jsonb_build_object('estado', o.estado, 'municipio', o.municipio, 'via', o.via, 'tramo', o.tramo)
                 ORDER BY o.estado, o.municipio, o.via, o.tramo) AS conexiones
FROM v_tramo_vecino o
GROUP BY o.nombre_estado, o.nombre_municipio, o.nombre_via, o.numero_tramo;

-- ------------------------------------------
-- HU-15.2: las vías de un municipio con su estado (criterio 1), su tipo, sus modos y
-- el terreno (criterio 2), y cuántos tramos tienen. Para V16 devuelve además su estado
-- y municipio y cuántas paradas tiene; sin estado ni municipio, lista todas las vías.
-- ------------------------------------------------------------
/**
 * @brief Consultar vias.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @return TABLE (nombre_via VARCHAR, tipo_via VARCHAR, condicion_terreno VARCHAR, estado_via
 * VARCHAR, modos VARCHAR[], tramos INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR,
 * paradas INTEGER). Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: via, v_via_modos, v_via_tramos, v_via_paradas. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Estado de las vías, o NULL para todos.
 * param[in] p_nombre_municipio Municipio de las vías, o NULL para todos.
 * return Resultado de tipo TABLE (nombre_via VARCHAR, tipo_via VARCHAR, condicion_terreno
 * VARCHAR, estado_via VARCHAR, modos VARCHAR[], tramos INTEGER, nombre_estado VARCHAR,
 * nombre_municipio VARCHAR, paradas INTEGER).
 * security Resuelve la identidad mediante fn_administrador_actual.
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
    -- Comprobar la identidad del actor.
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

-- ------------------------------------------
-- HU-15.3: datos, estado y modos (criterios 1 y 3). Cambiar el nombre, el municipio o
-- el estado arrastra sus tramos y modos (ON UPDATE CASCADE); si choca con otra vía, se
-- rechaza (criterio 2). p_modos es la lista completa: los que faltan se quitan.
-- ------------------------------------------------------------
/**
 * @brief Modificar via.
 * @spec SDD-MR-03
 * @restriction RR-30
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_nuevo_estado nuevo estado (VARCHAR).
 * @param p_nuevo_municipio nuevo municipio (VARCHAR).
 * @param p_nuevo_nombre nuevo nombre (VARCHAR).
 * @param p_tipo_via tipo via (VARCHAR).
 * @param p_condicion_terreno condicion terreno (VARCHAR).
 * @param p_estado_via estado via (VARCHAR).
 * @param p_modos modos (VARCHAR[]).
 * @details Orígenes consultados: via_modo, unnest. Escrituras declaradas: UPDATE via; DELETE
 * FROM via_modo; INSERT INTO via_modo. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception unique_violation Ya existe la vía % en %, %..
 * @exception foreign_key_violation El municipio % de % no existe..
 * @exception no_data_found La vía % no existe en %, %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_nuevo_estado Valor de nuevo estado utilizado en la operación.
 * param[in] p_nuevo_municipio Valor de nuevo municipio utilizado en la operación.
 * param[in] p_nuevo_nombre Valor de nuevo nombre utilizado en la operación.
 * param[in] p_tipo_via Valor de tipo via utilizado en la operación.
 * param[in] p_condicion_terreno Valor de condicion terreno utilizado en la operación.
 * param[in] p_estado_via Valor de estado via utilizado en la operación.
 * param[in] p_modos Valor de modos utilizado en la operación.
 * throws P0002: registro inexistente.
 * rr RR-30
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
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
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();

    BEGIN
        -- Actualizar via dentro de la transacción.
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

    -- RR-30 se verifica al confirmar: quitar todos los modos no se confirma.
    -- Retirar de via_modo las asociaciones o registros indicados.
    DELETE FROM via_modo m
    WHERE m.nombre_estado = p_nuevo_estado AND m.nombre_municipio = p_nuevo_municipio
      AND m.nombre_via = p_nuevo_nombre
      AND NOT (m.modo = ANY (coalesce(p_modos, ARRAY[]::VARCHAR[])));
    -- Registrar datos o asociaciones en via_modo.
    INSERT INTO via_modo (nombre_estado, nombre_municipio, nombre_via, modo)
        SELECT DISTINCT p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, m.modo
        FROM unnest(p_modos) AS m(modo)
        ON CONFLICT DO NOTHING;
END;
$$;

-- ------------------------------------------
-- HU-15.4: la vía se elimina con sus tramos, modos y conexiones (criterio 1), salvo
-- que un tramo tenga paradas, incidencias o hitos (criterios 1 y 2): lo rechazan las
-- claves con ON DELETE RESTRICT, y el mensaje dice cuál.
-- ------------------------------------------------------------
/**
 * @brief Eliminar via.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @details Orígenes consultados: via. Escrituras declaradas: DELETE FROM via. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found La vía % no existe en %, %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_eliminar_via(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de via las asociaciones o registros indicados.
    DELETE FROM via
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vía % no existe en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'no_data_found';
    END IF;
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

-- ------------------------------------------
-- HU-35.1, criterios 1 y 2: el tramo se agrega a una vía con el siguiente número
-- (sección 8 de la spec). Bloquear la vía hace que dos registros simultáneos en la
-- misma vía tomen números distintos. Las conexiones se registran con sp_conectar_tramos.
-- ------------------------------------------------------------
/**
 * @brief Agrega un tramo y obtiene su número.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_tiene_escalinata tiene escalinata (BOOLEAN).
 * @param p_tiene_desnivel tiene desnivel (BOOLEAN).
 * @param[out] p_numero_tramo numero tramo (INTEGER).
 * @details Orígenes consultados: via, tramo. Escrituras declaradas: INSERT INTO tramo. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @note Bloqueos de filas: FOR NO KEY UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found La vía % no existe en %, %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_tiene_escalinata Valor de tiene escalinata utilizado en la operación.
 * param[in] p_tiene_desnivel Valor de tiene desnivel utilizado en la operación.
 * param[out] p_numero_tramo Valor generado por el procedimiento.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_registrar_tramo(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR,
    p_tiene_escalinata BOOLEAN, p_tiene_desnivel BOOLEAN, OUT p_numero_tramo INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM via
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via
    FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La vía % no existe en %, %.', p_nombre_via, p_nombre_municipio, p_nombre_estado
            USING ERRCODE = 'no_data_found';
    END IF;

    SELECT coalesce(max(t.numero_tramo), 0) + 1 INTO p_numero_tramo
    FROM tramo t
    WHERE t.nombre_estado = p_nombre_estado AND t.nombre_municipio = p_nombre_municipio
      AND t.nombre_via = p_nombre_via;
    -- Registrar datos o asociaciones en tramo.
    INSERT INTO tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo, tiene_escalinata, tiene_desnivel)
        VALUES (p_nombre_estado, p_nombre_municipio, p_nombre_via, p_numero_tramo, p_tiene_escalinata, p_tiene_desnivel);
END;
$$;

-- ------------------------------------------
-- HU-35.2: los tramos de una vía y, para cada uno, los tramos con que se conecta. Cada
-- conexión se guarda una vez y se lee en los dos sentidos (sección 8 de la spec).
-- ------------------------------------------------------------
/**
 * @brief Consultar tramos.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @return TABLE (numero_tramo INTEGER, tiene_escalinata BOOLEAN, tiene_desnivel BOOLEAN,
 * conexiones JSONB). Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: tramo, v_tramo_conexiones. Delega comprobaciones o cálculos
 * en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * return Resultado de tipo TABLE (numero_tramo INTEGER, tiene_escalinata BOOLEAN,
 * tiene_desnivel BOOLEAN, conexiones JSONB).
 * security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_tramos(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR)
RETURNS TABLE (numero_tramo INTEGER, tiene_escalinata BOOLEAN, tiene_desnivel BOOLEAN, conexiones JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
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

-- ------------------------------------------
-- HU-35.3, criterio 1: si el tramo tiene escalinatas o desniveles.
-- ------------------------------------------------------------
/**
 * @brief Modificar tramo.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_numero_tramo numero tramo (INTEGER).
 * @param p_tiene_escalinata tiene escalinata (BOOLEAN).
 * @param p_tiene_desnivel tiene desnivel (BOOLEAN).
 * @details Escrituras declaradas: UPDATE tramo. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found El tramo % de la vía % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_numero_tramo Valor de numero tramo utilizado en la operación.
 * param[in] p_tiene_escalinata Valor de tiene escalinata utilizado en la operación.
 * param[in] p_tiene_desnivel Valor de tiene desnivel utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE PROCEDURE sp_modificar_tramo(
    p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_via VARCHAR, p_numero_tramo INTEGER,
    p_tiene_escalinata BOOLEAN, p_tiene_desnivel BOOLEAN)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Actualizar tramo dentro de la transacción.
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

-- ------------------------------------------
-- HU-35.1, criterio 3, y HU-35.3, criterio 2: conectar dos tramos, también de vías
-- distintas. Si ya están conectados, en cualquier sentido, no se repite (sección 8 de
-- la spec). RR-103 (no consigo mismo) la cumple ck_conecta_distintos.
-- ------------------------------------------------------------
/**
 * @brief Conectar tramos.
 * @spec SDD-MR-03
 * @param p_estado_a estado a (VARCHAR).
 * @param p_municipio_a municipio a (VARCHAR).
 * @param p_via_a via a (VARCHAR).
 * @param p_tramo_a tramo a (INTEGER).
 * @param p_estado_b estado b (VARCHAR).
 * @param p_municipio_b municipio b (VARCHAR).
 * @param p_via_b via b (VARCHAR).
 * @param p_tramo_b tramo b (INTEGER).
 * @details Orígenes consultados: conecta. Escrituras declaradas: INSERT INTO conecta. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation Un tramo no se conecta consigo mismo..
 * @exception foreign_key_violation El tramo % de la vía % o el tramo % de la vía % no
 * existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_estado_a Valor de estado a utilizado en la operación.
 * param[in] p_municipio_a Valor de municipio a utilizado en la operación.
 * param[in] p_via_a Valor de via a utilizado en la operación.
 * param[in] p_tramo_a Valor de tramo a utilizado en la operación.
 * param[in] p_estado_b Valor de estado b utilizado en la operación.
 * param[in] p_municipio_b Valor de municipio b utilizado en la operación.
 * param[in] p_via_b Valor de via b utilizado en la operación.
 * param[in] p_tramo_b Valor de tramo b utilizado en la operación.
 * throws 23514: incumplimiento de una condición de integridad.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_conectar_tramos(
    p_estado_a VARCHAR, p_municipio_a VARCHAR, p_via_a VARCHAR, p_tramo_a INTEGER,
    p_estado_b VARCHAR, p_municipio_b VARCHAR, p_via_b VARCHAR, p_tramo_b INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    IF EXISTS (SELECT 1 FROM conecta c
               WHERE c.estado_origen = p_estado_b AND c.municipio_origen = p_municipio_b
                 AND c.via_origen = p_via_b AND c.tramo_origen = p_tramo_b
                 AND c.estado_destino = p_estado_a AND c.municipio_destino = p_municipio_a
                 AND c.via_destino = p_via_a AND c.tramo_destino = p_tramo_a) THEN
        RETURN;
    END IF;
    -- Registrar datos o asociaciones en conecta.
    INSERT INTO conecta VALUES (p_estado_a, p_municipio_a, p_via_a, p_tramo_a,
                                p_estado_b, p_municipio_b, p_via_b, p_tramo_b)
        ON CONFLICT DO NOTHING;
EXCEPTION WHEN check_violation THEN
    RAISE EXCEPTION 'Un tramo no se conecta consigo mismo.'
        USING ERRCODE = 'check_violation', CONSTRAINT = 'ck_conecta_distintos';
WHEN foreign_key_violation THEN
    RAISE EXCEPTION 'El tramo % de la vía % o el tramo % de la vía % no existe.',
        p_tramo_a, p_via_a, p_tramo_b, p_via_b
        USING ERRCODE = 'foreign_key_violation';
END;
$$;

-- ------------------------------------------
-- HU-35.3, criterio 2: quitar una conexión, nombrada en cualquier sentido.
-- ------------------------------------------------------------
/**
 * @brief Desconectar tramos.
 * @spec SDD-MR-03
 * @param p_estado_a estado a (VARCHAR).
 * @param p_municipio_a municipio a (VARCHAR).
 * @param p_via_a via a (VARCHAR).
 * @param p_tramo_a tramo a (INTEGER).
 * @param p_estado_b estado b (VARCHAR).
 * @param p_municipio_b municipio b (VARCHAR).
 * @param p_via_b via b (VARCHAR).
 * @param p_tramo_b tramo b (INTEGER).
 * @details Orígenes consultados: conecta. Escrituras declaradas: DELETE FROM conecta. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found El tramo % de la vía % no está conectado con el tramo % de la vía
 * %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_estado_a Valor de estado a utilizado en la operación.
 * param[in] p_municipio_a Valor de municipio a utilizado en la operación.
 * param[in] p_via_a Valor de via a utilizado en la operación.
 * param[in] p_tramo_a Valor de tramo a utilizado en la operación.
 * param[in] p_estado_b Valor de estado b utilizado en la operación.
 * param[in] p_municipio_b Valor de municipio b utilizado en la operación.
 * param[in] p_via_b Valor de via b utilizado en la operación.
 * param[in] p_tramo_b Valor de tramo b utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_desconectar_tramos(
    p_estado_a VARCHAR, p_municipio_a VARCHAR, p_via_a VARCHAR, p_tramo_a INTEGER,
    p_estado_b VARCHAR, p_municipio_b VARCHAR, p_via_b VARCHAR, p_tramo_b INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de conecta las asociaciones o registros indicados.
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

-- ------------------------------------------
-- HU-35.4: el tramo se elimina con sus conexiones (criterio 1), salvo que tenga
-- paradas, incidencias o hitos (criterio 2). RR-29 (el último tramo de la vía) se
-- verifica al confirmar.
-- ------------------------------------------------------------
/**
 * @brief Eliminar tramo.
 * @spec SDD-MR-03
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_via nombre via (VARCHAR).
 * @param p_numero_tramo numero tramo (INTEGER).
 * @details Orígenes consultados: tramo. Escrituras declaradas: DELETE FROM tramo. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found El tramo % de la vía % no existe..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_nombre_estado Valor de nombre estado utilizado en la operación.
 * param[in] p_nombre_municipio Valor de nombre municipio utilizado en la operación.
 * param[in] p_nombre_via Valor de nombre via utilizado en la operación.
 * param[in] p_numero_tramo Valor de numero tramo utilizado en la operación.
 * throws P0002: registro inexistente.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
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
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Retirar de tramo las asociaciones o registros indicados.
    DELETE FROM tramo
    WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio
      AND nombre_via = p_nombre_via AND numero_tramo = p_numero_tramo;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El tramo % de la vía % no existe.', p_numero_tramo, p_nombre_via
            USING ERRCODE = 'no_data_found';
    END IF;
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
