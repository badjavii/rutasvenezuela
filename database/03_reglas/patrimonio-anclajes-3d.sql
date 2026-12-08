-- ============================================================
/**
 * @file database/03_reglas/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Integridad de puntos geoespaciales, gestión de recursos 3D
 * y consulta de anclajes cercanos.
 * @spec SDD-TP-04
 *
 * @see specs/territory-heritage/patrimonio-anclajes-3d/spec.md
 *
 * @views
 * 1. v_punto_hipervinculos
 *
 * @functions
 * 1. fn_verificar_punto
 * 2. tf_punto_relaciones
 * 3. fn_consultar_recursos_3d
 * 4. fn_consultar_usos_recurso_3d
 * 5. fn_asociar_anclaje
 * 6. fn_consultar_anclajes
 * 7. fn_distancia_horizontal_m
 * 8. fn_recursos_3d_cercanos
 *
 * @procedures
 * 1. sp_registrar_recurso_3d
 * 2. sp_modificar_recurso_3d
 * 3. sp_eliminar_recurso_3d
 * 4. sp_registrar_anclaje
 * 5. sp_modificar_anclaje
 * 6. sp_eliminar_anclaje
 *
 * @triggers
 * 1. tg_punto_geoespacial_punto
 * 2. tg_proyecta_punto
 *
 * @pre Las relaciones de hitos, puntos geoespaciales, recursos
 * tridimensionales y sus asociaciones deben existir.
 *
 * Las funciones de resolución de identidad administrativa y del
 * visitante deben estar disponibles al ejecutar las operaciones
 * funcionales.
 *
 * @note Implementa HU-13 para la administración de anclajes, HU-14
 * para la gestión de recursos tridimensionales y HU-02 para la
 * consulta de recursos cercanos.
 *
 * RR-15 exige que cada punto existente proyecte exactamente un
 * recurso. Las comprobaciones diferidas permiten registrar o
 * modificar sus asociaciones en una misma transacción.
 *
 * Los recursos pueden ser compartidos entre distintos puntos. La
 * altitud respecto al suelo no equivale a la elevación absoluta;
 * por ello HU-02 utiliza provisionalmente la distancia horizontal.
 *
 * @security Las operaciones administrativas comprueban la identidad
 * mediante fn_administrador_actual(). La consulta de proximidad
 * comprueba la identidad del visitante.
 *
 * Las funciones y vistas auxiliares son de uso interno. Los
 * privilegios se establecen en la fase 04.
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
-- Integridad de la proyección (RR-15)
-- ============================================================

-- Qué hace: Revisa que cada punto de realidad aumentada proyecte un recurso 3D (RR-15).
/**
 * @brief Comprueba que un punto geoespacial existente proyecte un
 * recurso 3D.
 *
 * @param p_nombre_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_nombre_municipio Nombre del municipio al que pertenece
 * el hito (VARCHAR).
 * @param p_nombre_parroquia Nombre de la parroquia del hito
 * (VARCHAR).
 * @param p_nombre_hito Nombre del hito (VARCHAR).
 * @param p_latitud Latitud geográfica del punto, en grados
 * (NUMERIC).
 * @param p_longitud Longitud geográfica del punto, en grados
 * (NUMERIC).
 *
 * @param p_altitud_respecto_suelo Altitud del punto respecto al
 * suelo; no equivale a la elevación absoluta (NUMERIC).
 *
 * @return VOID; no devuelve datos.
 *
 * @pre Las relaciones punto_geoespacial y proyecta deben existir.
 *
 * @details Recupera el punto mediante los siete componentes de su
 * clave natural: estado, municipio, parroquia, hito, latitud,
 * longitud y altitud respecto al suelo. Utiliza FOR NO KEY UPDATE
 * para coordinar las verificaciones concurrentes sobre el mismo
 * punto.
 *
 * Si la fila ya no existe, finaliza sin error. Esto permite
 * verificar las referencias OLD de un punto eliminado o cuya clave
 * fue modificada.
 *
 * Consulta proyecta mediante la misma clave. La existencia de una
 * asociación garantiza la participación mínima de RR-15; la clave
 * primaria de proyecta impide que el punto tenga más de un recurso.
 * La comprobación no exige que el recurso sea exclusivo de ese
 * punto.
 *
 * @exception 23514 (check_violation): el punto no proyecta un
 * recurso.
 *
 * @security Utiliza los privilegios del invocador y fija
 * search_path a rutasvzla, pg_temp. Es un auxiliar interno; no
 * comprueba por sí mismo la identidad de un actor.
 *
 * @transaction FOR NO KEY UPDATE sobre el punto; el bloqueo se
 * conserva durante la transacción.
 *
 * @restriction RR-15
 */
