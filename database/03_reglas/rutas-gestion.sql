-- ============================================================
/**
 * @file database/03_reglas/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Gestiona las rutas fijas y dinámicas, sus especializaciones,
 * creadores y secuencias de hitos y paradas.
 * @spec SDD-MR-04
 *
 * @views
 * 1. v_secuencia_elemento
 * 2. v_ruta_conteo_hitos
 * 3. v_ruta_conteo_paradas
 * 4. v_ruta_conteo_recorridos
 * 5. v_ruta_guias
 * 6. v_ruta_evaluacion
 * 7. v_ruta_categorias
 * 8. v_ruta_paso
 * 9. v_ruta_pasos
 *
 * @functions
 * 1. fn_verificar_tipo_ruta
 * 2. fn_verificar_creador_ruta
 * 3. fn_verificar_secuencia_ruta
 * 4. tf_ruta_turistica_tipo
 * 5. tf_ruta_dinamica_creador
 * 6. tf_ruta_turistica_secuencia
 * 7. tf_ruta_fija_datos
 * 8. fn_secuencia_ruta
 * 9. fn_historial_ruta
 * 10. fn_consultar_rutas_fijas
 * 11. fn_elementos_ruta_fija
 * 12. fn_consultar_ruta_fija
 * 13. fn_listar_rutas
 * 14. fn_categorias_explorar
 * 15. fn_territorios_explorar
 * 16. fn_detalle_ruta
 * 17. fn_consultar_mis_rutas
 * 18. fn_hitos_ruta_dinamica
 * 19. fn_consultar_mi_ruta
 * 20. fn_ruta_visible
 *
 * @procedures
 * 1. sp_guardar_secuencia_ruta
 * 2. sp_guardar_ruta_turistica
 * 3. sp_registrar_ruta_fija
 * 4. sp_modificar_ruta_fija
 * 5. sp_eliminar_ruta_fija
 * 6. sp_registrar_ruta_dinamica
 * 7. sp_modificar_ruta_dinamica
 * 8. sp_eliminar_ruta_dinamica
 *
 * @triggers
 * 1. tg_ruta_turistica_tipo
 * 2. tg_ruta_fija_tipo
 * 3. tg_ruta_dinamica_tipo
 * 4. tg_ruta_dinamica_creador
 * 5. tg_crea_creador
 * 6. tg_ruta_turistica_secuencia
 * 7. tg_conforma_secuencia
 * 8. tg_usa_secuencia
 * 9. tg_ruta_fija_datos
 * 10. tg_ruta_turistica_datos
 *
 * @pre Las relaciones y restricciones de las fases 01 y 02 deben existir. Las
 * rutinas auxiliares de otras capacidades deben estar disponibles cuando se
 * invoquen.
 *
 * @note Implementa HU-17, HU-25 y HU-03. Las RR-34, RR-35, RR-36 y RR-108 a
 * RR-111 se comprueban mediante restricciones diferidas porque la ruta, su
 * tipo y sus asociaciones se construyen conjuntamente; RR-111 debe esperar
 * también las cascadas de renombrado territorial. RR-107 se comprueba
 * mediante triggers AFTER no diferidos.
 *
 * @security Las operaciones administrativas resuelven al administrador; las
 * del visitante comprueban su identidad, pertenencia o visibilidad según el
 * contrato. Los auxiliares y vistas no sustituyen esas comprobaciones.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 *
 * @details Prioriza los objetos del esquema rutasvzla y los esquemas
 * indicados en la sentencia. Las rutinas que fijan su propio search_path
 * utilizan esa configuración durante su ejecución.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- Qué hace: Revisa que la ruta sea fija o dinámica, nunca las dos ni ninguna (RR-35).
/**
 * @brief Comprueba la especialización exclusiva de una ruta turística.
 *
 * @restriction RR-35
 *
 * @param p_estado Estado de la ruta solicitada
 * (ruta_turistica.nombre_estado%TYPE).
 *
 * @param p_municipio Municipio de la ruta solicitada
 * (ruta_turistica.nombre_municipio%TYPE).
 *
 * @param p_ruta Nombre de la ruta turística
 * (ruta_turistica.nombre_ruta%TYPE).
 *
 * @return VOID. Finaliza sin devolver un valor si se cumple la condición.
 *
 * @details Si la ruta general ya no existe, termina sin exigir una
 * especialización. Consulta ruta_fija y ruta_dinamica mediante EXISTS y
 * conserva ambos resultados booleanos. La igualdad entre ambos indicadores
 * identifica los dos casos inválidos: ninguna especialización o las dos
 * simultáneamente.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 *
 * @exception check_violation RR-35: la ruta % (%, %) debe ser fija o
 * dinámica, exactamente una de las dos.
 */
CREATE FUNCTION fn_verificar_tipo_ruta(
    p_estado ruta_turistica.nombre_estado%TYPE,
    p_municipio ruta_turistica.nombre_municipio%TYPE,
    p_ruta ruta_turistica.nombre_ruta%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_es_fija boolean;
    v_es_dinamica boolean;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ruta_turistica
                   WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                     AND nombre_ruta = p_ruta) THEN
        RETURN;
    END IF;
    v_es_fija := EXISTS (SELECT 1 FROM ruta_fija
                         WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                           AND nombre_ruta = p_ruta);
    v_es_dinamica := EXISTS (SELECT 1 FROM ruta_dinamica
                             WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                               AND nombre_ruta = p_ruta);
    IF v_es_fija = v_es_dinamica THEN
        RAISE EXCEPTION 'RR-35: la ruta % (%, %) debe ser fija o dinámica, exactamente una de las dos.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que la ruta dinámica tenga el visitante que la creó (RR-36).
/**
 * @brief Comprueba que una ruta dinámica tenga un visitante creador.
 *
 * @restriction RR-36
 *
 * @param p_estado Estado de la ruta solicitada
 * (ruta_turistica.nombre_estado%TYPE).
 *
 * @param p_municipio Municipio de la ruta solicitada
 * (ruta_turistica.nombre_municipio%TYPE).
 *
 * @param p_ruta Nombre de la ruta turística
 * (ruta_turistica.nombre_ruta%TYPE).
 *
 * @return VOID. No devuelve datos.
 *
 * @details Verifica la existencia de la especialización dinámica y,
 * únicamente para ella, busca su asociación en crea mediante la clave natural
 * completa. Si existe la ruta dinámica pero no su creador, rechaza la
 * operación. La unicidad de la asociación depende de las restricciones
 * declarativas.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 *
 * @exception check_violation RR-36: la ruta dinámica % (%, %) debe tener el
 * visitante que la creó.
 */
CREATE FUNCTION fn_verificar_creador_ruta(
    p_estado ruta_turistica.nombre_estado%TYPE,
    p_municipio ruta_turistica.nombre_municipio%TYPE,
    p_ruta ruta_turistica.nombre_ruta%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM ruta_dinamica
               WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                 AND nombre_ruta = p_ruta)
       AND NOT EXISTS (SELECT 1 FROM crea
                       WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                         AND nombre_ruta = p_ruta) THEN
        RAISE EXCEPTION 'RR-36: la ruta dinámica % (%, %) debe tener el visitante que la creó.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa la secuencia: dos hitos mínimo, orden 1, 2, 3 sin huecos, paradas entre hitos y origen en su municipio (RR-34, RR-108 a RR-111).
/**
 * @brief Valida la composición y continuidad de la secuencia de hitos y
 * paradas.
 *
 * @restriction RR-34, RR-108, RR-109, RR-110, RR-111
 *
 * @param p_estado Estado de la ruta solicitada
 * (ruta_turistica.nombre_estado%TYPE).
 *
 * @param p_municipio Municipio de la ruta solicitada
 * (ruta_turistica.nombre_municipio%TYPE).
 *
 * @param p_ruta Nombre de la ruta turística
 * (ruta_turistica.nombre_ruta%TYPE).
 *
 * @return VOID. No devuelve datos; señala la violación mediante una
 * excepción.
 *
 * @details Si la ruta ya no existe, termina sin comprobar sus asociaciones.
 * Primero cuenta los hitos y obtiene sus órdenes mínimo y máximo. Exige al
 * menos dos hitos (RR-34).
 *
 * Utiliza INTERSECT entre conforma y usa para detectar órdenes compartidos
 * (RR-108); las restricciones de unicidad de cada tabla impiden duplicados
 * internos. Comprueba que el primer hito ocupe la posición 1 y compara el
 * máximo orden de ambas relaciones con la cantidad total de elementos. Bajo
 * la condición de órdenes positivos y únicos, la igualdad garantiza ausencia
 * de huecos (RR-109).
 *
 * Comprueba que ninguna parada quede fuera del intervalo delimitado por el
 * primer y el último hito (RR-110). Finalmente verifica que el hito de orden
 * 1 pertenezca al mismo estado y municipio de la ruta (RR-111).
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 *
 * @exception check_violation RR-34: la ruta % (%, %) debe tener al menos dos
 * hitos: el de origen y el de destino.; RR-108: en la ruta % (%, %) dos
 * elementos tienen el mismo número de orden.; RR-109: la secuencia de la ruta
 * % (%, %) debe empezar en 1 con un hito.; RR-109: la secuencia de la ruta %
 * (%, %) no puede dejar huecos.; entre otras condiciones.
 */
