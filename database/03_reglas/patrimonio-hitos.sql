-- ============================================================
/**
 * @file database/03_reglas/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Integridad patrimonial, gestión administrativa de hitos y
 * categorías, y consulta de fichas para visitantes.
 * @spec SDD-TP-06
 *
 * @see specs/territory-heritage/patrimonio-hitos/spec.md
 *
 * @functions
 * 1. fn_verificar_hito
 * 2. tf_hito_verificar_relaciones
 * 3. tf_se_ubica_en_municipio
 * 4. fn_consultar_categorias
 * 5. fn_asociar_hito
 * 6. fn_consultar_hitos
 * 7. fn_detalle_hito
 * 8. fn_consultar_hito
 * 9. fn_ruta_visible
 * 10. fn_ficha_hito
 *
 * @procedures
 * 1. sp_registrar_categoria
 * 2. sp_modificar_categoria
 * 3. sp_eliminar_categoria
 * 4. sp_registrar_hito
 * 5. sp_modificar_hito
 * 6. sp_eliminar_hito
 *
 * @triggers
 * 1. tg_hito_verificar_hito
 * 2. tg_clasifica_verificar_hito
 * 3. tg_registra_verificar_hito
 * 4. tg_abre_verificar_hito
 * 5. tg_se_ubica_en_municipio
 *
 * @pre Las relaciones patrimoniales, territoriales y los catálogos
 * compartidos de movilidad deben existir. Las relaciones de eventos
 * y rutas deben estar disponibles al consultar la ficha del
 * visitante.
 *
 * Las funciones de resolución de identidad administrativa y del
 * visitante deben estar disponibles al ejecutar las operaciones
 * funcionales.
 *
 * @note Implementa HU-10 para la gestión de hitos, HU-11 para la
 * gestión de categorías y HU-01 para la consulta de fichas
 * patrimoniales por visitantes.
 *
 * RR-13, RR-14, RR-75 y RR-77 controlan la participación
 * obligatoria y los horarios de los hitos. RR-79 restringe las
 * asociaciones con tramos al mismo estado y municipio.
 *
 * Los triggers inicialmente diferidos permiten modificar entidades
 * y asociaciones de forma coordinada. Los catálogos de horarios y
 * ubicaciones son compartidos con movilidad y no se eliminan al
 * sustituir las asociaciones de un hito.
 *
 * @security Las operaciones administrativas comprueban la identidad
 * mediante fn_administrador_actual(). La ficha de visitante
 * comprueba la identidad mediante fn_visitante_actual() y restringe
 * las rutas a las visibles para dicha cuenta.
 *
 * Los auxiliares internos no reciben concesiones directas de
 * EXECUTE a los actores. Los privilegios se establecen en la fase
 * 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de
 * construcción.
 *
 * @details Prioriza rutasvzla, seguido de public y extensions para
 * los objetos compartidos y de extensiones.
 *
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y
 * pg_temp.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

-- ============================================================
-- Integridad de hitos y sus relaciones
-- ============================================================

-- Qué hace: Revisa que el hito tenga categoría, ubicación y horario solo si no es de libre acceso (RR-13, RR-14, RR-75, RR-77).
/**
 * @brief Comprueba las participaciones y horarios obligatorios de
 * un hito.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @return VOID; no devuelve datos.
 *
 * @details Recupera libre_acceso de hito mediante su clave natural
 * y adquiere un bloqueo FOR NO KEY UPDATE. Si el hito no existe,
 * termina sin error, lo cual permite procesar eliminaciones o
 * modificaciones de clave.
 *
 * Comprueba las siguientes restricciones:
 *
 * - RR-13: Debe existir al menos una asociación en clasifica.
 * - RR-14: Debe existir una asociación de ubicación en registra.
 * - RR-75: Debe existir un horario en abre si y solo si el hito no
 * es de libre acceso.
 * - RR-77: Los horarios del mismo día no deben solaparse.
 *
 * Para RR-77 realiza una autoasociación de abre por clave del hito
 * y día_semana. Compara cada par de intervalos una sola vez según
 * la ordenación de sus horas.
 *
 * Dos intervalos se solapan cuando a.hora_apertura < b.hora_cierre
 * y b.hora_apertura < a.hora_cierre. Las comparaciones estrictas
 * permiten que un horario comience exactamente cuando termina otro.
 *
 * La función comprueba el estado de las asociaciones en el momento
 * de ejecución. Los triggers diferidos permiten construir un hito y
 * sus relaciones en varias sentencias antes de la comprobación
 * final.
 *
 * @exception 23514 (check_violation): falta categoría o ubicación,
 * el horario contradice el libre acceso o existen horarios
 * solapados.
 *
 * @security Utiliza los privilegios del invocador y fija
 * search_path a rutasvzla, pg_temp. Es un auxiliar interno; no
 * comprueba por sí mismo la identidad de un actor.
 *
 * @transaction FOR NO KEY UPDATE sobre el hito; comprueba el estado
 * de las relaciones en la transacción.
 *
 * @restriction RR-13, RR-14, RR-75, RR-77
 */