CREATE FUNCTION fn_verificar_punto(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud_respecto_suelo NUMERIC)
RETURNS void LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM 1 FROM punto_geoespacial WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia AND nombre_hito = p_nombre_hito AND latitud = p_latitud AND longitud = p_longitud AND altitud_respecto_suelo = p_altitud_respecto_suelo FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;
    IF NOT EXISTS (SELECT 1 FROM proyecta WHERE nombre_estado = p_nombre_estado AND nombre_municipio = p_nombre_municipio AND nombre_parroquia = p_nombre_parroquia AND nombre_hito = p_nombre_hito AND latitud = p_latitud AND longitud = p_longitud AND altitud_respecto_suelo = p_altitud_respecto_suelo) THEN
        RAISE EXCEPTION 'RR-15: el punto debe proyectar un recurso' USING ERRCODE = 'check_violation';
    END IF;

END;
$$;

-- Qué hace: Revisa que el punto no se quede sin recurso 3D (RR-15).
/**
 * @brief Verifica los puntos afectados por cambios en sus
 * relaciones.
 *
 * @return TRIGGER; retorna NULL (trigger AFTER).
 *
 * @details Utiliza TG_OP para distinguir el evento que originó la
 * ejecución. Ante UPDATE o DELETE, verifica el punto identificado
 * por OLD. Ante INSERT o UPDATE, verifica el punto identificado por
 * NEW.
 *
 * En una modificación de clave comprueba tanto el punto anterior
 * como el nuevo. Delega los bloqueos y la regla de existencia a
 * fn_verificar_punto().
 *
 * Retorna NULL porque los triggers que la invocan se ejecutan
 * después de modificar la fila; el retorno no sustituye ni cancela
 * dicha modificación.
 *
 * @security SECURITY DEFINER con search_path fijo en rutasvzla,
 * pg_temp.
 *
 * @restriction RR-15
 *
 * @see fn_verificar_punto
 */
CREATE FUNCTION tf_punto_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Verificar las restricciones del objeto afectado.
        PERFORM fn_verificar_punto(OLD.nombre_estado, OLD.nombre_municipio, OLD.nombre_parroquia, OLD.nombre_hito, OLD.latitud, OLD.longitud, OLD.altitud_respecto_suelo);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Verificar las restricciones del objeto afectado.
        PERFORM fn_verificar_punto(NEW.nombre_estado, NEW.nombre_municipio, NEW.nombre_parroquia, NEW.nombre_hito, NEW.latitud, NEW.longitud, NEW.altitud_respecto_suelo);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en punto_geoespacial: revisa que el punto no se quede sin recurso 3D (RR-15); se comprueba al COMMIT.