CREATE FUNCTION fn_verificar_secuencia_ruta(
    p_estado ruta_turistica.nombre_estado%TYPE,
    p_municipio ruta_turistica.nombre_municipio%TYPE,
    p_ruta ruta_turistica.nombre_ruta%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_elementos integer;
    v_ultimo integer;
    v_primer_hito integer;
    v_ultimo_hito integer;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ruta_turistica
                   WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
                     AND nombre_ruta = p_ruta) THEN
        RETURN;
    END IF;

    SELECT count(*), min(orden), max(orden) INTO v_elementos, v_primer_hito, v_ultimo_hito
    FROM conforma
    WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;

    -- RR-34
    IF v_elementos < 2 THEN
        RAISE EXCEPTION 'RR-34: la ruta % (%, %) debe tener al menos dos hitos: el de origen y el de destino.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-108: ningún número de orden se repite entre hitos y paradas. Dentro de cada
    -- tabla lo garantizan además uq_conforma_orden y uq_usa_orden.
    -- Entre las dos tablas basta ver si algún orden está en ambas (INTERSECT).
    IF EXISTS (SELECT orden FROM conforma
               WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta
               INTERSECT
               SELECT orden FROM usa
               WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta) THEN
        RAISE EXCEPTION 'RR-108: en la ruta % (%, %) dos elementos tienen el mismo número de orden.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-109: empieza en 1 con un hito y no deja huecos. Como los órdenes son
    -- distintos y positivos (RR-108), no hay huecos si el mayor es igual a la cantidad.
    IF v_primer_hito <> 1 THEN
        RAISE EXCEPTION 'RR-109: la secuencia de la ruta % (%, %) debe empezar en 1 con un hito.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
    SELECT v_elementos + count(*), greatest(v_ultimo_hito, max(orden)) INTO v_elementos, v_ultimo
    FROM usa
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta;
    IF v_ultimo <> v_elementos THEN
        RAISE EXCEPTION 'RR-109: la secuencia de la ruta % (%, %) no puede dejar huecos.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-110: toda parada tiene un hito antes y otro después.
    IF EXISTS (SELECT 1 FROM usa
               WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta
                 AND (orden < v_primer_hito OR orden > v_ultimo_hito)) THEN
        RAISE EXCEPTION 'RR-110: en la ruta % (%, %) cada parada debe tener un hito antes y otro después.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-111: el hito de orden 1, que es el origen, está en el municipio de la ruta.
    IF EXISTS (SELECT 1 FROM conforma
               WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta
                 AND orden = 1
                 AND (estado_hito <> estado_ruta OR municipio_hito <> municipio_ruta)) THEN
        RAISE EXCEPTION 'RR-111: el origen de la ruta % (%, %) debe estar en su municipio.',
            p_ruta, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que la ruta sea fija o dinámica, exactamente una (RR-35).
/**
 * @brief Delega la comprobación de la especialización exclusiva de las rutas
 * afectadas.
 *
 * @return TRIGGER. Retorna NULL porque se utiliza en disparadores AFTER.
 *
 * @details Convierte OLD y NEW en JSONB según TG_OP: examina OLD salvo en
 * INSERT y NEW salvo en DELETE. TG_ARGV contiene los nombres de las tres
 * columnas de la clave natural, permitiendo compartir la función entre
 * relaciones con nombres distintos. Invoca fn_verificar_tipo_ruta para cada
 * clave afectada; una actualización puede mover una asociación entre dos
 * rutas.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @see fn_verificar_tipo_ruta
 */
CREATE FUNCTION tf_ruta_turistica_tipo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_fila jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_fila := to_jsonb(OLD);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_tipo_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_fila := to_jsonb(NEW);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_tipo_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Revisa que la ruta dinámica no quede sin creador (RR-36).
/**
 * @brief Delega la comprobación de la existencia del creador de las rutas
 * afectadas.
 *
 * @return TRIGGER. Retorna NULL porque se utiliza en disparadores AFTER.
 *
 * @details Convierte OLD y NEW en JSONB según TG_OP: examina OLD salvo en
 * INSERT y NEW salvo en DELETE. TG_ARGV contiene los nombres de las tres
 * columnas de la clave natural, permitiendo compartir la función entre
 * relaciones con nombres distintos. Invoca fn_verificar_creador_ruta para
 * cada clave afectada; una actualización puede mover una asociación entre dos
 * rutas.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @see fn_verificar_creador_ruta
 */
CREATE FUNCTION tf_ruta_dinamica_creador() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_fila jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_fila := to_jsonb(OLD);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_creador_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_fila := to_jsonb(NEW);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_creador_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Revisa que la secuencia de la ruta siga siendo válida (RR-34, RR-108 a RR-111).
/**
 * @brief Delega la comprobación de la integridad de la secuencia de las rutas
 * afectadas.
 *
 * @return TRIGGER. Retorna NULL porque se utiliza en disparadores AFTER.
 *
 * @details Convierte OLD y NEW en JSONB según TG_OP: examina OLD salvo en
 * INSERT y NEW salvo en DELETE. TG_ARGV contiene los nombres de las tres
 * columnas de la clave natural, permitiendo compartir la función entre
 * relaciones con nombres distintos. Invoca fn_verificar_secuencia_ruta para
 * cada clave afectada; una actualización puede mover una asociación entre dos
 * rutas.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @see fn_verificar_secuencia_ruta
 */
CREATE FUNCTION tf_ruta_turistica_secuencia() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_fila jsonb;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        v_fila := to_jsonb(OLD);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_secuencia_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    IF TG_OP <> 'DELETE' THEN
        v_fila := to_jsonb(NEW);
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_secuencia_ruta(v_fila ->> TG_ARGV[0], v_fila ->> TG_ARGV[1], v_fila ->> TG_ARGV[2]);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en ruta_turistica: revisa que la ruta sea fija o dinámica, exactamente una (RR-35); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_turistica.
 *
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_turistica_tipo al producirse INSERT OR UPDATE OF
 * nombre_estado, nombre_municipio, nombre_ruta en ruta_turistica. Al ser un
 * trigger de restricción inicialmente diferido, comprueba el estado al
 * confirmar la transacción, salvo que SET CONSTRAINTS adelante la
 * comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_ruta_turistica_tipo
 */