CREATE FUNCTION fn_verificar_hito(
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_libre BOOLEAN;
    v_tiene_horario BOOLEAN;
BEGIN
    SELECT libre_acceso INTO v_libre
    FROM hito
    WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
      AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito
    FOR NO KEY UPDATE;
    IF NOT FOUND THEN
        RETURN;
    END IF;

    -- RR-13
    IF NOT EXISTS (SELECT 1 FROM clasifica
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito) THEN
        RAISE EXCEPTION 'RR-13: el hito % debe tener al menos una categoría.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-14
    IF NOT EXISTS (SELECT 1 FROM registra
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito) THEN
        RAISE EXCEPTION 'RR-14: el hito % debe tener su ubicación.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-75
    PERFORM 1 FROM abre
        WHERE nombre_estado = p_estado AND nombre_municipio = p_municipio
          AND nombre_parroquia = p_parroquia AND nombre_hito = p_hito;
    v_tiene_horario := FOUND;
    IF v_tiene_horario = v_libre THEN
        RAISE EXCEPTION 'RR-75: el hito % debe tener horario si y solo si no es de libre acceso.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-77: dos horarios del mismo día se cruzan si sus intervalos se
    -- intersectan; se permite que el primero cierre al abrir el segundo.
    IF EXISTS (
        SELECT 1
        FROM abre a
        JOIN abre b ON (a.nombre_estado, a.nombre_municipio, a.nombre_parroquia, a.nombre_hito, a.dia_semana)
                     = (b.nombre_estado, b.nombre_municipio, b.nombre_parroquia, b.nombre_hito, b.dia_semana)
        WHERE a.nombre_estado = p_estado AND a.nombre_municipio = p_municipio
          AND a.nombre_parroquia = p_parroquia AND a.nombre_hito = p_hito
          AND (a.hora_apertura, a.hora_cierre) < (b.hora_apertura, b.hora_cierre)
          AND a.hora_apertura < b.hora_cierre AND b.hora_apertura < a.hora_cierre
    ) THEN
        RAISE EXCEPTION 'RR-77: el hito % tiene horarios solapados.', p_hito
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que el hito siga cumpliendo sus asociaciones obligatorias (RR-13, RR-14, RR-75, RR-77).
/**
 * @brief Verifica los hitos afectados por cambios en sus
 * relaciones.
 *
 * @return TRIGGER; retorna NULL (trigger AFTER).
 *
 * @details Utiliza TG_OP para verificar el hito identificado por
 * OLD en UPDATE y DELETE, y el identificado por NEW en INSERT y
 * UPDATE.
 *
 * Al cambiar la clave de una asociación comprueba tanto el hito
 * anterior como el nuevo, para detectar si el primero quedó sin
 * alguna participación obligatoria.
 *
 * Delega todas las verificaciones y los bloqueos en
 * fn_verificar_hito(). Retorna NULL porque es una función utilizada
 * por triggers AFTER.
 *
 * @security SECURITY DEFINER con search_path fijo en rutasvzla,
 * pg_temp.
 *
 * @restriction RR-13, RR-14, RR-75, RR-77
 *
 * @see fn_verificar_hito
 */
CREATE FUNCTION tf_hito_verificar_relaciones() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Verificar las restricciones del objeto afectado.
        PERFORM fn_verificar_hito(OLD.nombre_estado, OLD.nombre_municipio,
                                  OLD.nombre_parroquia, OLD.nombre_hito);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Verificar las restricciones del objeto afectado.
        PERFORM fn_verificar_hito(NEW.nombre_estado, NEW.nombre_municipio,
                                  NEW.nombre_parroquia, NEW.nombre_hito);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en hito: revisa que el hito siga cumpliendo sus asociaciones obligatorias (RR-13, RR-14, RR-75, RR-77); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad del hito tras cambios en hito.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_hito_verificar_relaciones() ante cambios en
 * hito. Verifica el estado resultante de la entidad y sus
 * relaciones, incluida la coherencia entre libre_acceso y los
 * horarios registrados.
 *
 * Difiere la comprobación hasta el final de la transacción, salvo
 * SET CONSTRAINTS, para permitir registrar primero el hito y
 * después sus asociaciones.
 *
 * @restriction RR-13, RR-14, RR-75, RR-77
 *
 * @see tf_hito_verificar_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_hito_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- Qué hace: Al insertar, modificar o borrar en clasifica: revisa que el hito siga cumpliendo sus asociaciones obligatorias (RR-13, RR-14, RR-75, RR-77); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad del hito tras cambios en
 * clasifica.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_hito_verificar_relaciones() cuando se inserta,
 * modifica o elimina una asociación de clasificación.
 *
 * Permite detectar que un hito quedó sin categorías (RR-13), sin
 * impedir estados intermedios de sustitución de asociaciones dentro
 * de la transacción. La función también comprueba las restantes
 * restricciones del hito.
 *
 * @restriction RR-13, RR-14, RR-75, RR-77
 *
 * @see tf_hito_verificar_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_clasifica_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON clasifica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- Qué hace: Al insertar, modificar o borrar en registra: revisa que el hito siga cumpliendo sus asociaciones obligatorias (RR-13, RR-14, RR-75, RR-77); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad del hito tras cambios en registra.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_hito_verificar_relaciones() ante cambios en la
 * asociación geográfica registra. La validación comprueba, entre
 * otras reglas, que el hito existente conserve una ubicación
 * (RR-14).
 *
 * La comprobación inicialmente diferida permite sustituir la
 * ubicación sin exigir que cada etapa intermedia satisfaga la
 * participación mínima.
 *
 * @restriction RR-13, RR-14, RR-75, RR-77
 *
 * @see tf_hito_verificar_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_registra_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON registra
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- Qué hace: Al insertar, modificar o borrar en abre: revisa que el hito siga cumpliendo sus asociaciones obligatorias (RR-13, RR-14, RR-75, RR-77); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad del hito tras cambios en abre.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_hito_verificar_relaciones() ante cambios en
 * los horarios asociados al hito. Comprueba, entre otras reglas, la
 * relación con libre_acceso (RR-75) y la ausencia de solapamientos
 * (RR-77).
 *
 * La comprobación inicialmente diferida permite reemplazar los
 * horarios conjuntamente con la modificación del atributo
 * libre_acceso.
 *
 * @restriction RR-13, RR-14, RR-75, RR-77
 *
 * @see tf_hito_verificar_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_abre_verificar_hito
    AFTER INSERT OR UPDATE OR DELETE ON abre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_hito_verificar_relaciones();

-- Qué hace: Revisa que el tramo donde está el hito sea de su mismo municipio (RR-79).
/**
 * @brief Comprueba que el tramo asociado pertenezca al municipio
 * del hito.
 *
 * @return TRIGGER; retorna NULL (trigger AFTER).
 *
 * @details Consulta se_ubica_en mediante la clave natural del hito
 * obtenida de NEW. Examina las asociaciones existentes al momento
 * de ejecutar el trigger.
 *
 * Compara el par (estado_hito, municipio_hito) con (estado_tramo,
 * municipio_tramo). Genera una excepción si detecta una asociación
 * cuyos componentes territoriales no coinciden.
 *
 * Consulta el estado actual de la relación en lugar de limitarse a
 * comparar los valores del evento. Esto evita validar estados
 * intermedios de una cascada que modifica las claves territoriales.
 * Retorna NULL por tratarse de un trigger AFTER.
 *
 * @exception 23514 (check_violation): el tramo pertenece a un
 * estado o municipio distinto.
 *
 * @security SECURITY DEFINER con search_path fijo en rutasvzla,
 * pg_temp.
 *
 * @restriction RR-79
 */
CREATE FUNCTION tf_se_ubica_en_municipio() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM se_ubica_en
        WHERE (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
            = (NEW.estado_hito, NEW.municipio_hito, NEW.parroquia_hito, NEW.nombre_hito)
          AND (estado_hito, municipio_hito) <> (estado_tramo, municipio_tramo)
    ) THEN
        RAISE EXCEPTION 'RR-79: el tramo debe pertenecer al municipio del hito.'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en se_ubica_en: revisa que el tramo donde está el hito sea de su mismo municipio (RR-79); se comprueba al COMMIT.
/**
 * @brief Verifica la pertenencia territorial tras cambios en
 * se_ubica_en.
 *
 * @event INSERT OR UPDATE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_se_ubica_en_municipio() después de insertar o
 * actualizar una asociación de hito y tramo.
 *
 * La verificación de RR-79 se difiere al final de la transacción,
 * salvo SET CONSTRAINTS, para permitir la propagación coordinada de
 * cambios en los nombres territoriales. No se dispara ante DELETE.
 *
 * @restriction RR-79
 *
 * @see tf_se_ubica_en_municipio
 */
CREATE CONSTRAINT TRIGGER tg_se_ubica_en_municipio
    AFTER INSERT OR UPDATE ON se_ubica_en
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_se_ubica_en_municipio();

-- ============================================================
-- Gestión administrativa de categorías (HU-11)
-- ============================================================

-- Qué hace: Registra una categoría de hito.
/**
 * @brief Registra una categoría patrimonial.
 *
 * @param p_denominacion Denominación de la categoría (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa e inserta
 * p_denominacion en categoria. La clave de la relación determina si
 * la denominación ya se encuentra registrada.
 *
 * No crea automáticamente asociaciones de clasificación con hitos.
 * Dichas asociaciones se gestionan mediante las operaciones propias
 * de cada hito.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-11.1
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_registrar_categoria(p_denominacion VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Insertar la denominación en el catálogo de categorías.
    INSERT INTO categoria(denominacion) VALUES (p_denominacion);
END;
$$;

-- Qué hace: Lista las categorías de hito.
/**
 * @brief Lista las categorías patrimoniales.
 *
 * @return SETOF categoria; conjunto de categorías, posiblemente
 * vacío.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Verifica la identidad administrativa y recupera todas
 * las columnas de categoria mediante c.*.
 *
 * Ordena el conjunto por denominacion según el orden SQL de esa
 * columna. No contabiliza los hitos asociados ni aplica filtros
 * adicionales.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-11.2
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_categorias() RETURNS SETOF categoria
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT c.* FROM categoria c ORDER BY c.denominacion;
END;
$$;

-- Qué hace: Cambia el nombre de una categoría.
/**
 * @brief Modifica la denominación de una categoría.
 *
 * @param p_anterior Denominación actual de la categoría (VARCHAR).
 * @param p_nueva Nueva denominación de la categoría (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Identifica la categoría por p_anterior y sustituye
 * denominacion por p_nueva. Las acciones ON UPDATE de las claves
 * foráneas propagan el cambio de clave a las asociaciones
 * dependientes.
 *
 * Comprueba FOUND después de ejecutar UPDATE. Las restricciones de
 * categoria impiden que el cambio produzca una clave duplicada. No
 * elimina y vuelve a crear las asociaciones manualmente.
 *
 * @exception P0002 (no_data_found): la categoría no existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-11.3
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_categoria(p_anterior VARCHAR, p_nueva VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Actualizar la denominación; las FK propagan el cambio.
    UPDATE categoria SET denominacion=p_nueva WHERE denominacion=p_anterior;
    IF NOT FOUND THEN RAISE EXCEPTION 'Categoría inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- Qué hace: Borra una categoría si ningún hito queda sin categoría (RR-13).
/**
 * @brief Elimina una categoría sin dejar hitos sin clasificación.
 *
 * @param p_denominacion Denominación de la categoría (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Localiza y bloquea la fila de categoria mediante FOR
 * UPDATE. Si no existe, genera una excepción.
 *
 * Recupera los hitos asociados mediante JOIN con clasifica.
 * Adquiere bloqueos FOR NO KEY UPDATE OF h en el orden de su clave
 * natural para coordinar cambios concurrentes en sus
 * clasificaciones.
 *
 * Utiliza EXISTS y NOT EXISTS para determinar si algún hito
 * asociado carece de una categoría distinta de p_denominacion. Si
 * es así, rechaza la eliminación por RR-13.
 *
 * Después de la comprobación elimina las asociaciones
 * correspondientes de clasifica y la categoría del catálogo. No
 * elimina los hitos asociados. Los triggers de integridad conservan
 * la comprobación del estado final.
 *
 * @exception P0002 (no_data_found): la categoría no existe. 23514
 * (check_violation): es la única categoría de algún hito.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction FOR UPDATE sobre categoria y FOR NO KEY UPDATE sobre
 * los hitos; serializa cambios concurrentes del mismo hito.
 *
 * @hu HU-11.4
 *
 * @restriction RR-13
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_categoria(p_denominacion VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM categoria WHERE denominacion=p_denominacion FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Categoría inexistente' USING ERRCODE='no_data_found'; END IF;

    -- Serializar modificaciones del mismo hito antes de comprobar las categorías.
    PERFORM 1 FROM hito h JOIN clasifica c USING (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)
    WHERE c.denominacion=p_denominacion
    ORDER BY h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito
    FOR NO KEY UPDATE OF h;
    IF EXISTS (
        SELECT 1 FROM clasifica c WHERE c.denominacion=p_denominacion
        AND NOT EXISTS (SELECT 1 FROM clasifica otra
            WHERE (otra.nombre_estado,otra.nombre_municipio,otra.nombre_parroquia,otra.nombre_hito)
                =(c.nombre_estado,c.nombre_municipio,c.nombre_parroquia,c.nombre_hito)
              AND otra.denominacion<>p_denominacion)
    ) THEN
        RAISE EXCEPTION 'RR-13: la categoría es la única de un hito' USING ERRCODE='check_violation';
    END IF;
    -- Retirar las asociaciones de clasificación correspondientes.
    DELETE FROM clasifica WHERE denominacion=p_denominacion;
    -- Eliminar la categoría después de retirar sus asociaciones.
    DELETE FROM categoria WHERE denominacion=p_denominacion;
END;
$$;

-- ============================================================
-- Gestión administrativa de hitos (HU-10)
-- ============================================================

-- Qué hace: Reemplaza la ubicación, categorías, horarios y tramo de un hito.
/**
 * @brief Reemplaza la ubicación, categorías, horarios y tramo de un
 * hito.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_latitud Latitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_longitud Longitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_elevacion Elevación geográfica absoluta, en metros
 * (NUMERIC).
 *
 * @param p_categorias Arreglo de denominaciones de categorías
 * asociadas al hito (VARCHAR[]).
 *
 * @param p_horarios Arreglo JSONB de objetos con dia_semana,
 * hora_apertura y hora_cierre (JSONB).
 *
 * @param p_tramo NULL o un objeto JSONB con estado_tramo,
 * municipio_tramo, nombre_via y numero_tramo (JSONB).
 *
 * @return VOID; no devuelve datos.
 *
 * @pre El hito debe existir y las categorías y el tramo solicitado,
 * cuando corresponda, deben estar registrados.
 *
 * @details Comprueba que p_horarios sea un arreglo JSONB no nulo y
 * que p_tramo sea NULL o un objeto JSONB. Esta comprobación
 * verifica la forma externa de los argumentos; las conversiones y
 * restricciones del gestor validan los valores individuales.
 *
 * Elimina las asociaciones anteriores del hito en clasifica,
 * registra, abre y se_ubica_en, sin eliminar las entidades de los
 * catálogos compartidos.
 *
 * Inserta la ubicación geográfica mediante ON CONFLICT DO NOTHING y
 * registra su asociación con el hito. Descompone p_categorias
 * mediante unnest() para crear las clasificaciones recibidas.
 *
 * Descompone el arreglo de horarios con jsonb_to_recordset(),
 * reutiliza o incorpora sus registros en horario y los asocia
 * mediante abre.
 *
 * Si p_tramo no es NULL, compara su estado y municipio con los del
 * hito mediante IS DISTINCT FROM. Rechaza una asociación
 * territorial incompatible (RR-79) e inserta el tramo indicado en
 * se_ubica_en cuando supera la comprobación.
 *
 * Invoca fn_verificar_hito() para comprobar la clasificación,
 * ubicación, horarios y ausencia de solapamientos después de
 * reconstruir las relaciones.
 *
 * @exception 22023 (invalid_parameter_value): formato de horarios o
 * tramo inválido. 23514 (check_violation): tramo de otro municipio
 * o incumplimiento detectado por fn_verificar_hito.
 *
 * @security Utiliza los privilegios del invocador y fija
 * search_path a rutasvzla, pg_temp. Es un auxiliar interno; no
 * comprueba por sí mismo la identidad de un actor.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @restriction RR-79, RR-13, RR-14, RR-75, RR-77
 *
 * @note No elimina los catálogos de ubicación y horario compartidos
 * con movilidad.
 *
 * @see fn_verificar_hito
 */
CREATE FUNCTION fn_asociar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR,
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC,
    p_categorias VARCHAR[], p_horarios JSONB, p_tramo JSONB) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF p_horarios IS NULL OR jsonb_typeof(p_horarios) <> 'array'
       OR (p_tramo IS NOT NULL AND jsonb_typeof(p_tramo) <> 'object') THEN
        RAISE EXCEPTION 'Formato de horarios o tramo inválido' USING ERRCODE='invalid_parameter_value';
    END IF;

    -- Retirar las asociaciones de clasificación correspondientes.
    DELETE FROM clasifica WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar la asociación con la ubicación anterior.
    DELETE FROM registra WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar los horarios asociados sin eliminar el catálogo compartido.
    DELETE FROM abre WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar la asociación del hito con su tramo.
    DELETE FROM se_ubica_en WHERE (estado_hito,municipio_hito,parroquia_hito,nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);

    -- Registrar o reutilizar la ubicación en el catálogo compartido.
    INSERT INTO ubicacion_geografica VALUES (p_latitud,p_longitud,p_elevacion) ON CONFLICT DO NOTHING;
    -- Vincular el hito con su ubicación geográfica.
    INSERT INTO registra VALUES (p_estado, p_municipio, p_parroquia, p_hito,p_latitud,p_longitud,p_elevacion);
    -- Asociar las categorías recibidas al hito.
    INSERT INTO clasifica
        SELECT p_estado, p_municipio, p_parroquia, p_hito, c FROM unnest(p_categorias) AS categorias(c);

    -- Registrar los horarios que aún no existen en el catálogo.
    INSERT INTO horario(dia_semana,hora_apertura,hora_cierre)
        SELECT h.dia_semana,h.hora_apertura,h.hora_cierre
        FROM jsonb_to_recordset(p_horarios) AS h(dia_semana VARCHAR,hora_apertura TIME,hora_cierre TIME)
        ON CONFLICT DO NOTHING;
    -- Vincular los horarios recibidos con el hito.
    INSERT INTO abre
        SELECT p_estado, p_municipio, p_parroquia, p_hito,h.dia_semana,h.hora_apertura,h.hora_cierre
        FROM jsonb_to_recordset(p_horarios) AS h(dia_semana VARCHAR,hora_apertura TIME,hora_cierre TIME);

    IF p_tramo IS NOT NULL THEN
        IF (p_tramo->>'estado_tramo',p_tramo->>'municipio_tramo') IS DISTINCT FROM (p_estado::text,p_municipio::text) THEN
            RAISE EXCEPTION 'RR-79: el tramo debe pertenecer al municipio del hito' USING ERRCODE='check_violation';
        END IF;
        -- Asociar el tramo después de comprobar su pertenencia territorial.
        INSERT INTO se_ubica_en VALUES (p_estado, p_municipio, p_parroquia, p_hito,p_tramo->>'estado_tramo',p_tramo->>'municipio_tramo',
            p_tramo->>'nombre_via',(p_tramo->>'numero_tramo')::integer);
    END IF;
    -- Verificar las restricciones del objeto afectado.
    PERFORM fn_verificar_hito(p_estado, p_municipio, p_parroquia, p_hito);