/**
 * @brief Comprueba la proyección del punto tras cambios en
 * punto_geoespacial.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_punto_relaciones() cuando cambia la entidad
 * que identifica el anclaje. La comprobación incluye el punto nuevo
 * y el anterior según el evento.
 *
 * Al ser una restricción inicialmente diferida, permite insertar el
 * punto antes de registrar su asociación en proyecta dentro de la
 * misma transacción. SET CONSTRAINTS puede adelantar la
 * verificación.
 *
 * @restriction RR-15
 *
 * @see tf_punto_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_punto_geoespacial_punto
    AFTER INSERT OR UPDATE OR DELETE ON punto_geoespacial
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_punto_relaciones();

-- Qué hace: Al insertar, modificar o borrar en proyecta: revisa que el punto no se quede sin recurso 3D (RR-15); se comprueba al COMMIT.
/**
 * @brief Comprueba la proyección del punto tras cambios en
 * proyecta.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_punto_relaciones() ante cambios en la
 * asociación entre un punto y su recurso. Permite detectar que un
 * punto existente quedó sin recurso al eliminar o trasladar su
 * asociación.
 *
 * La verificación se difiere al final de la transacción, salvo que
 * SET CONSTRAINTS la haga inmediata. No impide estados intermedios
 * mientras se reemplaza una asociación de forma coordinada.
 *
 * @restriction RR-15
 *
 * @see tf_punto_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_proyecta_punto
    AFTER INSERT OR UPDATE OR DELETE ON proyecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_punto_relaciones();

-- ============================================================
-- Gestión administrativa de recursos y anclajes (HU-13 / HU-14)
-- ============================================================

-- Qué hace: Registra un modelo 3D (formato, versión, tamaño y ruta del archivo).
/**
 * @brief Registra un recurso tridimensional.
 *
 * @param p_id Identificador del recurso tridimensional (INTEGER).
 * @param p_formato Formato del recurso tridimensional (VARCHAR).
 * @param p_version Versión del recurso tridimensional (VARCHAR).
 * @param p_tamano Tamaño del recurso en megabytes (NUMERIC).
 * @param p_ruta Ruta de almacenamiento del archivo tridimensional
 * (TEXT).
 * @param p_descripcion Descripción del objeto registrado (TEXT).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa mediante
 * fn_administrador_actual() antes de insertar en recurso_3d.
 *
 * Recibe de forma explícita el identificador del recurso, su
 * formato, versión, tamaño en megabytes, ruta de almacenamiento y
 * descripción. La operación registra sus metadatos en PostgreSQL;
 * no carga ni verifica el archivo 3D en un sistema de
 * almacenamiento.
 *
 * La clave primaria y las restricciones declarativas de recurso_3d
 * determinan si el registro es admisible.
 *
 * @exception unique_violation (23505) Si el identificador del
 * recurso ya existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-14
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_registrar_recurso_3d(p_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Insertar el recurso con su identificador explícito.
    INSERT INTO recurso_3d VALUES (p_id,p_formato,p_version,p_tamano,p_ruta,p_descripcion);
END;
$$;

-- Qué hace: Lista los modelos 3D registrados.
/**
 * @brief Lista los recursos tridimensionales registrados.
 *
 * @return SETOF recurso_3d; conjunto de recursos, posiblemente
 * vacío.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Consulta la relación recurso_3d después de comprobar la
 * identidad administrativa. Devuelve todas sus columnas mediante
 * r.* y ordena por id_recurso.
 *
 * El listado no incorpora los puntos donde se utiliza cada recurso.
 * Dicha información se obtiene por separado mediante
 * fn_consultar_usos_recurso_3d().
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-14
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_recursos_3d() RETURNS SETOF recurso_3d
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT r.* FROM recurso_3d r ORDER BY r.id_recurso;
END;
$$;

-- Qué hace: Lista los puntos que usan un modelo 3D.
/**
 * @brief Consulta los puntos que proyectan un recurso
 * tridimensional.
 *
 * @param p_id Identificador del recurso tridimensional (INTEGER).
 *
 * @return JSONB; arreglo de asociaciones o [] si no hay usos.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Filtra proyecta por el identificador del recurso
 * solicitado. Convierte cada asociación en un objeto JSONB mediante
 * to_jsonb(p), incluyendo la clave natural del punto y el
 * identificador del recurso.
 *
 * Agrupa los objetos con jsonb_agg() y los ordena por estado,
 * municipio, parroquia, hito, latitud, longitud y altitud respecto
 * al suelo.
 *
 * COALESCE sustituye un agregado nulo por un arreglo vacío. No
 * comprueba por separado la existencia del recurso: un recurso
 * inexistente y uno sin asociaciones producen el mismo arreglo
 * vacío.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-14
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_usos_recurso_3d(p_id INTEGER) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_usos JSONB;
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    SELECT coalesce(jsonb_agg(to_jsonb(p) ORDER BY p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
    INTO v_usos
    FROM proyecta p WHERE p.id_recurso=p_id;
    RETURN v_usos;
END;
$$;

-- Qué hace: Edita un modelo 3D.
/**
 * @brief Actualiza el identificador y los atributos de un recurso
 * 3D.
 *
 * @param p_id Identificador del recurso tridimensional (INTEGER).
 * @param p_nuevo_id Nuevo identificador del recurso tridimensional
 * (INTEGER).
 * @param p_formato Formato del recurso tridimensional (VARCHAR).
 * @param p_version Versión del recurso tridimensional (VARCHAR).
 * @param p_tamano Tamaño del recurso en megabytes (NUMERIC).
 * @param p_ruta Ruta de almacenamiento del archivo tridimensional
 * (TEXT).
 * @param p_descripcion Descripción del objeto registrado (TEXT).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Localiza la fila de recurso_3d por p_id y sustituye su
 * identificador y sus metadatos por los valores recibidos.
 *
 * La modificación de id_recurso se propaga a las asociaciones
 * dependientes según las acciones referenciales definidas en fase
 * 02. Un recurso compartido conserva sus referencias sin recrear
 * los puntos que lo utilizan.
 *
 * Comprueba FOUND después del UPDATE para distinguir un recurso
 * inexistente de una actualización efectuada. Las restricciones de
 * la tabla siguen controlando duplicidades y dominios. No modifica
 * físicamente el archivo almacenado.
 *
 * @exception P0002 (no_data_found): el recurso no existe.
 *
 * @exception unique_violation (23505) Si el nuevo identificador
 * coincide con otro recurso.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-14
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_recurso_3d(p_id INTEGER,p_nuevo_id INTEGER,p_formato VARCHAR,p_version VARCHAR,p_tamano NUMERIC,p_ruta TEXT,p_descripcion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Actualizar el recurso localizado por su identificador actual.
    UPDATE recurso_3d SET id_recurso=p_nuevo_id,formato=p_formato,version=p_version,tamano_mb=p_tamano,
        ruta_almacenamiento=p_ruta,descripcion=p_descripcion WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- Qué hace: Borra un modelo 3D.
/**
 * @brief Elimina un recurso tridimensional por su identificador.
 *
 * @param p_id Identificador del recurso tridimensional (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Intenta eliminar de recurso_3d la fila identificada por
 * p_id. Si no se elimina ninguna fila, genera la excepción de
 * recurso inexistente.
 *
 * Las claves foráneas determinan si existen usos que impiden la
 * eliminación. No retira las asociaciones de proyecta para eludir
 * esta restricción ni elimina los puntos geoespaciales asociados.
 *
 * La operación afecta al registro de metadatos, no al archivo
 * tridimensional externo.
 *
 * @exception P0002 (no_data_found): el recurso no existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-14
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_recurso_3d(p_id INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    -- Eliminar el recurso; las FK controlan sus dependencias.
    DELETE FROM recurso_3d WHERE id_recurso=p_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Recurso inexistente' USING ERRCODE='no_data_found'; END IF;
END;
$$;

-- Qué hace: Asocia el modelo 3D y reemplaza los enlaces de un punto (RR-15).
/**
 * @brief Asocia un recurso y sustituye los hipervínculos de un
 * punto existente.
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
 *
 * @param p_altitud Altitud del punto respecto al suelo; no equivale
 * a la elevación absoluta (NUMERIC).
 * @param p_recurso Identificador del recurso tridimensional
 * asociado (INTEGER).
 * @param p_enlaces Arreglo de hipervínculos del anclaje (TEXT[]).
 *
 * @return VOID; no devuelve datos.
 *
 * @pre El punto debe existir y el recurso indicado debe
 * corresponder a un registro válido de recurso_3d.
 *
 * @details Recibe la clave natural de un punto ya registrado.
 * Inserta en proyecta la asociación con p_recurso y utiliza ON
 * CONFLICT sobre la clave del punto para actualizar id_recurso
 * cuando ya existe una asociación.
 *
 * Elimina únicamente los hipervínculos del punto indicado.
 * Descompone p_enlaces mediante unnest() para insertar una fila de
 * punto_hipervinculo por cada elemento recibido.
 *
 * Un arreglo vacío o nulo no genera filas nuevas. No elimina los
 * recursos del catálogo ni conserva los enlaces anteriores como
 * historial.
 *
 * Invoca fn_verificar_punto() después de reconstruir las
 * asociaciones, de modo que la participación exigida por RR-15 se
 * compruebe antes de retornar.
 *
 * @security Utiliza los privilegios del invocador y fija
 * search_path a rutasvzla, pg_temp. Es un auxiliar interno; no
 * comprueba por sí mismo la identidad de un actor.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @restriction RR-15
 *
 * @note La altitud respecto al suelo es independiente de la
 * elevación absoluta.
 *
 * @see fn_verificar_punto
 */