CREATE CONSTRAINT TRIGGER tg_ruta_turistica_tipo
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON ruta_turistica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_tipo('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Al insertar, modificar o borrar en ruta_fija: revisa que la ruta sea fija o dinámica, exactamente una (RR-35); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_fija.
 *
 * @event INSERT OR UPDATE OR DELETE
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_turistica_tipo al producirse INSERT OR UPDATE OR
 * DELETE en ruta_fija. Al ser un trigger de restricción inicialmente
 * diferido, comprueba el estado al confirmar la transacción, salvo que SET
 * CONSTRAINTS adelante la comprobación. Esto permite cambios intermedios
 * coordinados.
 *
 * @see tf_ruta_turistica_tipo
 */
CREATE CONSTRAINT TRIGGER tg_ruta_fija_tipo
    AFTER INSERT OR UPDATE OR DELETE ON ruta_fija
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_tipo('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Al insertar, modificar o borrar en ruta_dinamica: revisa que la ruta sea fija o dinámica, exactamente una (RR-35); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_dinamica.
 *
 * @event INSERT OR UPDATE OR DELETE
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_turistica_tipo al producirse INSERT OR UPDATE OR
 * DELETE en ruta_dinamica. Al ser un trigger de restricción inicialmente
 * diferido, comprueba el estado al confirmar la transacción, salvo que SET
 * CONSTRAINTS adelante la comprobación. Esto permite cambios intermedios
 * coordinados.
 *
 * @see tf_ruta_turistica_tipo
 */
CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_tipo
    AFTER INSERT OR UPDATE OR DELETE ON ruta_dinamica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_tipo('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Al insertar o modificar en ruta_dinamica: revisa que la ruta dinámica no quede sin creador (RR-36); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_dinamica.
 *
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_dinamica_creador al producirse INSERT OR UPDATE OF
 * nombre_estado, nombre_municipio, nombre_ruta en ruta_dinamica. Al ser un
 * trigger de restricción inicialmente diferido, comprueba el estado al
 * confirmar la transacción, salvo que SET CONSTRAINTS adelante la
 * comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_ruta_dinamica_creador
 */
CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_creador
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON ruta_dinamica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_dinamica_creador('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Al borrar o modificar en crea: revisa que la ruta dinámica no quede sin creador (RR-36); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en crea.
 *
 * @event DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_dinamica_creador al producirse DELETE OR UPDATE OF
 * nombre_estado, nombre_municipio, nombre_ruta en crea. Al ser un trigger de
 * restricción inicialmente diferido, comprueba el estado al confirmar la
 * transacción, salvo que SET CONSTRAINTS adelante la comprobación. Esto
 * permite cambios intermedios coordinados.
 *
 * @see tf_ruta_dinamica_creador
 */
CREATE CONSTRAINT TRIGGER tg_crea_creador
    AFTER DELETE OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON crea
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_dinamica_creador('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Al insertar o modificar en ruta_turistica: revisa que la secuencia de la ruta siga siendo válida (RR-34, RR-108 a RR-111); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_turistica.
 *
 * @event INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_turistica_secuencia al producirse INSERT OR UPDATE
 * OF nombre_estado, nombre_municipio, nombre_ruta en ruta_turistica. Al ser
 * un trigger de restricción inicialmente diferido, comprueba el estado al
 * confirmar la transacción, salvo que SET CONSTRAINTS adelante la
 * comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_ruta_turistica_secuencia
 */
CREATE CONSTRAINT TRIGGER tg_ruta_turistica_secuencia
    AFTER INSERT OR UPDATE OF nombre_estado, nombre_municipio, nombre_ruta ON ruta_turistica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_secuencia('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Al insertar, modificar o borrar en conforma: revisa que la secuencia de la ruta siga siendo válida (RR-34, RR-108 a RR-111); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en conforma.
 *
 * @event INSERT OR UPDATE OR DELETE
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_turistica_secuencia al producirse INSERT OR UPDATE
 * OR DELETE en conforma. Al ser un trigger de restricción inicialmente
 * diferido, comprueba el estado al confirmar la transacción, salvo que SET
 * CONSTRAINTS adelante la comprobación. Esto permite cambios intermedios
 * coordinados.
 *
 * @see tf_ruta_turistica_secuencia
 */
CREATE CONSTRAINT TRIGGER tg_conforma_secuencia
    AFTER INSERT OR UPDATE OR DELETE ON conforma
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_secuencia('estado_ruta', 'municipio_ruta', 'nombre_ruta');

-- Qué hace: Al insertar, modificar o borrar en usa: revisa que la secuencia de la ruta siga siendo válida (RR-34, RR-108 a RR-111); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en usa.
 *
 * @event INSERT OR UPDATE OR DELETE
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_turistica_secuencia al producirse INSERT OR UPDATE
 * OR DELETE en usa. Al ser un trigger de restricción inicialmente diferido,
 * comprueba el estado al confirmar la transacción, salvo que SET CONSTRAINTS
 * adelante la comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_ruta_turistica_secuencia
 */
CREATE CONSTRAINT TRIGGER tg_usa_secuencia
    AFTER INSERT OR UPDATE OR DELETE ON usa
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_turistica_secuencia('nombre_estado', 'nombre_municipio', 'nombre_ruta');

-- Qué hace: Revisa que la ruta fija tenga duración, mejor horario y dificultad (RR-107).
/**
 * @brief Comprueba que las rutas fijas tengan sus datos obligatorios.
 *
 * @restriction RR-107
 *
 * @return TRIGGER. Retorna NULL tras la comprobación.
 *
 * @details Une ruta_turistica y ruta_fija por su clave natural y consulta la
 * fila identificada por NEW. Si existe la especialización fija y cualquiera
 * de duración estimada, mejor horario de inicio o nivel de dificultad es
 * NULL, rechaza el cambio (RR-107).
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @exception check_violation RR-107: la ruta fija % (%, %) debe tener
 * duración estimada, mejor horario de inicio y nivel de dificultad.
 */
CREATE FUNCTION tf_ruta_fija_datos() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1
               FROM ruta_turistica r
               JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado
                               AND f.nombre_municipio = r.nombre_municipio
                               AND f.nombre_ruta = r.nombre_ruta
               WHERE r.nombre_estado = NEW.nombre_estado AND r.nombre_municipio = NEW.nombre_municipio
                 AND r.nombre_ruta = NEW.nombre_ruta
                 AND (r.duracion_estimada IS NULL OR r.mejor_horario_inicio IS NULL
                      OR r.nivel_dificultad IS NULL)) THEN
        RAISE EXCEPTION 'RR-107: la ruta fija % (%, %) debe tener duración estimada, mejor horario de inicio y nivel de dificultad.',
            NEW.nombre_ruta, NEW.nombre_municipio, NEW.nombre_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en ruta_fija: revisa que la ruta fija tenga duración, mejor horario y dificultad (RR-107).
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_fija.
 *
 * @event INSERT OR UPDATE
 *
 * @timing AFTER
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_fija_datos al producirse INSERT OR UPDATE en
 * ruta_fija. Se ejecuta después de la operación indicada, por cada fila
 * afectada; no espera hasta el cierre de la transacción.
 *
 * @see tf_ruta_fija_datos
 */
CREATE TRIGGER tg_ruta_fija_datos
    AFTER INSERT OR UPDATE ON ruta_fija
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_fija_datos();

-- Qué hace: Al modificar en ruta_turistica: revisa que la ruta fija tenga duración, mejor horario y dificultad (RR-107).
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en ruta_turistica.
 *
 * @event UPDATE OF duracion_estimada, mejor_horario_inicio, nivel_dificultad
 *
 * @timing AFTER
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_ruta_fija_datos al producirse UPDATE OF
 * duracion_estimada, mejor_horario_inicio, nivel_dificultad en
 * ruta_turistica. Se ejecuta después de la operación indicada, por cada fila
 * afectada; no espera hasta el cierre de la transacción.
 *
 * @see tf_ruta_fija_datos
 */
CREATE TRIGGER tg_ruta_turistica_datos
    AFTER UPDATE OF duracion_estimada, mejor_horario_inicio, nivel_dificultad ON ruta_turistica
    FOR EACH ROW EXECUTE FUNCTION tf_ruta_fija_datos();

-- Qué hace: Borra y vuelve a escribir la secuencia completa de hitos y paradas de una ruta.
/**
 * @brief Reemplaza la secuencia completa de una ruta con los elementos
 * recibidos.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @param p_secuencia Arreglo ordenado de objetos de hitos y, cuando se
 * admiten, paradas (JSONB).
 *
 * @param p_admite_paradas Indica si se aceptan elementos de tipo parada
 * además de hitos (BOOLEAN).
 *
 * @details Exige un arreglo JSONB y elimina las asociaciones anteriores en
 * conforma y usa. Recorre jsonb_array_elements WITH ORDINALITY, utilizando la
 * posición de cada objeto como orden común de la secuencia. Un hito aporta
 * estado, municipio, parroquia y nombre; una parada aporta codigo y solo se
 * admite cuando p_admite_paradas es verdadero.
 *
 * Al finalizar invoca fn_verificar_secuencia_ruta para informar errores en la
 * misma llamada; los triggers diferidos vuelven a comprobar el estado final.
 * Captura violaciones de FK y unicidad y reformula el mensaje utilizando
 * CONSTRAINT_NAME y SQLSTATE, sin suprimir el error.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 *
 * @exception invalid_parameter_value La secuencia de la ruta % debe ser una
 * lista de elementos.; El elemento % de la secuencia debe ser %.
 *
 * @transaction Participa en la transacción del invocador. El reemplazo y las
 * verificaciones forman parte de la misma operación.
 *
 * @see fn_verificar_secuencia_ruta
 */
CREATE PROCEDURE sp_guardar_secuencia_ruta(
    p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, p_secuencia JSONB, p_admite_paradas BOOLEAN)
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_elemento JSONB;
    v_orden BIGINT;
    v_clave TEXT;
BEGIN
    IF p_secuencia IS NULL OR jsonb_typeof(p_secuencia) <> 'array' THEN
        RAISE EXCEPTION 'La secuencia de la ruta % debe ser una lista de elementos.', p_ruta
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    DELETE FROM conforma
    WHERE estado_ruta = p_estado AND municipio_ruta = p_municipio AND nombre_ruta = p_ruta;
    DELETE FROM usa
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta;

    FOR v_elemento, v_orden IN
        SELECT e.value, e.ordinality FROM jsonb_array_elements(p_secuencia) WITH ORDINALITY e LOOP
        IF v_elemento ->> 'tipo' = 'hito' THEN
            INSERT INTO conforma (estado_ruta, municipio_ruta, nombre_ruta,
                                  estado_hito, municipio_hito, parroquia_hito, nombre_hito, orden)
            VALUES (p_estado, p_municipio, p_ruta, v_elemento ->> 'estado', v_elemento ->> 'municipio',
                    v_elemento ->> 'parroquia', v_elemento ->> 'nombre', v_orden);
        ELSIF v_elemento ->> 'tipo' = 'parada' AND p_admite_paradas THEN
            INSERT INTO usa (codigo_terminal, nombre_estado, nombre_municipio, nombre_ruta, orden)
            VALUES (v_elemento ->> 'codigo', p_estado, p_municipio, p_ruta, v_orden);
        ELSE
            RAISE EXCEPTION 'El elemento % de la secuencia debe ser %.', v_orden,
                CASE WHEN p_admite_paradas THEN 'un hito o una parada' ELSE 'un hito' END
                USING ERRCODE = 'invalid_parameter_value';
        END IF;
    END LOOP;

    -- Las reglas de la secuencia se verifican de nuevo al confirmar; revisarlas aquí
    -- devuelve el error en la misma llamada.
    PERFORM fn_verificar_secuencia_ruta(p_estado, p_municipio, p_ruta);
EXCEPTION
    WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'El elemento % de la secuencia no existe: revise %.', v_orden,
            CASE v_clave WHEN 'fk_conforma_hito' THEN 'el hito' ELSE 'la parada' END
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'El elemento % de la secuencia ya está en la ruta: un hito o una parada no se repite.', v_orden
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

/**
 * @brief Unifica hitos y paradas de cada ruta como elementos JSONB.
 *
 * @details Proyecta conforma y usa mediante UNION ALL en un formato común:
 * clave de ruta, orden y objeto elemento. Los hitos incluyen su clave
 * territorial; las paradas incluyen código de terminal, nombre y modalidad
 * obtenidos de parada_transporte. El orden se conserva como atributo, no como
 * orden físico de la vista.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_secuencia_elemento AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta, c.orden,
       jsonb_build_object('orden', c.orden, 'tipo', 'hito', 'estado', c.estado_hito,
                          'municipio', c.municipio_hito, 'parroquia', c.parroquia_hito,
                          'nombre', c.nombre_hito) AS elemento
FROM conforma c
UNION ALL
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta, u.orden,
       jsonb_build_object('orden', u.orden, 'tipo', 'parada', 'codigo', u.codigo_terminal,
                          'nombre', p.nombre_parada, 'modalidad', p.modalidad)
FROM usa u
JOIN parada_transporte p ON p.codigo_terminal = u.codigo_terminal;

/**
 * @brief Cuenta los hitos asociados a cada ruta.
 *
 * @details Agrupa conforma por los tres componentes de la clave natural y
 * convierte count(*) a INTEGER. Solo aparecen grupos con asociaciones
 * existentes; las consultas consumidoras utilizan LEFT JOIN y COALESCE para
 * representar la ausencia como cero.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_conteo_hitos AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta, count(*)::INTEGER AS hitos
FROM conforma c
GROUP BY c.estado_ruta, c.municipio_ruta, c.nombre_ruta;

/**
 * @brief Cuenta los paradas asociados a cada ruta.
 *
 * @details Agrupa usa por los tres componentes de la clave natural y
 * convierte count(*) a INTEGER. Solo aparecen grupos con asociaciones
 * existentes; las consultas consumidoras utilizan LEFT JOIN y COALESCE para
 * representar la ausencia como cero.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_conteo_paradas AS
SELECT u.nombre_estado, u.nombre_municipio, u.nombre_ruta, count(*)::INTEGER AS paradas
FROM usa u
GROUP BY u.nombre_estado, u.nombre_municipio, u.nombre_ruta;

/**
 * @brief Cuenta los recorridos asociados a cada ruta.
 *
 * @details Agrupa sobre por los tres componentes de la clave natural y
 * convierte count(*) a INTEGER. Solo aparecen grupos con asociaciones
 * existentes; las consultas consumidoras utilizan LEFT JOIN y COALESCE para
 * representar la ausencia como cero.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_conteo_recorridos AS
SELECT s.nombre_estado, s.nombre_municipio, s.nombre_ruta, count(*)::INTEGER AS recorridos
FROM sobre s
GROUP BY s.nombre_estado, s.nombre_municipio, s.nombre_ruta;

/**
 * @brief Agrupa los guías adscritos a cada ruta.
 *
 * @details Une sirve con guia utilizando RTN y código de licencia. Por cada
 * ruta calcula el número de guías, un arreglo de RTN ordenado y un arreglo
 * JSONB de objetos con rtn, codigo_licencia y acreditacion. El JSON se ordena
 * por RTN y licencia.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_guias AS
SELECT s.nombre_estado, s.nombre_municipio, s.nombre_ruta, count(*)::INTEGER AS guias,
       array_agg(s.rtn ORDER BY s.rtn) AS rtn_guias,
       jsonb_agg(jsonb_build_object('rtn', g.rtn, 'codigo_licencia', g.codigo_licencia,
                                    'acreditacion', g.acreditacion)
                 ORDER BY g.rtn, g.codigo_licencia) AS datos_guias
FROM sirve s
JOIN guia g ON g.rtn = s.rtn AND g.codigo_licencia = s.codigo_licencia
GROUP BY s.nombre_estado, s.nombre_municipio, s.nombre_ruta;

/**
 * @brief Resume las valoraciones registradas de cada ruta.
 *
 * @details Une evalua_ruta con evaluacion_experiencia por codigo_resena.
 * Agrupa por clave natural de ruta y calcula el número de evaluaciones y la
 * media aritmética de calificacion redondeada a un decimal. No asigna una
 * calificación artificial a rutas sin evaluaciones.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_evaluacion AS
SELECT o.nombre_estado, o.nombre_municipio, o.nombre_ruta, count(*)::INTEGER AS evaluaciones,
       round(avg(e.calificacion), 1) AS calificacion_promedio
FROM evalua_ruta o
JOIN evaluacion_experiencia e ON e.codigo_resena = o.codigo_resena
GROUP BY o.nombre_estado, o.nombre_municipio, o.nombre_ruta;

/**
 * @brief Agrupa las categorías de los hitos de cada ruta.
 *
 * @details Une conforma con clasifica mediante la clave completa del hito.
 * Utiliza array_agg(DISTINCT ... ORDER BY ...) para producir una lista de
 * denominaciones únicas y ordenadas por ruta.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_categorias AS
SELECT c.estado_ruta, c.municipio_ruta, c.nombre_ruta,
       array_agg(DISTINCT k.denominacion ORDER BY k.denominacion) AS categorias
FROM conforma c
JOIN clasifica k ON k.nombre_estado = c.estado_hito AND k.nombre_municipio = c.municipio_hito
                AND k.nombre_parroquia = c.parroquia_hito AND k.nombre_hito = c.nombre_hito
GROUP BY c.estado_ruta, c.municipio_ruta, c.nombre_ruta;

/**
 * @brief Construye el detalle de cada punto y su distancia respecto del
 * anterior.
 *
 * @details Parte de v_punto_ruta_acumulado y recupera mediante LEFT JOIN la
 * identidad territorial del hito o la modalidad de la parada, según el tipo.
 * Resta la distancia acumulada del punto anterior obtenida con lag(),
 * particionando por ruta y ordenando por la secuencia. Redondea la
 * diferencia; el primer punto no tiene predecesor y su distancia es NULL. La
 * distancia es geométrica, no una medición sobre la red vial.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_paso AS
SELECT pr.estado_ruta, pr.municipio_ruta, pr.nombre_ruta, pr.orden, pr.tipo, pr.nombre, pt.modalidad,
       pr.latitud, pr.longitud, c.estado_hito, c.municipio_hito, c.parroquia_hito,
       round(pr.acumulado_m - lag(pr.acumulado_m) OVER (PARTITION BY pr.estado_ruta, pr.municipio_ruta,
                                                                    pr.nombre_ruta
                                                       ORDER BY pr.orden)) AS distancia_m
FROM v_punto_ruta_acumulado pr
LEFT JOIN conforma c ON pr.tipo = 'hito' AND c.estado_ruta = pr.estado_ruta
                    AND c.municipio_ruta = pr.municipio_ruta AND c.nombre_ruta = pr.nombre_ruta
                    AND c.orden = pr.orden
LEFT JOIN usa u ON pr.tipo = 'parada' AND u.nombre_estado = pr.estado_ruta
               AND u.nombre_municipio = pr.municipio_ruta AND u.nombre_ruta = pr.nombre_ruta
               AND u.orden = pr.orden
LEFT JOIN parada_transporte pt ON pt.codigo_terminal = u.codigo_terminal;

/**
 * @brief Agrupa los puntos detallados de cada ruta en un arreglo JSONB.
 *
 * @details Agrupa v_ruta_paso por clave natural y construye objetos con
 * orden, tipo, nombre, modalidad, estado, municipio, parroquia, latitud,
 * longitud y distancia_m. Convierte las coordenadas a DOUBLE PRECISION y
 * ordena los objetos según la secuencia.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_ruta_pasos AS
SELECT x.estado_ruta, x.municipio_ruta, x.nombre_ruta,
       jsonb_agg(jsonb_build_object(
           'orden', x.orden, 'tipo', x.tipo, 'nombre', x.nombre, 'modalidad', x.modalidad,
           'estado', x.estado_hito, 'municipio', x.municipio_hito, 'parroquia', x.parroquia_hito,
           'latitud', x.latitud::DOUBLE PRECISION, 'longitud', x.longitud::DOUBLE PRECISION,
           'distancia_m', x.distancia_m) ORDER BY x.orden) AS pasos
FROM v_ruta_paso x
GROUP BY x.estado_ruta, x.municipio_ruta, x.nombre_ruta;

-- Qué hace: Devuelve la secuencia de una ruta en orden, como JSON.
/**
 * @brief Recupera la secuencia de una ruta como arreglo JSONB ordenado.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @return JSONB. Arreglo de objetos de hitos y paradas; [] cuando no existen
 * elementos.
 *
 * @details Filtra v_secuencia_elemento por la clave natural y agrega elemento
 * mediante jsonb_agg ORDER BY orden. COALESCE sustituye la ausencia de
 * asociaciones por un arreglo vacío. Se declara STABLE y no realiza
 * escrituras.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 */
CREATE FUNCTION fn_secuencia_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR) RETURNS JSONB
LANGUAGE sql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
    SELECT COALESCE(jsonb_agg(s.elemento ORDER BY s.orden), '[]'::jsonb)
    FROM v_secuencia_elemento s
    WHERE s.estado_ruta = p_estado AND s.municipio_ruta = p_municipio AND s.nombre_ruta = p_ruta
$$;

-- Qué hace: Traduce la FK que impide borrar una ruta a un texto («recorridos», «evaluaciones»...).
/**
 * @brief Traduce el nombre de una restricción referencial a una categoría de
 * historial.
 *
 * @param p_clave Nombre de la restricción referencial que impide eliminar la
 * ruta (TEXT).
 *
 * @return TEXT. Etiqueta de historial utilizada para construir mensajes de
 * eliminación.
 *
 * @details Utiliza CASE para identificar la FK de recorridos, o prefijos de
 * FK de experiencias, contrataciones y evaluaciones. Para otras restricciones
 * devuelve una descripción genérica. Se declara IMMUTABLE porque el resultado
 * depende únicamente del argumento.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 */
CREATE FUNCTION fn_historial_ruta(p_clave TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_clave = 'fk_sobre_ruta_turistica' THEN 'recorridos'
        WHEN p_clave LIKE 'fk_transcurre%' THEN 'experiencias'
        WHEN p_clave LIKE 'fk_contrata_ruta%' THEN 'contrataciones de guía'
        WHEN p_clave LIKE 'fk_evalua_ruta%' THEN 'evaluaciones'
        ELSE 'registros asociados'
    END
$$;

-- Qué hace: Crea o edita los datos generales de una ruta con mensajes claros si la clave choca.
/**
 * @brief Inserta o actualiza los datos generales de una ruta turística.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística anterior; NULL solicita un alta
 * (VARCHAR).
 *
 * @param p_nuevo_estado Nuevo estado de origen de la ruta (VARCHAR).
 *
 * @param p_nuevo_municipio Nuevo municipio de origen de la ruta (VARCHAR).
 *
 * @param p_nuevo_nombre Nuevo nombre de la ruta turística (VARCHAR).
 *
 * @param p_duracion Duración estimada de la ruta (INTEGER).
 *
 * @param p_horario Mejor hora de inicio de la ruta (TIME).
 *
 * @param p_dificultad Nivel de dificultad de la ruta (VARCHAR).
 *
 * @details Si p_nombre es NULL, inserta la nueva clave natural y los
 * atributos generales. En caso contrario actualiza la fila de la clave
 * anterior con los valores nuevos; las FK ON UPDATE CASCADE correspondientes
 * propagan el cambio. No comprueba por sí misma la propiedad de la ruta ni
 * que UPDATE afecte una fila.
 *
 * Captura unique_violation y foreign_key_violation, identifica la restricción
 * y emite mensajes específicos para la PK de ruta o la FK de municipio,
 * conservando SQLSTATE y CONSTRAINT. Los errores restantes se relanzan.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 */
CREATE PROCEDURE sp_guardar_ruta_turistica(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR)
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    IF p_nombre IS NULL THEN
        INSERT INTO ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta, duracion_estimada,
                                    mejor_horario_inicio, nivel_dificultad)
        VALUES (p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, p_duracion, p_horario, p_dificultad);
    ELSE
        -- Cambiar la clave arrastra secuencia, subclase, creador y guías (ON UPDATE CASCADE).
        UPDATE ruta_turistica
        SET nombre_estado = p_nuevo_estado, nombre_municipio = p_nuevo_municipio, nombre_ruta = p_nuevo_nombre,
            duracion_estimada = p_duracion, mejor_horario_inicio = p_horario, nivel_dificultad = p_dificultad
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_nombre;
    END IF;
EXCEPTION WHEN unique_violation OR foreign_key_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    IF v_clave = 'pk_ruta_turistica' THEN
        RAISE EXCEPTION 'Ya existe una ruta llamada % en %, %.', p_nuevo_nombre, p_nuevo_municipio, p_nuevo_estado
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    ELSIF v_clave = 'fk_ruta_turistica_municipio' THEN
        RAISE EXCEPTION 'El municipio % no existe en el estado %.', p_nuevo_municipio, p_nuevo_estado
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END IF;
    RAISE;
END;
$$;

-- Qué hace: Registra una ruta fija con su secuencia (administrador, RR-107).
/**
 * @brief Registra una ruta fija y su secuencia bajo identidad administrativa.
 *
 * @restriction RR-107
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @param p_duracion Duración estimada de la ruta (INTEGER).
 *
 * @param p_horario Mejor hora de inicio de la ruta (TIME).
 *
 * @param p_dificultad Nivel de dificultad de la ruta (VARCHAR).
 *
 * @param p_secuencia Arreglo ordenado de objetos de hitos y, cuando se
 * admiten, paradas (JSONB).
 *
 * @details Valida al administrador, llama al auxiliar de escritura con clave
 * anterior nula, inserta la especialización ruta_fija y guarda la secuencia
 * admitiendo paradas. RR-107 exige los datos generales de una ruta fija; las
 * reglas diferidas comprueban el estado final. Implementa HU-17.1.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @see fn_administrador_actual
 * @see sp_guardar_ruta_turistica
 * @see sp_guardar_secuencia_ruta
 */
CREATE PROCEDURE sp_registrar_ruta_fija(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR, p_duracion INTEGER, p_horario TIME,
    p_dificultad VARCHAR, p_secuencia JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    CALL sp_guardar_ruta_turistica(NULL, NULL, NULL, p_estado, p_municipio, p_nombre,
                                   p_duracion, p_horario, p_dificultad);
    -- RR-107 se verifica al insertar la ruta fija.
    INSERT INTO ruta_fija (nombre_estado, nombre_municipio, nombre_ruta) VALUES (p_estado, p_municipio, p_nombre);
    CALL sp_guardar_secuencia_ruta(p_estado, p_municipio, p_nombre, p_secuencia, true);
END;
$$;

-- Qué hace: Lista las rutas fijas con cuántos hitos, paradas y guías tienen (V17).
/**
 * @brief Lista las rutas fijas junto con sus indicadores de composición.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_ruta: Nombre de la ruta (VARCHAR).
 * - duracion_estimada: Duración estimada registrada (INTEGER).
 * - mejor_horario_inicio: Hora de inicio recomendada (TIME).
 * - nivel_dificultad: Nivel de dificultad registrado (VARCHAR).
 * - hitos: Cantidad de hitos (INTEGER).
 * - paradas: Cantidad de paradas (INTEGER).
 * - guias: Cantidad de guías adscritos (INTEGER).
 *
 * @details Valida al administrador y une ruta_turistica con ruta_fija.
 * Integra mediante LEFT JOIN los conteos de hitos, paradas y guías y utiliza
 * COALESCE para devolver cero si falta un grupo. Ordena por estado, municipio
 * y nombre. Implementa HU-17.2.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_rutas_fijas()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, duracion_estimada INTEGER,
               mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos INTEGER, paradas INTEGER, guias INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT r.nombre_estado, r.nombre_municipio, r.nombre_ruta, r.duracion_estimada,
               r.mejor_horario_inicio, r.nivel_dificultad,
               COALESCE(h.hitos, 0), COALESCE(u.paradas, 0), COALESCE(g.guias, 0)
        FROM ruta_turistica r
        JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                        AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_conteo_hitos h ON h.estado_ruta = r.nombre_estado AND h.municipio_ruta = r.nombre_municipio
                                       AND h.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_conteo_paradas u ON u.nombre_estado = r.nombre_estado
                                         AND u.nombre_municipio = r.nombre_municipio
                                         AND u.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_guias g ON g.nombre_estado = r.nombre_estado AND g.nombre_municipio = r.nombre_municipio
                                AND g.nombre_ruta = r.nombre_ruta
        ORDER BY r.nombre_estado, r.nombre_municipio, r.nombre_ruta;
END;
$$;

-- Qué hace: Lista los hitos y paradas que se pueden poner en una ruta fija.
/**
 * @brief Lista hitos y paradas disponibles para construir una ruta fija.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - tipo: Tipo de elemento (TEXT).
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_parroquia: Parroquia del hito (VARCHAR).
 * - nombre: Denominación del elemento (VARCHAR).
 * - codigo_terminal: Código de la parada (VARCHAR).
 * - modalidad: Modalidad de transporte (VARCHAR).
 *
 * @details Valida al administrador. Integra el catálogo de hitos y el de
 * paradas mediante UNION ALL; los atributos que no corresponden a cada tipo
 * se representan mediante NULL tipado. Recupera el territorio del tramo de la
 * parada mediante LEFT JOIN con esta_en. Ordena por tipo, estado, municipio y
 * nombre. Sirve a V17.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_elementos_ruta_fija()
RETURNS TABLE (tipo TEXT, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR,
               nombre VARCHAR, codigo_terminal VARCHAR, modalidad VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT 'hito'::TEXT, h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito,
               NULL::VARCHAR, NULL::VARCHAR
        FROM hito h
        UNION ALL
        SELECT 'parada'::TEXT, e.nombre_estado, e.nombre_municipio, NULL::VARCHAR, p.nombre_parada,
               p.codigo_terminal, p.modalidad
        FROM parada_transporte p
        LEFT JOIN esta_en e ON e.codigo_terminal = p.codigo_terminal
        ORDER BY 1, 2, 3, 5;
END;
$$;

-- Qué hace: Devuelve una ruta fija con su secuencia y sus guías para editarla.
/**
 * @brief Consulta los datos, secuencia y guías de una ruta fija.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - duracion_estimada: Duración estimada registrada (INTEGER).
 * - mejor_horario_inicio: Hora de inicio recomendada (TIME).
 * - nivel_dificultad: Nivel de dificultad registrado (VARCHAR).
 * - secuencia: Arreglo JSONB ordenado de elementos (JSONB).
 * - guias: Guías adscritos en arreglo JSONB (JSONB).
 *
 * @details Valida al administrador y limita la consulta a la especialización
 * fija identificada por la clave recibida. Recupera la secuencia mediante
 * fn_secuencia_ruta y los datos de guías mediante v_ruta_guias, utilizando []
 * cuando no hay guías. Si RETURN QUERY no produce filas, informa
 * inexistencia. Implementa HU-17.2.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception no_data_found La ruta fija % no existe en %, %.
 *
 * @see fn_administrador_actual
 * @see fn_secuencia_ruta
 */
CREATE FUNCTION fn_consultar_ruta_fija(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
RETURNS TABLE (duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR,
               secuencia JSONB, guias JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               fn_secuencia_ruta(r.nombre_estado, r.nombre_municipio, r.nombre_ruta),
               COALESCE(g.datos_guias, '[]'::jsonb)
        FROM ruta_turistica r
        JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                        AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_guias g ON g.nombre_estado = r.nombre_estado AND g.nombre_municipio = r.nombre_municipio
                                AND g.nombre_ruta = r.nombre_ruta
        WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_nombre;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- Qué hace: Edita los datos y la secuencia de una ruta fija.
/**
 * @brief Modifica los datos y la secuencia de una ruta fija existente.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @param p_nuevo_estado Nuevo estado de origen de la ruta (VARCHAR).
 *
 * @param p_nuevo_municipio Nuevo municipio de origen de la ruta (VARCHAR).
 *
 * @param p_nuevo_nombre Nuevo nombre de la ruta turística (VARCHAR).
 *
 * @param p_duracion Duración estimada de la ruta (INTEGER).
 *
 * @param p_horario Mejor hora de inicio de la ruta (TIME).
 *
 * @param p_dificultad Nivel de dificultad de la ruta (VARCHAR).
 *
 * @param p_secuencia Arreglo ordenado de objetos de hitos y, cuando se
 * admiten, paradas (JSONB).
 *
 * @details Valida al administrador y comprueba la existencia del tipo fijo
 * antes de modificar. Delega la actualización de los datos generales al
 * auxiliar de escritura y la reconstrucción de la secuencia al auxiliar
 * correspondiente. Las restricciones declarativas y triggers validan las
 * nuevas asociaciones. Implementa HU-17.3.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found La ruta fija % no existe en %, %.
 *
 * @see fn_administrador_actual
 * @see sp_guardar_ruta_turistica
 * @see sp_guardar_secuencia_ruta
 * @see fn_verificar_secuencia_ruta
 */
CREATE PROCEDURE sp_modificar_ruta_fija(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR, p_secuencia JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Bloquear la ruta fija: otra modificación de la misma ruta espera a esta.
    PERFORM 1 FROM ruta_fija
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_nombre
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    CALL sp_guardar_ruta_turistica(p_estado, p_municipio, p_nombre, p_nuevo_estado, p_nuevo_municipio,
                                   p_nuevo_nombre, p_duracion, p_horario, p_dificultad);
    IF p_secuencia IS NOT NULL THEN
        CALL sp_guardar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, p_secuencia, true);
    ELSE
        PERFORM fn_verificar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre);
    END IF;
END;
$$;

-- Qué hace: Borra una ruta fija si no tiene recorridos, contrataciones ni evaluaciones.
/**
 * @brief Elimina una ruta fija cuando sus referencias lo permiten.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @details Valida al administrador. El DELETE sobre ruta_turistica incorpora
 * EXISTS sobre ruta_fija, de modo que el tipo se comprueba en la propia
 * sentencia. Si no afecta filas informa inexistencia. Captura violaciones de
 * FK o RESTRICT y utiliza fn_historial_ruta para explicar por qué se conserva
 * el historial. Implementa HU-17.4.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found La ruta fija % no existe en %, %.
 *
 * @see fn_administrador_actual
 * @see fn_historial_ruta
 */
CREATE PROCEDURE sp_eliminar_ruta_fija(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Que sea fija se comprueba en la misma sentencia que borra.
    DELETE FROM ruta_turistica r
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_nombre
      AND EXISTS (SELECT 1 FROM ruta_fija f
                  WHERE f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                    AND f.nombre_ruta = r.nombre_ruta);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'La ruta % no se elimina porque tiene %: se conserva su historial.',
        p_nombre, fn_historial_ruta(v_clave)
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- Qué hace: Busca rutas fijas y dinámicas públicas por categoría de hito y territorio (V02).
/**
 * @brief Busca rutas públicas o fijas por categoría de hito y territorio.
 *
 * @param p_denominacion Denominación de la categoría de hito seleccionada
 * (VARCHAR).
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada; NULL incluye todos los
 * municipios del estado (VARCHAR DEFAULT NULL).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_ruta: Nombre de la ruta (VARCHAR).
 * - tipo_ruta: Tipo de ruta: fija o dinámica (TEXT).
 * - duracion_estimada: Duración estimada registrada (INTEGER).
 * - mejor_horario_inicio: Hora de inicio recomendada (TIME).
 * - nivel_dificultad: Nivel de dificultad registrado (VARCHAR).
 * - origen: Nombre del hito de origen (VARCHAR).
 * - hitos_categoria: Cantidad de hitos de la categoría solicitada (INTEGER).
 * - total_hitos: Cantidad de hitos de la secuencia actual (INTEGER).
 * - calificacion_promedio: Calificación promedio; NULL si no hay valoraciones (NUMERIC).
 * - evaluaciones: Cantidad de evaluaciones (INTEGER).
 * - creador: Nombre completo del creador, cuando corresponde (TEXT).
 *
 * @details Valida al visitante. Une cada ruta con todos sus hitos y utiliza
 * LEFT JOIN con clasifica restringida a la categoría solicitada. Agrupa por
 * ruta: count(k.denominacion) cuenta coincidencias, count(*) cuenta hitos y
 * array_agg ordenado permite obtener el hito de origen. HAVING exige al menos
 * una coincidencia.
 *
 * Filtra por estado y, opcionalmente, municipio; incluye rutas fijas y
 * dinámicas públicas, no privadas. Incorpora datos de creador y valoración
 * mediante uniones auxiliares. Devuelve una lista vacía cuando no hay
 * coincidencias. Implementa HU-03.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_listar_rutas(p_denominacion VARCHAR, p_estado VARCHAR, p_municipio VARCHAR DEFAULT NULL)
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, tipo_ruta TEXT,
               duracion_estimada INTEGER, mejor_horario_inicio TIME, nivel_dificultad VARCHAR,
               origen VARCHAR, hitos_categoria INTEGER, total_hitos INTEGER,
               calificacion_promedio NUMERIC, evaluaciones INTEGER, creador TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_visitante_actual();
    -- Cada ruta con todos sus hitos (conforma) y, con LEFT JOIN, la clasificación de cada
    -- hito en la categoría elegida. Al agrupar por ruta: el origen es el hito de menor
    -- orden, count(k.denominacion) cuenta los de la categoría y el HAVING deja solo las
    -- rutas con al menos uno (criterio 2).
    RETURN QUERY
        SELECT r.nombre_estado, r.nombre_municipio, r.nombre_ruta,
               CASE WHEN f.nombre_ruta IS NOT NULL THEN 'fija' ELSE 'dinámica' END,
               r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               (array_agg(c.nombre_hito ORDER BY c.orden))[1],
               count(k.denominacion)::INTEGER, count(*)::INTEGER,
               ev.calificacion_promedio, COALESCE(ev.evaluaciones, 0),
               CASE WHEN v.cedula_pasaporte IS NOT NULL THEN v.nombres || ' ' || v.apellidos END
        FROM ruta_turistica r
        JOIN conforma c ON c.estado_ruta = r.nombre_estado AND c.municipio_ruta = r.nombre_municipio
                       AND c.nombre_ruta = r.nombre_ruta
        LEFT JOIN clasifica k ON k.nombre_estado = c.estado_hito AND k.nombre_municipio = c.municipio_hito
                             AND k.nombre_parroquia = c.parroquia_hito AND k.nombre_hito = c.nombre_hito
                             AND k.denominacion = p_denominacion
        LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                             AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN ruta_dinamica d ON d.nombre_estado = r.nombre_estado AND d.nombre_municipio = r.nombre_municipio
                                 AND d.nombre_ruta = r.nombre_ruta
        LEFT JOIN crea cr ON cr.nombre_estado = r.nombre_estado AND cr.nombre_municipio = r.nombre_municipio
                         AND cr.nombre_ruta = r.nombre_ruta
        LEFT JOIN visitante v ON v.cedula_pasaporte = cr.cedula_pasaporte
        LEFT JOIN v_ruta_evaluacion ev ON ev.nombre_estado = r.nombre_estado
                                      AND ev.nombre_municipio = r.nombre_municipio
                                      AND ev.nombre_ruta = r.nombre_ruta
        WHERE r.nombre_estado = p_estado AND (p_municipio IS NULL OR r.nombre_municipio = p_municipio)
          AND (f.nombre_ruta IS NOT NULL OR d.visibilidad = 'pública')
        GROUP BY r.nombre_estado, r.nombre_municipio, r.nombre_ruta, f.nombre_ruta, r.duracion_estimada,
                 r.mejor_horario_inicio, r.nivel_dificultad, ev.calificacion_promedio, ev.evaluaciones,
                 v.cedula_pasaporte, v.nombres, v.apellidos
        HAVING count(k.denominacion) > 0
        ORDER BY r.nombre_ruta, r.nombre_municipio;
END;
$$;

-- Qué hace: Lista las categorías para el filtro de Explorar rutas.
/**
 * @brief Recupera las categorías disponibles para explorar rutas.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - denominacion: Denominación de la categoría (VARCHAR).
 *
 * @details Comprueba la identidad del visitante y devuelve únicamente las
 * denominaciones de categoria, ordenadas por nombre. Proporciona las opciones
 * del filtro de HU-03, sin conceder acceso administrativo al catálogo.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_categorias_explorar()
RETURNS TABLE (denominacion VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY SELECT k.denominacion FROM categoria k ORDER BY k.denominacion;
END;
$$;

-- Qué hace: Lista estados y municipios para el filtro de Explorar rutas.
/**
 * @brief Recupera los estados y municipios disponibles para explorar rutas.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 *
 * @details Valida al visitante y proyecta las claves territoriales de
 * municipio ordenadas por estado y municipio. Proporciona las opciones de
 * filtro de HU-03.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_territorios_explorar()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY SELECT m.nombre_estado, m.nombre_municipio FROM municipio m
                 ORDER BY m.nombre_estado, m.nombre_municipio;
END;
$$;

-- Qué hace: Devuelve la cabecera y la secuencia de una ruta visible para el visitante (V04).
/**
 * @brief Consulta la cabecera y los puntos de una ruta visible para el
 * visitante.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - tipo_ruta: Tipo de ruta: fija o dinámica (TEXT).
 * - duracion_estimada: Duración estimada registrada (INTEGER).
 * - mejor_horario_inicio: Hora de inicio recomendada (TIME).
 * - nivel_dificultad: Nivel de dificultad registrado (VARCHAR).
 * - categorias: Arreglo de categorías de hitos (VARCHAR[]).
 * - calificacion_promedio: Calificación promedio; NULL si no hay valoraciones (NUMERIC).
 * - evaluaciones: Cantidad de evaluaciones (INTEGER).
 * - guias: Guías adscritos en arreglo de RTN (VARCHAR[]).
 * - pasos: Arreglo JSONB de puntos ordenados (JSONB).
 *
 * @details Resuelve al visitante y llama a fn_ruta_visible antes de recuperar
 * datos. Une la ruta con sus categorías, evaluaciones, guías y puntos
 * agrupados. Utiliza LEFT JOIN y COALESCE para representar listas vacías y
 * conteos sin asociaciones; conserva NULL para una calificación inexistente.
 * La respuesta sirve a V04 e incluye distancias geométricas entre puntos y
 * claves de hitos para su ficha.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 */
CREATE FUNCTION fn_detalle_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (tipo_ruta TEXT, duracion_estimada INTEGER, mejor_horario_inicio TIME,
               nivel_dificultad VARCHAR, categorias VARCHAR[], calificacion_promedio NUMERIC,
               evaluaciones INTEGER, guias VARCHAR[], pasos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor y que pueda consultar la ruta.
    v_visitante := fn_visitante_actual();
    PERFORM fn_ruta_visible(p_estado, p_municipio, p_ruta, v_visitante, NULL, NULL);
    RETURN QUERY
        SELECT CASE WHEN f.nombre_ruta IS NOT NULL THEN 'fija' ELSE 'dinámica' END,
               r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               COALESCE(k.categorias, '{}'), ev.calificacion_promedio, COALESCE(ev.evaluaciones, 0),
               COALESCE(g.rtn_guias, '{}'), COALESCE(x.pasos, '[]'::jsonb)
        FROM ruta_turistica r
        LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                             AND f.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_categorias k ON k.estado_ruta = r.nombre_estado AND k.municipio_ruta = r.nombre_municipio
                                     AND k.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_evaluacion ev ON ev.nombre_estado = r.nombre_estado
                                      AND ev.nombre_municipio = r.nombre_municipio
                                      AND ev.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_guias g ON g.nombre_estado = r.nombre_estado AND g.nombre_municipio = r.nombre_municipio
                                AND g.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_pasos x ON x.estado_ruta = r.nombre_estado AND x.municipio_ruta = r.nombre_municipio
                                AND x.nombre_ruta = r.nombre_ruta
        WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_ruta;
END;
$$;

-- Qué hace: Crea una ruta dinámica del visitante de la sesión (HU-25).
/**
 * @brief Registra una ruta dinámica a nombre del visitante autenticado.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @param p_visibilidad Visibilidad solicitada de la ruta dinámica (VARCHAR).
 *
 * @param p_preferencia Preferencia de transporte de la ruta dinámica
 * (VARCHAR).
 *
 * @param p_duracion Duración estimada de la ruta (INTEGER).
 *
 * @param p_horario Mejor hora de inicio de la ruta (TIME).
 *
 * @param p_dificultad Nivel de dificultad de la ruta (VARCHAR).
 *
 * @param p_hitos Arreglo JSONB ordenado de objetos de hitos (JSONB).
 *
 * @details Resuelve la identidad con fn_visitante_actual, crea la ruta
 * general mediante el auxiliar, inserta la especialización dinámica con
 * visibilidad y preferencia de transporte, registra al creador en crea y
 * guarda los hitos sin admitir paradas. La duración, horario y dificultad
 * pueden quedar sin valor conforme a HU-25.1.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @see fn_visitante_actual
 * @see sp_guardar_ruta_turistica
 * @see sp_guardar_secuencia_ruta
 */
CREATE PROCEDURE sp_registrar_ruta_dinamica(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR, p_visibilidad VARCHAR, p_preferencia VARCHAR,
    p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR, p_hitos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    CALL sp_guardar_ruta_turistica(NULL, NULL, NULL, p_estado, p_municipio, p_nombre,
                                   p_duracion, p_horario, p_dificultad);
    INSERT INTO ruta_dinamica (nombre_estado, nombre_municipio, nombre_ruta, visibilidad, preferencia_transporte)
    VALUES (p_estado, p_municipio, p_nombre, p_visibilidad, p_preferencia);
    INSERT INTO crea (nombre_estado, nombre_municipio, nombre_ruta, cedula_pasaporte)
    VALUES (p_estado, p_municipio, p_nombre, v_visitante);
    CALL sp_guardar_secuencia_ruta(p_estado, p_municipio, p_nombre, p_hitos, false);
END;
$$;

-- Qué hace: Lista las rutas dinámicas del visitante de la sesión (V07).
/**
 * @brief Lista exclusivamente las rutas dinámicas del visitante actual.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_ruta: Nombre de la ruta (VARCHAR).
 * - visibilidad: Visibilidad de la ruta dinámica (VARCHAR).
 * - preferencia_transporte: Preferencia de transporte registrada (VARCHAR).
 * - duracion_estimada: Duración estimada registrada (INTEGER).
 * - mejor_horario_inicio: Hora de inicio recomendada (TIME).
 * - nivel_dificultad: Nivel de dificultad registrado (VARCHAR).
 * - hitos: Cantidad de hitos (INTEGER).
 * - recorridos: Cantidad de recorridos asociados (INTEGER).
 *
 * @details Resuelve al visitante y utiliza crea como relación de pertenencia,
 * unida a ruta_dinamica y ruta_turistica. Incluye rutas públicas y privadas
 * propias. Agrega mediante LEFT JOIN el conteo de hitos y de recorridos
 * asociados; este último apoya la interfaz de eliminación de V07, sin
 * sustituir las FK. Implementa HU-25.2.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_consultar_mis_rutas()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR, visibilidad VARCHAR,
               preferencia_transporte VARCHAR, duracion_estimada INTEGER, mejor_horario_inicio TIME,
               nivel_dificultad VARCHAR, hitos INTEGER, recorridos INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    RETURN QUERY
        SELECT r.nombre_estado, r.nombre_municipio, r.nombre_ruta, d.visibilidad, d.preferencia_transporte,
               r.duracion_estimada, r.mejor_horario_inicio, r.nivel_dificultad,
               -- V07: los recorridos registrados sobre la ruta impiden eliminarla (HU-25.4).
               COALESCE(h.hitos, 0), COALESCE(s.recorridos, 0)
        FROM crea cr
        JOIN ruta_dinamica d ON d.nombre_estado = cr.nombre_estado AND d.nombre_municipio = cr.nombre_municipio
                            AND d.nombre_ruta = cr.nombre_ruta
        JOIN ruta_turistica r ON r.nombre_estado = cr.nombre_estado AND r.nombre_municipio = cr.nombre_municipio
                             AND r.nombre_ruta = cr.nombre_ruta
        LEFT JOIN v_ruta_conteo_hitos h ON h.estado_ruta = r.nombre_estado AND h.municipio_ruta = r.nombre_municipio
                                       AND h.nombre_ruta = r.nombre_ruta
        LEFT JOIN v_ruta_conteo_recorridos s ON s.nombre_estado = r.nombre_estado
                                            AND s.nombre_municipio = r.nombre_municipio
                                            AND s.nombre_ruta = r.nombre_ruta
        WHERE cr.cedula_pasaporte = v_visitante
        ORDER BY r.nombre_ruta, r.nombre_municipio;
END;
$$;

-- Qué hace: Lista los hitos que se pueden agregar a una ruta dinámica.
/**
 * @brief Lista los hitos disponibles para la secuencia de una ruta dinámica.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_parroquia: Parroquia del hito (VARCHAR).
 * - nombre_hito: Nombre del hito (VARCHAR).
 *
 * @details Comprueba la identidad del visitante y proyecta la clave natural
 * de los hitos existentes, ordenados por estado, municipio, nombre del hito y
 * parroquia. No incluye paradas de transporte. Proporciona las opciones de
 * V07.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_hitos_ruta_dinamica()
RETURNS TABLE (nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR, nombre_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
    PERFORM fn_visitante_actual();
    RETURN QUERY
        SELECT h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito
        FROM hito h
        ORDER BY 1, 2, 4, 3;
END;
$$;

-- Qué hace: Devuelve una ruta dinámica propia con sus hitos para editarla.
/**
 * @brief Consulta la configuración y los hitos de una ruta dinámica propia.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - visibilidad: Visibilidad de la ruta dinámica (VARCHAR).
 * - preferencia_transporte: Preferencia de transporte registrada (VARCHAR).
 * - duracion_estimada: Duración estimada registrada (INTEGER).
 * - mejor_horario_inicio: Hora de inicio recomendada (TIME).
 * - nivel_dificultad: Nivel de dificultad registrado (VARCHAR).
 * - hitos: Arreglo JSONB de hitos ordenados (JSONB).
 *
 * @details Resuelve al visitante y une crea con las dos relaciones de ruta,
 * restringiendo la clave y el creador. Recupera visibilidad, preferencia,
 * datos generales y secuencia mediante fn_secuencia_ruta. Una ruta ajena y
 * una inexistente producen el mismo error. Implementa HU-25.2.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception no_data_found No tienes una ruta llamada % en %, %.
 *
 * @see fn_visitante_actual
 * @see fn_secuencia_ruta
 */
CREATE FUNCTION fn_consultar_mi_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
RETURNS TABLE (visibilidad VARCHAR, preferencia_transporte VARCHAR, duracion_estimada INTEGER,
               mejor_horario_inicio TIME, nivel_dificultad VARCHAR, hitos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    RETURN QUERY
        SELECT d.visibilidad, d.preferencia_transporte, r.duracion_estimada, r.mejor_horario_inicio,
               r.nivel_dificultad, fn_secuencia_ruta(r.nombre_estado, r.nombre_municipio, r.nombre_ruta)
        FROM crea cr
        JOIN ruta_dinamica d ON d.nombre_estado = cr.nombre_estado AND d.nombre_municipio = cr.nombre_municipio
                            AND d.nombre_ruta = cr.nombre_ruta
        JOIN ruta_turistica r ON r.nombre_estado = cr.nombre_estado AND r.nombre_municipio = cr.nombre_municipio
                             AND r.nombre_ruta = cr.nombre_ruta
        WHERE cr.nombre_estado = p_estado AND cr.nombre_municipio = p_municipio AND cr.nombre_ruta = p_nombre
          AND cr.cedula_pasaporte = v_visitante;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes una ruta llamada % en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- Qué hace: Edita una ruta dinámica propia.
/**
 * @brief Modifica una ruta dinámica perteneciente al visitante actual.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @param p_nuevo_estado Nuevo estado de origen de la ruta (VARCHAR).
 *
 * @param p_nuevo_municipio Nuevo municipio de origen de la ruta (VARCHAR).
 *
 * @param p_nuevo_nombre Nuevo nombre de la ruta turística (VARCHAR).
 *
 * @param p_visibilidad Visibilidad solicitada de la ruta dinámica (VARCHAR).
 *
 * @param p_preferencia Preferencia de transporte de la ruta dinámica
 * (VARCHAR).
 *
 * @param p_duracion Duración estimada de la ruta (INTEGER).
 *
 * @param p_horario Mejor hora de inicio de la ruta (TIME).
 *
 * @param p_dificultad Nivel de dificultad de la ruta (VARCHAR).
 *
 * @param p_hitos Arreglo JSONB ordenado de objetos de hitos; NULL conserva la
 * secuencia existente (JSONB).
 *
 * @details Resuelve al visitante y bloquea con FOR UPDATE su asociación en
 * crea antes de modificar. Actualiza la clave y datos generales, luego
 * visibilidad y preferencia de la especialización. Si p_hitos no es NULL
 * reemplaza la secuencia sin admitir paradas; en caso contrario conserva las
 * asociaciones y vuelve a verificar su integridad. Implementa HU-25.3.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception no_data_found No tienes una ruta llamada % en %, %.
 *
 * @transaction El bloqueo de la asociación y las escrituras pertenecen a la
 * transacción del invocador.
 *
 * @see fn_visitante_actual
 * @see sp_guardar_ruta_turistica
 * @see sp_guardar_secuencia_ruta
 * @see fn_verificar_secuencia_ruta
 */
CREATE PROCEDURE sp_modificar_ruta_dinamica(
    p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR,
    p_nuevo_estado VARCHAR, p_nuevo_municipio VARCHAR, p_nuevo_nombre VARCHAR,
    p_visibilidad VARCHAR, p_preferencia VARCHAR, p_duracion INTEGER, p_horario TIME, p_dificultad VARCHAR,
    p_hitos JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    PERFORM 1 FROM crea
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_nombre
      AND cedula_pasaporte = v_visitante
    FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes una ruta llamada % en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    CALL sp_guardar_ruta_turistica(p_estado, p_municipio, p_nombre, p_nuevo_estado, p_nuevo_municipio,
                                   p_nuevo_nombre, p_duracion, p_horario, p_dificultad);
    UPDATE ruta_dinamica
    SET visibilidad = p_visibilidad, preferencia_transporte = p_preferencia
    WHERE nombre_estado = p_nuevo_estado AND nombre_municipio = p_nuevo_municipio AND nombre_ruta = p_nuevo_nombre;
    IF p_hitos IS NOT NULL THEN
        CALL sp_guardar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre, p_hitos, false);
    ELSE
        PERFORM fn_verificar_secuencia_ruta(p_nuevo_estado, p_nuevo_municipio, p_nuevo_nombre);
    END IF;
END;
$$;

-- Qué hace: Borra una ruta dinámica propia si no tiene historial.
/**
 * @brief Elimina una ruta propia cuando sus referencias permiten hacerlo.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_nombre Nombre de la ruta turística (VARCHAR).
 *
 * @details Resuelve al visitante y comprueba la pertenencia mediante EXISTS
 * sobre crea dentro del DELETE. No distingue una ruta ajena de una
 * inexistente. Captura violaciones referenciales y utiliza fn_historial_ruta
 * para informar el historial que impide la eliminación. Implementa HU-25.4.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found No tienes una ruta llamada % en %, %.
 *
 * @see fn_visitante_actual
 * @see fn_historial_ruta
 */
CREATE PROCEDURE sp_eliminar_ruta_dinamica(p_estado VARCHAR, p_municipio VARCHAR, p_nombre VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    -- El creador se comprueba en la misma sentencia que borra.
    DELETE FROM ruta_turistica r
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_nombre
      AND EXISTS (SELECT 1 FROM crea cr
                  WHERE cr.nombre_estado = r.nombre_estado AND cr.nombre_municipio = r.nombre_municipio
                    AND cr.nombre_ruta = r.nombre_ruta AND cr.cedula_pasaporte = v_visitante);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes una ruta llamada % en %, %.', p_nombre, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'La ruta % no se elimina porque tiene %: se conserva su historial.',
        p_nombre, fn_historial_ruta(v_clave)
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- Qué hace: Dice si el visitante o guía puede ver la ruta y devuelve su preferencia de transporte.
/**
 * @brief Comprueba la visibilidad de una ruta para un visitante o guía y
 * recupera su preferencia.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @param p_visitante Cédula o pasaporte del visitante resuelto por la rutina
 * invocadora; NULL si no corresponde (VARCHAR).
 *
 * @param p_rtn RTN del guía resuelto por la rutina invocadora; NULL si no
 * corresponde (VARCHAR).
 *
 * @param p_licencia Código de licencia del guía (VARCHAR).
 *
 * @return VARCHAR. Preferencia de transporte de la ruta dinámica, o NULL
 * cuando no existe tal preferencia.
 *
 * @details Busca la ruta por clave natural. Para un visitante admite una ruta
 * fija, dinámica pública o creada por él; para un guía exige adscripción en
 * sirve mediante RTN y licencia. La ausencia de una fila autorizada provoca
 * no_data_found.
 *
 * Una ruta fija puede devolver NULL porque no posee preferencia dinámica;
 * NULL no significa denegación. Se declara STABLE y recibe la identidad desde
 * la rutina que la invoca.
 *
 * @exception no_data_found No hay una ruta llamada % en %, % que puedas
 * consultar.
 *
 * @security Función auxiliar con privilegios del invocador. Los parámetros de
 * identidad deben proceder de una resolución confiable de la cuenta; esta
 * función no autentica por sí misma.
 */
CREATE FUNCTION fn_ruta_visible(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR,
                                p_visitante VARCHAR, p_rtn VARCHAR, p_licencia VARCHAR)
RETURNS VARCHAR
LANGUAGE plpgsql STABLE
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_preferencia ruta_dinamica.preferencia_transporte%TYPE;
BEGIN
    SELECT d.preferencia_transporte INTO v_preferencia
    FROM ruta_turistica r
    LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                         AND f.nombre_ruta = r.nombre_ruta
    LEFT JOIN ruta_dinamica d ON d.nombre_estado = r.nombre_estado AND d.nombre_municipio = r.nombre_municipio
                             AND d.nombre_ruta = r.nombre_ruta
    LEFT JOIN crea c ON c.nombre_estado = r.nombre_estado AND c.nombre_municipio = r.nombre_municipio
                    AND c.nombre_ruta = r.nombre_ruta
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_ruta
      AND ((p_visitante IS NOT NULL
            AND (f.nombre_ruta IS NOT NULL OR d.visibilidad = 'pública' OR c.cedula_pasaporte = p_visitante))
           OR (p_rtn IS NOT NULL
               AND EXISTS (SELECT 1 FROM sirve s
                           WHERE s.rtn = p_rtn AND s.codigo_licencia = p_licencia
                             AND s.nombre_estado = r.nombre_estado AND s.nombre_municipio = r.nombre_municipio
                             AND s.nombre_ruta = r.nombre_ruta)));
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay una ruta llamada % en %, % que puedas consultar.', p_ruta, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    RETURN v_preferencia;
END;
$$;