END;
$$;

-- Qué hace: Registra un hito con su ubicación, categorías y horarios (administrador).
/**
 * @brief Registra un hito con sus asociaciones obligatorias y
 * opcionales.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_descripcion Descripción del objeto registrado (TEXT).
 * @param p_libre Indica si el hito es de libre acceso (BOOLEAN).
 * @param p_estado_operativo Estado operativo del hito (VARCHAR).
 * @param p_altura Altura del hito dentro de la estructura
 * (NUMERIC).
 * @param p_latitud Latitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_longitud Longitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_elevacion Elevación geográfica absoluta, en metros
 * (NUMERIC).
 *
 * @param p_categorias Arreglo de denominaciones de categorías
 * asociadas al hito (VARCHAR[]).
 *
 * @param p_horarios Arreglo JSONB de objetos con dia_semana,
 * hora_apertura y hora_cierre (JSONB).
 *
 * @param p_tramo NULL o un objeto JSONB con estado_tramo,
 * municipio_tramo, nombre_via y numero_tramo (JSONB).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa y registra en hito
 * su clave natural, descripción, libre_acceso, estado_operativo y
 * altura_dentro_estructura.
 *
 * Delega en fn_asociar_hito() el registro de la ubicación, las
 * categorías, los horarios y el tramo opcional. La función auxiliar
 * reutiliza los catálogos compartidos y comprueba las restricciones
 * de integridad.
 *
 * La creación de la entidad y la creación de sus asociaciones
 * participan en la misma transacción; no se confirma un hito
 * parcialmente registrado desde este procedimiento.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-10.1
 *
 * @see fn_administrador_actual, fn_asociar_hito
 */