CREATE FUNCTION fn_asociar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC, p_recurso INTEGER,p_enlaces TEXT[]) RETURNS VOID
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Crear la asociación o sustituir el recurso del punto existente.
    INSERT INTO proyecta VALUES (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud,p_recurso)
        ON CONFLICT (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) DO UPDATE SET id_recurso=EXCLUDED.id_recurso;
    -- Retirar los enlaces anteriores del punto.
    DELETE FROM punto_hipervinculo WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    -- Registrar el conjunto de enlaces recibido.
    INSERT INTO punto_hipervinculo
        SELECT p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud, e FROM unnest(p_enlaces) AS enlaces(e);
    -- Verificar las restricciones del objeto afectado.
    PERFORM fn_verificar_punto(p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- Qué hace: Registra un punto de realidad aumentada en un hito con su modelo y enlaces (RR-15).
/**
 * @brief Registra un punto geoespacial con su recurso e
 * hipervínculos.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @param p_parametros Objeto JSONB con latitud, longitud,
 * altitud_respecto_suelo, azimut, inclinacion, rotacion,
 * radio_activacion y escala_visualizacion (JSONB).
 * @param p_recurso Identificador del recurso tridimensional
 * asociado (INTEGER).
 * @param p_enlaces Arreglo de hipervínculos del anclaje (TEXT[]).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Utiliza jsonb_populate_record() para convertir el objeto
 * p_parametros en una fila del tipo punto_geoespacial. Los datos de
 * identificación territorial se reciben por separado.
 *
 * Inserta la latitud, longitud, altitud respecto al suelo, azimut,
 * inclinación, rotación, radio de activación y escala de
 * visualización del punto.
 *
 * Delega en fn_asociar_anclaje() el registro del recurso y los
 * hipervínculos, así como la comprobación de RR-15. La creación del
 * punto y sus asociaciones forma parte de la misma transacción.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-13.1
 *
 * @see fn_administrador_actual, fn_asociar_anclaje
 */
CREATE PROCEDURE sp_registrar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    -- Insertar los parámetros geoespaciales del nuevo punto.
    INSERT INTO punto_geoespacial VALUES (p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,
        v_punto.azimut,v_punto.inclinacion,v_punto.rotacion,v_punto.radio_activacion,v_punto.escala_visualizacion);
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

/**
 * @brief Agrupa los hipervínculos por punto geoespacial.
 *
 * @details Agrupa punto_hipervinculo mediante los siete atributos
 * de la clave natural del punto geoespacial.
 *
 * Utiliza jsonb_agg() ordenado por hipervinculo para generar un
 * arreglo de enlaces por cada punto que posee asociaciones.
 *
 * La vista no produce una fila para los puntos sin hipervínculos.
 * Las consultas consumidoras utilizan LEFT JOIN y COALESCE para
 * representarlos mediante un arreglo vacío, sin multiplicar los
 * registros de puntos ni utilizar una subconsulta en SELECT.
 *
 * @security Vista auxiliar sin GRANT a los actores; la autorización
 * corresponde a las rutinas consumidoras y los permisos de fase 04.
 *
 * @hu HU-13.2
 */
CREATE VIEW v_punto_hipervinculos AS
SELECT h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.latitud, h.longitud,
       h.altitud_respecto_suelo, jsonb_agg(h.hipervinculo ORDER BY h.hipervinculo) AS hipervinculos
FROM punto_hipervinculo h
GROUP BY h.nombre_estado, h.nombre_municipio, h.nombre_parroquia, h.nombre_hito, h.latitud, h.longitud,
         h.altitud_respecto_suelo;

-- Qué hace: Lista los puntos de realidad aumentada de un hito.
/**
 * @brief Consulta los anclajes de un hito con sus recursos e
 * hipervínculos.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 *
 * @return JSONB; arreglo de puntos con recurso y enlaces, o [] si
 * no existen.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Restringe punto_geoespacial mediante la clave natural
 * del hito. Utiliza JOIN con proyecta y recurso_3d para incorporar
 * los datos del recurso asociado.
 *
 * Incorpora los hipervínculos mediante LEFT JOIN con
 * v_punto_hipervinculos. La ausencia de enlaces se representa
 * mediante un arreglo JSONB vacío.
 *
 * Construye un objeto por cada punto combinando to_jsonb(p) con
 * id_recurso, recurso e hipervinculos. Ordena la colección por
 * latitud, longitud y altitud respecto al suelo.
 *
 * COALESCE devuelve [] si no hay puntos que satisfagan la consulta.
 * No realiza un cálculo de proximidad geográfica ni comprueba la
 * visibilidad de rutas.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-13.2
 *
 * @see fn_administrador_actual, v_punto_hipervinculos
 */
CREATE FUNCTION fn_consultar_anclajes(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_anclajes JSONB;
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    SELECT coalesce(jsonb_agg(to_jsonb(p) || jsonb_build_object('id_recurso',r.id_recurso,'recurso',to_jsonb(r),
        'hipervinculos',coalesce(hv.hipervinculos,'[]'::jsonb))
        ORDER BY p.latitud,p.longitud,p.altitud_respecto_suelo),'[]'::jsonb)
    INTO v_anclajes
    FROM punto_geoespacial p JOIN proyecta a USING (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    JOIN recurso_3d r USING (id_recurso)
    LEFT JOIN v_punto_hipervinculos hv
           ON (hv.nombre_estado,hv.nombre_municipio,hv.nombre_parroquia,hv.nombre_hito,hv.latitud,hv.longitud,hv.altitud_respecto_suelo)
            = (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)
    WHERE (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito)=(p_estado, p_municipio, p_parroquia, p_hito);
    RETURN v_anclajes;
END;
$$;

-- Qué hace: Edita la posición, el modelo y los enlaces de un punto.
/**
 * @brief Actualiza los parámetros, el recurso y los enlaces de un
 * anclaje.
 *
 * @param p_estado Nombre del estado al que pertenece el hito
 * (VARCHAR).
 * @param p_municipio Nombre del municipio al que pertenece el hito
 * (VARCHAR).
 * @param p_parroquia Nombre de la parroquia del hito (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @param p_latitud Latitud actual del punto (NUMERIC).
 * @param p_longitud Longitud actual del punto (NUMERIC).
 *
 * @param p_altitud Altitud actual respecto al suelo; no equivale a
 * la elevación absoluta (NUMERIC).
 *
 * @param p_parametros Objeto JSONB con los nuevos valores de
 * latitud, longitud, altitud_respecto_suelo, azimut, inclinacion,
 * rotacion, radio_activacion y escala_visualizacion (JSONB).
 * @param p_recurso Identificador del recurso tridimensional
 * asociado (INTEGER).
 * @param p_enlaces Arreglo de hipervínculos del anclaje (TEXT[]).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Identifica el punto por la clave del hito y sus
 * coordenadas actuales. Convierte p_parametros mediante
 * jsonb_populate_record() al tipo punto_geoespacial.
 *
 * Actualiza la latitud, longitud y altitud respecto al suelo, que
 * forman parte de la clave, además del azimut, inclinación,
 * rotación, radio de activación y escala de visualización. No
 * cambia el hito propietario.
 *
 * Las acciones referenciales de fase 02 gestionan el cambio de
 * clave. Después de comprobar FOUND, invoca fn_asociar_anclaje()
 * con las coordenadas nuevas para sustituir el recurso y los
 * hipervínculos.
 *
 * @exception P0002 (no_data_found): el anclaje no existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-13.3
 *
 * @see fn_administrador_actual, fn_asociar_anclaje
 */
CREATE PROCEDURE sp_modificar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC,p_parametros JSONB,p_recurso INTEGER,p_enlaces TEXT[])
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_punto punto_geoespacial%ROWTYPE;
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    v_punto := jsonb_populate_record(NULL::punto_geoespacial,p_parametros);
    -- Actualizar las coordenadas y los parámetros de visualización del punto.
    UPDATE punto_geoespacial SET latitud=v_punto.latitud,longitud=v_punto.longitud,
        altitud_respecto_suelo=v_punto.altitud_respecto_suelo,azimut=v_punto.azimut,inclinacion=v_punto.inclinacion,
        rotacion=v_punto.rotacion,radio_activacion=v_punto.radio_activacion,escala_visualizacion=v_punto.escala_visualizacion
    WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    PERFORM fn_asociar_anclaje(p_estado, p_municipio, p_parroquia, p_hito,v_punto.latitud,v_punto.longitud,v_punto.altitud_respecto_suelo,p_recurso,p_enlaces);
END;
$$;

-- Qué hace: Borra un punto de realidad aumentada sin borrar el modelo 3D.
/**
 * @brief Elimina un anclaje sin eliminar el recurso tridimensional
 * reutilizable.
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
 *
 * @param p_altitud Altitud del punto respecto al suelo; no equivale
 * a la elevación absoluta (NUMERIC).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Localiza el punto mediante su clave natural completa y
 * adquiere un bloqueo FOR UPDATE. Genera un error si el punto no
 * existe.
 *
 * Elimina primero la asociación de proyecta y después la fila de
 * punto_geoespacial. Las claves foráneas gestionan los
 * hipervínculos dependientes.
 *
 * No elimina la fila de recurso_3d, porque el mismo recurso puede
 * ser utilizado por otros puntos. La verificación diferida de RR-15
 * admite que el punto eliminado ya no exista.
 *
 * @exception P0002 (no_data_found): el anclaje no existe.
 *
 * @security Valida la identidad administrativa mediante
 * fn_administrador_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @transaction FOR UPDATE sobre el punto; las eliminaciones
 * participan en la misma transacción.
 *
 * @hu HU-13.4
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_anclaje(p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR, p_latitud NUMERIC, p_longitud NUMERIC, p_altitud NUMERIC)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de acceder a los datos.
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud) FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Anclaje inexistente' USING ERRCODE='no_data_found'; END IF;
    -- Retirar la proyección sin eliminar el recurso reutilizable.
    DELETE FROM proyecta WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
    -- Eliminar el punto; sus hipervínculos se eliminan en cascada.
    DELETE FROM punto_geoespacial WHERE (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) = (p_estado, p_municipio, p_parroquia, p_hito, p_latitud, p_longitud, p_altitud);
END;
$$;

-- ============================================================
-- Consulta de recursos 3D cercanos (HU-02)
-- ============================================================

-- Qué hace: Calcula la distancia horizontal en metros entre dos coordenadas.
/**
 * @brief Calcula la distancia horizontal entre dos coordenadas
 * geográficas.
 *
 * @param p_latitud_origen Latitud del origen, en grados (NUMERIC).
 * @param p_longitud_origen Longitud del origen, en grados
 * (NUMERIC).
 * @param p_latitud_destino Latitud del destino, en grados
 * (NUMERIC).
 * @param p_longitud_destino Longitud del destino, en grados
 * (NUMERIC).
 *
 * @return DOUBLE PRECISION; distancia en metros o NULL ante
 * parámetros nulos (STRICT).
 *
 * @pre Las coordenadas deben ser geográficas, válidas y finitas,
 * expresadas en grados decimales.
 *
 * @details Convierte las latitudes a radianes y calcula las
 * diferencias angulares de latitud y longitud. Utiliza aritmética
 * DOUBLE PRECISION.
 *
 * Aplica la fórmula de Haversine sobre una esfera de radio R = 6
 * 371 000 metros:
 *
 * a = sin²(delta_latitud / 2) + cos(latitud_origen) *
 * cos(latitud_destino) * sin²(delta_longitud / 2)
 *
 * d = 2 * R * asin(sqrt(a))
 *
 * Acota a al intervalo [0, 1] mediante greatest() y least() para
 * reducir errores de dominio debidos al redondeo, especialmente en
 * puntos antipodales.
 *
 * Se declara IMMUTABLE porque el resultado depende exclusivamente
 * de los argumentos. STRICT hace que el gestor devuelva NULL si
 * cualquiera de ellos es NULL. No considera elevaciones, vías ni
 * trayectorias reales.
 *
 * @security Función auxiliar de uso interno. Fija search_path a
 * pg_catalog, pg_temp y no consulta relaciones de negocio.
 *
 * @hu HU-02
 *
 * @note Requiere coordenadas geográficas válidas y finitas; no las
 * valida por sí misma.
 */
CREATE FUNCTION fn_distancia_horizontal_m(
    p_latitud_origen NUMERIC, p_longitud_origen NUMERIC,
    p_latitud_destino NUMERIC, p_longitud_destino NUMERIC
) RETURNS DOUBLE PRECISION
LANGUAGE plpgsql IMMUTABLE STRICT SET search_path = pg_catalog, pg_temp AS $$
DECLARE
    v_latitud_origen DOUBLE PRECISION := radians(p_latitud_origen::double precision);
    v_latitud_destino DOUBLE PRECISION := radians(p_latitud_destino::double precision);
    v_delta_latitud DOUBLE PRECISION := v_latitud_destino - v_latitud_origen;
    v_delta_longitud DOUBLE PRECISION := radians((p_longitud_destino - p_longitud_origen)::double precision);
    v_haversine DOUBLE PRECISION;
BEGIN
    -- Calcular la separación angular sobre una esfera.
    v_haversine := power(sin(v_delta_latitud / 2), 2)
        + cos(v_latitud_origen) * cos(v_latitud_destino) * power(sin(v_delta_longitud / 2), 2);

    -- Convertir a metros sin perder estabilidad por redondeo.
    RETURN 2 * 6371000 * asin(sqrt(greatest(0::double precision, least(1::double precision, v_haversine))));
END;
$$;

-- Qué hace: Devuelve los modelos 3D cuyos puntos están dentro del radio de activación del visitante.
/**
 * @brief Consulta recursos 3D dentro del radio de activación de sus
 * anclajes.
 *
 * @param p_latitud Latitud del origen, en grados (NUMERIC).
 * @param p_longitud Longitud del origen, en grados (NUMERIC).
 * @param p_elevacion Elevación geográfica absoluta, en metros
 * (NUMERIC).
 *
 * @return JSONB; arreglo ordenado por distancia y clave del punto,
 * con recurso e hipervínculos; [] si no hay coincidencias.
 *
 * @pre La cuenta actual debe corresponder a un visitante válido.
 *
 * @details Verifica la identidad transaccional del visitante
 * mediante fn_visitante_actual(). Rechaza coordenadas nulas,
 * latitudes fuera de [-90, 90], longitudes fuera de [-180, 180] y
 * elevaciones nulas o no finitas.
 *
 * Calcula la distancia horizontal desde el origen hasta las
 * coordenadas de cada punto_geoespacial mediante
 * fn_distancia_horizontal_m(). Incluye el punto si su distancia es
 * menor o igual a su propio radio_activacion.
 *
 * La distancia se mide al anclaje, no a la ubicación de referencia
 * del hito. La elevación absoluta del visitante se valida, pero no
 * interviene en el cálculo porque no comparte necesariamente
 * referencia vertical con la altitud respecto al suelo del punto.
 *
 * Une proyecta y recurso_3d mediante sus claves e incorpora los
 * enlaces mediante LEFT JOIN con v_punto_hipervinculos.
 *
 * Cada objeto del arreglo contiene los atributos del punto,
 * distancia_m, recurso e hipervinculos. Ordena por distancia
 * ascendente y, en caso de empate, por la clave completa del punto.
 * Si no encuentra coincidencias devuelve [].
 *
 * @exception 22023: posición nula, fuera de rango o elevación no
 * finita. 42501: la identidad no corresponde a un visitante.
 *
 * @security Valida la identidad del visitante mediante
 * fn_visitante_actual; SECURITY DEFINER y search_path fijo en
 * rutasvzla, pg_temp.
 *
 * @hu HU-02
 *
 * @restriction RR-3, RR-15, RR-78, RR-80, RR-81
 *
 * @note Referencia vertical pendiente: no se resta la elevación
 * absoluta de la altitud relativa al suelo; el radio se interpreta
 * provisionalmente en el plano horizontal.
 *
 * @see fn_visitante_actual, fn_distancia_horizontal_m,
 * v_punto_hipervinculos
 */
CREATE FUNCTION fn_recursos_3d_cercanos(
    p_latitud NUMERIC, p_longitud NUMERIC, p_elevacion NUMERIC
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cercanos JSONB;
BEGIN
    -- Verificar la identidad transaccional antes de consultar el catálogo.
    PERFORM fn_visitante_actual();

    -- Validar las coordenadas; NUMERIC admite NaN e infinitos.
    IF p_latitud IS NULL OR p_longitud IS NULL OR p_elevacion IS NULL
        OR p_latitud NOT BETWEEN -90 AND 90
        OR p_longitud NOT BETWEEN -180 AND 180
        OR p_elevacion::text IN ('NaN','Infinity','-Infinity') THEN
        RAISE EXCEPTION 'Posición de origen inválida' USING ERRCODE = '22023';
    END IF;

    -- Calcular la distancia al punto, no a la ubicación del hito.
    -- Evaluar cada radio individual antes de reunir sus recursos e hipervínculos.
    SELECT coalesce(jsonb_agg(
        to_jsonb(p) || jsonb_build_object(
            'distancia_m', fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud),
            'recurso', to_jsonb(r),
            'hipervinculos', coalesce(hv.hipervinculos,'[]'::jsonb)
        ) ORDER BY fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud),
            p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,
            p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo
    ),'[]'::jsonb)
    INTO v_cercanos
    FROM punto_geoespacial p
    JOIN proyecta a USING (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,
        latitud,longitud,altitud_respecto_suelo)
    JOIN recurso_3d r USING (id_recurso)
    LEFT JOIN v_punto_hipervinculos hv
           ON (hv.nombre_estado,hv.nombre_municipio,hv.nombre_parroquia,hv.nombre_hito,hv.latitud,hv.longitud,hv.altitud_respecto_suelo)
            = (p.nombre_estado,p.nombre_municipio,p.nombre_parroquia,p.nombre_hito,p.latitud,p.longitud,p.altitud_respecto_suelo)
    WHERE fn_distancia_horizontal_m(p_latitud,p_longitud,p.latitud,p.longitud) <= p.radio_activacion::double precision;
    RETURN v_cercanos;
END;
$$;