CREATE PROCEDURE sp_registrar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_descripcion TEXT, p_libre BOOLEAN, p_estado_operativo VARCHAR, p_altura NUMERIC, p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC, p_categorias VARCHAR[], p_horarios JSONB, p_tramo JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Insertar los atributos propios del hito.
    INSERT INTO hito VALUES (p_estado, p_municipio, p_parroquia, p_hito,p_descripcion,p_libre,p_estado_operativo,p_altura);
    PERFORM fn_asociar_hito(p_estado, p_municipio, p_parroquia, p_hito,p_latitud, p_longitud, p_elevacion, p_categorias, p_horarios, p_tramo);
END;
$$;

-- Qué hace: Lista los hitos para el administrador.
/**
 * @brief Lista los hitos patrimoniales para administración.
 *
 * @return SETOF hito; conjunto de hitos, posiblemente vacío.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa y consulta las
 * filas completas de hito mediante h.*.
 *
 * Ordena los resultados por estado, municipio, parroquia y nombre
 * del hito. Devuelve los atributos propios de cada hito; el detalle
 * de las asociaciones se consulta mediante fn_consultar_hito().
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-10.2
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_hitos() RETURNS SETOF hito
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT h.* FROM hito h ORDER BY h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito;
END;
$$;

-- Qué hace: Arma la ficha completa de un hito.
/**
 * @brief Construye la ficha integral de un hito.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @return JSONB; atributos del hito y asociaciones; categorías y
 * horarios vacíos como [], tramo ausente como null.
 *
 * @pre La autorización debe comprobarse en la rutina que invoca
 * este auxiliar.
 *
 * @details Recupera los atributos del hito mediante to_jsonb(h),
 * restringiendo la consulta a su clave natural completa. Si no
 * existe, genera una excepción antes de obtener las asociaciones.
 *
 * Utiliza consultas SELECT INTO independientes para recuperar los
 * siguientes componentes:
 *
 * - categorias: Arreglo de denominaciones ordenadas.
 * - ubicacion: Objeto con latitud, longitud y elevacion.
 * - horarios: Arreglo de objetos dia_semana, hora_apertura y
 * hora_cierre, ordenados por día y apertura.
 * - tramo: Objeto con estado_tramo, municipio_tramo, nombre_via y
 * numero_tramo, o null si no existe asociación.
 *
 * COALESCE representa categorías y horarios sin registros mediante
 * arreglos vacíos. Combina el objeto de atributos propios con los
 * cuatro componentes mediante el operador || de JSONB.
 *
 * La separación de las consultas evita subconsultas en la lista
 * SELECT y permite reutilizar la misma estructura en las fichas
 * administrativas y de visitantes.
 *
 * @exception P0002 (no_data_found): el hito no existe.
 *
 * @security Utiliza los privilegios del invocador y fija
 * search_path a rutasvzla, pg_temp. Es un auxiliar interno; no
 * comprueba por sí mismo la identidad de un actor.
 *
 * @hu HU-10.2
 *
 * @note Auxiliar interno; no valida la identidad por sí mismo.
 */
CREATE FUNCTION fn_detalle_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_ficha JSONB;
    v_categorias JSONB;
    v_ubicacion JSONB;
    v_horarios JSONB;
    v_tramo JSONB;
BEGIN
    -- Por pasos: la ficha y cada lista con su SELECT … INTO, sin subconsultas en el SELECT.
    SELECT to_jsonb(h) INTO v_ficha FROM hito h
    WHERE (h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    IF NOT FOUND THEN RAISE EXCEPTION 'Hito inexistente' USING ERRCODE='no_data_found'; END IF;
    SELECT coalesce(jsonb_agg(c.denominacion ORDER BY c.denominacion),'[]'::jsonb) INTO v_categorias
    FROM clasifica c WHERE (c.nombre_estado,c.nombre_municipio,c.nombre_parroquia,c.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    SELECT jsonb_build_object('latitud',r.latitud,'longitud',r.longitud,'elevacion',r.elevacion) INTO v_ubicacion
    FROM registra r WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_parroquia,r.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    SELECT coalesce(jsonb_agg(jsonb_build_object('dia_semana',a.dia_semana,'hora_apertura',a.hora_apertura,'hora_cierre',a.hora_cierre)
        ORDER BY a.dia_semana,a.hora_apertura),'[]'::jsonb) INTO v_horarios
    FROM abre a WHERE (a.nombre_estado,a.nombre_municipio,a.nombre_parroquia,a.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    SELECT jsonb_build_object('estado_tramo',s.estado_tramo,'municipio_tramo',s.municipio_tramo,'nombre_via',s.nombre_via,'numero_tramo',s.numero_tramo)
    INTO v_tramo
    FROM se_ubica_en s WHERE (s.estado_hito,s.municipio_hito,s.parroquia_hito,s.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    RETURN v_ficha || jsonb_build_object('categorias',v_categorias,'ubicacion',v_ubicacion,
                                         'horarios',v_horarios,'tramo',v_tramo);
END;
$$;

-- Qué hace: Devuelve la ficha de un hito para editarlo.
/**
 * @brief Consulta la ficha integral de un hito para administración.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @return JSONB; ficha integral del hito.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa antes de delegar
 * en fn_detalle_hito() la recuperación del registro y sus
 * relaciones.
 *
 * Devuelve el objeto JSONB construido por la función auxiliar sin
 * agregar eventos ni rutas. La función auxiliar genera la excepción
 * de hito inexistente cuando corresponde.
 *
 * @exception no_data_found (P0002) Si fn_detalle_hito() no
 * encuentra el hito.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-10.2
 *
 * @see fn_administrador_actual, fn_detalle_hito
 */
CREATE FUNCTION fn_consultar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    RETURN fn_detalle_hito(p_estado, p_municipio, p_parroquia, p_hito);
END;
$$;

-- Qué hace: Edita la clave, los datos y las asociaciones de un hito.
/**
 * @brief Actualiza la clave, los atributos y las asociaciones de un
 * hito.
 *
 * @param p_anterior_estado Estado de la clave actual del hito
 * (VARCHAR).
 * @param p_anterior_municipio Municipio de la clave actual del hito
 * (VARCHAR).
 * @param p_anterior_parroquia Parroquia de la clave actual del hito
 * (VARCHAR).
 * @param p_anterior_hito Nombre actual del hito (VARCHAR).
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_descripcion Descripción del objeto registrado (TEXT).
 * @param p_libre Indica si el hito es de libre acceso (BOOLEAN).
 * @param p_estado_operativo Estado operativo del hito (VARCHAR).
 * @param p_altura Altura del hito dentro de la estructura
 * (NUMERIC).
 * @param p_latitud Latitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_longitud Longitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_elevacion Elevación geográfica absoluta, en metros
 * (NUMERIC).
 *
 * @param p_categorias Arreglo de denominaciones de categorías
 * asociadas al hito (VARCHAR[]).
 *
 * @param p_horarios Arreglo JSONB de objetos con dia_semana,
 * hora_apertura y hora_cierre (JSONB).
 *
 * @param p_tramo NULL o un objeto JSONB con estado_tramo,
 * municipio_tramo, nombre_via y numero_tramo (JSONB).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Localiza la fila de hito mediante los cuatro parámetros
 * de su clave anterior. Actualiza su clave natural y sus atributos
 * propios con los nuevos valores.
 *
 * Las claves foráneas de fase 02 gestionan la propagación de los
 * cambios a las relaciones dependientes. Comprueba FOUND después
 * del UPDATE para detectar un hito inexistente.
 *
 * Invoca fn_asociar_hito() con la clave nueva para sustituir las
 * asociaciones de ubicación, clasificación, horarios y tramo. La
 * función auxiliar conserva los catálogos compartidos y comprueba
 * la integridad del hito.
 *
 * La modificación del hito y la sustitución de sus asociaciones
 * forman parte de una misma transacción.
 *
 * @exception P0002 (no_data_found): el hito no existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-10.3
 *
 * @see fn_administrador_actual, fn_asociar_hito
 */
CREATE PROCEDURE sp_modificar_hito(
    p_anterior_estado VARCHAR, p_anterior_municipio VARCHAR, p_anterior_parroquia VARCHAR, p_anterior_hito VARCHAR,
    p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_descripcion TEXT, p_libre BOOLEAN, p_estado_operativo VARCHAR, p_altura NUMERIC, p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC, p_categorias VARCHAR[], p_horarios JSONB, p_tramo JSONB)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Actualizar la clave natural y los atributos propios del hito.
    UPDATE hito SET nombre_estado=p_estado,nombre_municipio=p_municipio,nombre_parroquia=p_parroquia,nombre_hito=p_hito,
        descripcion=p_descripcion,libre_acceso=p_libre,estado_operativo=p_estado_operativo,altura_dentro_estructura=p_altura
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)=(p_anterior_estado,p_anterior_municipio,p_anterior_parroquia,p_anterior_hito);
    IF NOT FOUND THEN RAISE EXCEPTION 'Hito inexistente' USING ERRCODE='no_data_found'; END IF;
    PERFORM fn_asociar_hito(p_estado, p_municipio, p_parroquia, p_hito,p_latitud, p_longitud, p_elevacion, p_categorias, p_horarios, p_tramo);
END;
$$;

-- Qué hace: Borra un hito y sus asociaciones si no está en ninguna ruta.
/**
 * @brief Elimina un hito y sus asociaciones propias.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa y localiza el hito
 * mediante su clave natural, utilizando FOR UPDATE. Rechaza la
 * operación si el registro no existe.
 *
 * Elimina en este orden las asociaciones de se_ubica_en, abre,
 * registra y clasifica, y finalmente intenta eliminar la fila de
 * hito.
 *
 * No elimina los catálogos de tramos, horarios, ubicaciones ni
 * categorías. Las claves foráneas determinan el efecto de las
 * dependencias externas, que pueden impedir la eliminación.
 *
 * Un error impide completar la operación y revierte las
 * eliminaciones efectuadas por la llamada conforme al alcance de la
 * transacción o subtransacción del invocador.
 *
 * @exception P0002 (no_data_found): el hito no existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction FOR UPDATE sobre el hito; un error revierte la
 * operación, incluidas las eliminaciones previas.
 *
 * @hu HU-10.4
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_hito(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM hito WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Hito inexistente' USING ERRCODE='no_data_found'; END IF;
    -- Retirar la asociación del hito con su tramo.
    DELETE FROM se_ubica_en WHERE (estado_hito,municipio_hito,parroquia_hito,nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar los horarios asociados sin eliminar el catálogo compartido.
    DELETE FROM abre WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar la asociación con la ubicación anterior.
    DELETE FROM registra WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Retirar las asociaciones de clasificación correspondientes.
    DELETE FROM clasifica WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
    -- Eliminar el hito después de retirar sus asociaciones propias.
    DELETE FROM hito WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) = (p_estado, p_municipio, p_parroquia, p_hito);
END;
$$;

-- ============================================================
-- Ficha patrimonial para visitantes (HU-01)
-- ============================================================

-- Qué hace: Dice si una ruta es visible para un visitante (fija, pública o propia).
/**
 * @brief Determina si una ruta es visible para el visitante
 * indicado.
 *
 * @param p_estado Estado de la ruta (VARCHAR).
 * @param p_municipio Municipio de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 * @param p_visitante Cédula o pasaporte del visitante (VARCHAR).
 *
 * @return BOOLEAN; true si la ruta cumple alguna condición de
 * visibilidad, false en otro caso.
 *
 * @pre La identidad del visitante debe haber sido comprobada por la
 * rutina consumidora.
 *
 * @details Comprueba la existencia de una ruta fija mediante la
 * clave natural indicada. Si existe, satisface el primer criterio
 * de visibilidad.
 *
 * Para las rutas dinámicas, utiliza LEFT JOIN con crea y acepta
 * aquellas cuya visibilidad sea pública o cuya asociación de
 * creación corresponda a p_visitante.
 *
 * Devuelve el resultado booleano de combinar ambas condiciones
 * mediante OR. No comprueba por sí misma la existencia de la cuenta
 * del visitante ni recupera la identidad transaccional.
 *
 * Se declara STABLE porque consulta relaciones sin modificar sus
 * datos. Esta firma de cuatro parámetros constituye un auxiliar
 * distinto de otras sobrecargas de visibilidad que puedan existir
 * en el sistema.
 *
 * @security Auxiliar interno compartido con VA-4, sin GRANT a
 * actores; no autentica al visitante por sí mismo.
 *
 * @hu HU-01
 */
CREATE FUNCTION fn_ruta_visible(p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR,p_visitante VARCHAR)
RETURNS BOOLEAN LANGUAGE plpgsql STABLE SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    RETURN EXISTS (SELECT 1 FROM ruta_fija f WHERE (f.nombre_estado,f.nombre_municipio,f.nombre_ruta)=(p_estado,p_municipio,p_ruta))
       OR EXISTS (SELECT 1 FROM ruta_dinamica d LEFT JOIN crea c USING(nombre_estado,nombre_municipio,nombre_ruta)
        WHERE (d.nombre_estado,d.nombre_municipio,d.nombre_ruta)=(p_estado,p_municipio,p_ruta)
          AND (d.visibilidad='pública' OR c.cedula_pasaporte=p_visitante));
END;
$$;

-- Qué hace: Arma la ficha del hito para el visitante, con eventos y rutas que puede ver.
/**
 * @brief Construye la ficha patrimonial de un hito para el
 * visitante autenticado.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @return JSONB; ficha integral con arreglos de eventos y rutas
 * visibles.
 *
 * @pre La cuenta actual debe corresponder a un visitante válido.
 *
 * @details Recupera la identidad real del visitante mediante
 * fn_visitante_actual() y obtiene los atributos y asociaciones del
 * hito mediante fn_detalle_hito().
 *
 * Consulta evento para construir un arreglo de eventos del hito
 * ordenados por fecha_inicio y nombre_evento.
 *
 * Recupera las rutas que contienen el hito mediante conforma y
 * ruta_turistica. Invoca fn_ruta_visible() con la identidad del
 * visitante para conservar únicamente las rutas fijas, dinámicas
 * públicas y dinámicas propias.
 *
 * Construye el arreglo de rutas ordenado por su clave natural.
 * Representa la ausencia de eventos o rutas mediante []. Combina
 * ambos arreglos con la ficha mediante jsonb_build_object() y el
 * operador ||.
 *
 * @exception no_data_found (P0002) Si fn_detalle_hito() no
 * encuentra el hito.
 *
 * @security Valida la identidad del visitante mediante
 * fn_visitante_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-01
 *
 * @see fn_visitante_actual, fn_detalle_hito, fn_ruta_visible
 */
CREATE FUNCTION fn_ficha_hito(p_estado VARCHAR,p_municipio VARCHAR,p_parroquia VARCHAR,p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR:=fn_visitante_actual();
    v_ficha JSONB;
    v_eventos JSONB;
    v_rutas JSONB;
BEGIN
    v_ficha:=fn_detalle_hito(p_estado,p_municipio,p_parroquia,p_hito);
    SELECT coalesce(jsonb_agg(to_jsonb(e) ORDER BY e.fecha_inicio,e.nombre_evento),'[]'::jsonb) INTO v_eventos
    FROM evento e WHERE (e.nombre_estado,e.nombre_municipio,e.nombre_parroquia,e.nombre_hito)=(p_estado,p_municipio,p_parroquia,p_hito);
    SELECT coalesce(jsonb_agg(to_jsonb(r) ORDER BY r.nombre_estado,r.nombre_municipio,r.nombre_ruta),'[]'::jsonb) INTO v_rutas
    FROM conforma c JOIN ruta_turistica r ON (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=(c.estado_ruta,c.municipio_ruta,c.nombre_ruta)
    WHERE (c.estado_hito,c.municipio_hito,c.parroquia_hito,c.nombre_hito)=(p_estado,p_municipio,p_parroquia,p_hito)
    AND fn_ruta_visible(r.nombre_estado,r.nombre_municipio,r.nombre_ruta,v_visitante);
    RETURN v_ficha || jsonb_build_object('eventos',v_eventos,'rutas',v_rutas);
END;
$$;