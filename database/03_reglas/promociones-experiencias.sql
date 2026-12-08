-- ============================================================
/**
 * @file database/03_reglas/promociones-experiencias.sql
 *
 * @author Valeria Loreto
 *
 * @brief Implementa la integridad, consulta y gestión de las ediciones
 * de experiencias turísticas y sus promociones.
 *
 * @spec SDD-AC-04
 *
 * @views
 * 1. v_ruta_para_experiencia
 * 2. v_ruta_paradas_experiencia
 * 3. v_experiencia_paradas
 * 4. v_experiencia_servicios
 *
 * @functions
 * 1. fn_verificar_experiencia
 * 2. tf_experiencia_vinculos
 * 3. tf_experiencias_de_ruta
 * 4. fn_rutas_para_promociones
 * 5. fn_experiencias_vigentes
 * 6. fn_actor_experiencias
 * 7. fn_opciones_experiencia
 * 8. fn_mis_experiencias
 * 9. fn_bloquear_experiencia_propia
 *
 * @procedures
 * 1. sp_registrar_experiencia
 * 2. sp_modificar_experiencia
 * 3. sp_eliminar_experiencia
 *
 * @triggers
 * 1. tg_experiencia_turistica_vinculos
 * 2. tg_promueve_vinculos
 * 3. tg_dirige_vinculos
 * 4. tg_transcurre_vinculos
 * 5. tg_incluye_vinculos
 * 6. tg_incluye_comercio_vinculos
 * 7. tg_conforma_experiencias
 * 8. tg_ruta_dinamica_experiencias
 * 9. tg_ruta_fija_experiencias
 *
 * @pre Las relaciones de experiencias, actores, rutas, hitos, comercios
 * y credenciales deben existir. Las rutinas de identidad deben estar
 * disponibles al ejecutar las operaciones.
 *
 * @note Implementa HU-18 y HU-32, además de RR-69, RR-70, RR-71,
 * RR-124, RR-125, RR-126 y RR-134. Los triggers de restricción
 * comprueban las asociaciones al final de la transacción, salvo
 * ejecución anticipada. Las vistas auxiliares de V11 descomponen las
 * consultas sin expresiones WITH ni subconsultas en SELECT o FROM.
 *
 * @security Las consultas de promociones resuelven la identidad del
 * visitante. La gestión de experiencias se limita al comercio promotor
 * o guía autenticado mediante filtros de pertenencia. Los privilegios
 * se establecen en la fase 04.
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

-- Qué hace: Revisa que la experiencia tenga promotor, guía y destinos válidos (RR-69 a RR-71, RR-124 a RR-126).
/**
 * @brief Comprueba la integridad de los vínculos obligatorios y los
 * destinos de una edición de experiencia turística.
 *
 * @restriction RR-69, RR-70, RR-71, RR-124, RR-125, RR-126.
 *
 * @param p_titulo Título de la experiencia (varchar).
 * @param p_fecha Fecha de activación que completa su clave natural
 * (date).
 *
 * @return void. No devuelve datos de negocio.
 *
 * @details Localiza la edición en experiencia_turistica y bloquea la
 * fila mediante FOR NO KEY UPDATE. Si ya no existe, termina sin
 * efectuar otras comprobaciones, permitiendo la eliminación coordinada
 * de sus asociaciones.
 *
 * Comprueba la existencia del comercio promotor (promueve), el guía
 * (dirige) y la ruta (transcurre), correspondientes a RR-69, RR-70 y
 * RR-71. Recupera la clave de la ruta en una variable del tipo
 * transcurre%ROWTYPE.
 *
 * Para RR-126, busca primero la ruta en ruta_fija. Si no la encuentra,
 * exige que exista en ruta_dinamica con visibilidad pública. FOR SHARE
 * protege la fila que acredita el tipo o la visibilidad frente a
 * cambios incompatibles concurrentes.
 *
 * Para RR-125, recorre incluye y verifica la pertenencia de cada hito a
 * la ruta mediante su clave completa en conforma. También bloquea las
 * asociaciones encontradas mediante FOR SHARE.
 *
 * Para RR-124, utiliza FOUND al terminar el bucle para determinar si se
 * recorrió algún hito. Si no hubo hitos, exige al menos un comercio en
 * incluye_comercio. Basta uno de los dos tipos de inclusión.
 *
 * @exception check_violation (23514) Si falta el promotor, guía o ruta;
 * si la ruta no es fija ni dinámica pública; si un hito no pertenece a
 * ella; o si no existe ningún hito ni comercio incluido.
 *
 * @transaction Los bloqueos pertenecen a la transacción del invocador.
 * La función no confirma cambios y puede ejecutarse desde triggers
 * diferidos.
 *
 * @security Función auxiliar con privilegios del invocador. Fija
 * search_path a rutasvzla, pg_temp.
 *
 * @see tf_experiencia_vinculos
 * @see tf_experiencias_de_ruta
 */
CREATE FUNCTION fn_verificar_experiencia(p_titulo varchar, p_fecha date) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    ruta transcurre%ROWTYPE;
    hito_incluido incluye%ROWTYPE;
BEGIN
    PERFORM FROM experiencia_turistica WHERE titulo=p_titulo AND fecha_activacion=p_fecha FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- RR-69, RR-70 y RR-71
    IF NOT EXISTS (SELECT FROM promueve WHERE titulo=p_titulo AND fecha_activacion=p_fecha) THEN
        RAISE EXCEPTION 'RR-69: falta el comercio promotor' USING ERRCODE='23514';
    END IF;
    IF NOT EXISTS (SELECT FROM dirige WHERE titulo=p_titulo AND fecha_activacion=p_fecha) THEN
        RAISE EXCEPTION 'RR-70: falta el guía' USING ERRCODE='23514';
    END IF;
    SELECT * INTO ruta FROM transcurre WHERE titulo=p_titulo AND fecha_activacion=p_fecha;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'RR-71: falta la ruta' USING ERRCODE='23514';
    END IF;

    -- RR-126. Mantener bloqueada la fila que acredita el tipo o visibilidad de la ruta.
    PERFORM FROM ruta_fija WHERE (nombre_estado,nombre_municipio,nombre_ruta) =
        (ruta.nombre_estado,ruta.nombre_municipio,ruta.nombre_ruta) FOR SHARE;
    IF NOT FOUND THEN
        PERFORM FROM ruta_dinamica WHERE (nombre_estado,nombre_municipio,nombre_ruta) =
            (ruta.nombre_estado,ruta.nombre_municipio,ruta.nombre_ruta) AND visibilidad='pública' FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'RR-126: la ruta debe ser fija o dinámica pública' USING ERRCODE='23514';
        END IF;
    END IF;

    -- RR-125. Proteger también la pertenencia de cada hito a esa ruta.
    FOR hito_incluido IN SELECT * FROM incluye WHERE titulo=p_titulo AND fecha_activacion=p_fecha LOOP
        PERFORM FROM conforma WHERE (estado_ruta,municipio_ruta,nombre_ruta) =
            (ruta.nombre_estado,ruta.nombre_municipio,ruta.nombre_ruta)
            AND (estado_hito,municipio_hito,parroquia_hito,nombre_hito) =
            (hito_incluido.nombre_estado,hito_incluido.nombre_municipio,
             hito_incluido.nombre_parroquia,hito_incluido.nombre_hito) FOR SHARE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'RR-125: el hito debe pertenecer a la ruta' USING ERRCODE='23514';
        END IF;
    END LOOP;
    -- FOUND indica si el bucle anterior encontró algún hito.
    IF NOT FOUND AND NOT EXISTS (SELECT FROM incluye_comercio WHERE titulo=p_titulo AND fecha_activacion=p_fecha) THEN
        RAISE EXCEPTION 'RR-124: falta un hito o un comercio incluido' USING ERRCODE='23514';
    END IF;
END;
$$;

-- Qué hace: Anota qué experiencias revisar cuando cambian sus vínculos.
/**
 * @brief Determina qué ediciones deben verificarse después de modificar
 * una relación de experiencias.
 *
 * @return trigger. Retorna NULL; los triggers asociados son AFTER y no
 * sustituyen la fila afectada.
 *
 * @details En UPDATE y DELETE utiliza OLD para comprobar la edición
 * anterior. En INSERT utiliza NEW; en UPDATE comprueba además NEW
 * cuando cambia la clave compuesta por título y fecha de activación.
 *
 * IS DISTINCT FROM permite comparar la clave anterior y la nueva sin
 * depender de la semántica ordinaria de igualdad con NULL. La
 * comprobación se delega a fn_verificar_experiencia(), que consulta el
 * estado existente al ejecutarse.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_experiencia
 */
CREATE FUNCTION tf_experiencia_vinculos() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        PERFORM fn_verificar_experiencia(OLD.titulo, OLD.fecha_activacion);
    END IF;
    IF TG_OP='INSERT' OR (TG_OP='UPDATE' AND (OLD.titulo,OLD.fecha_activacion)
        IS DISTINCT FROM (NEW.titulo,NEW.fecha_activacion)) THEN
        PERFORM fn_verificar_experiencia(NEW.titulo, NEW.fecha_activacion);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en experiencia_turistica: anota qué experiencias revisar cuando cambian sus vínculos; se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en la
 * edición base.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a experiencia_turistica y delega la identificación
 * de las ediciones afectadas en tf_experiencia_vinculos(). La función
 * de disparo considera OLD y NEW según el evento y el cambio de clave
 * de la edición.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencia_vinculos
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_experiencia_turistica_vinculos
AFTER INSERT OR UPDATE OR DELETE ON experiencia_turistica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- Qué hace: Al insertar, modificar o borrar en promueve: anota qué experiencias revisar cuando cambian sus vínculos; se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en la
 * asociación con el comercio promotor.
 *
 * @restriction RR-69.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a promueve y delega la identificación de las
 * ediciones afectadas en tf_experiencia_vinculos(). La función de
 * disparo considera OLD y NEW según el evento y el cambio de clave de
 * la edición.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencia_vinculos
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_promueve_vinculos
AFTER INSERT OR UPDATE OR DELETE ON promueve
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- Qué hace: Al insertar, modificar o borrar en dirige: anota qué experiencias revisar cuando cambian sus vínculos; se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en la
 * asociación con el guía.
 *
 * @restriction RR-70.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a dirige y delega la identificación de las
 * ediciones afectadas en tf_experiencia_vinculos(). La función de
 * disparo considera OLD y NEW según el evento y el cambio de clave de
 * la edición.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencia_vinculos
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_dirige_vinculos
AFTER INSERT OR UPDATE OR DELETE ON dirige
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- Qué hace: Al insertar, modificar o borrar en transcurre: anota qué experiencias revisar cuando cambian sus vínculos; se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en la
 * asociación con la ruta.
 *
 * @restriction RR-71, RR-125, RR-126.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a transcurre y delega la identificación de las
 * ediciones afectadas en tf_experiencia_vinculos(). La función de
 * disparo considera OLD y NEW según el evento y el cambio de clave de
 * la edición.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencia_vinculos
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_transcurre_vinculos
AFTER INSERT OR UPDATE OR DELETE ON transcurre
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- Qué hace: Al insertar, modificar o borrar en incluye: anota qué experiencias revisar cuando cambian sus vínculos; se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en los
 * hitos incluidos.
 *
 * @restriction RR-124, RR-125.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a incluye y delega la identificación de las
 * ediciones afectadas en tf_experiencia_vinculos(). La función de
 * disparo considera OLD y NEW según el evento y el cambio de clave de
 * la edición.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencia_vinculos
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_incluye_vinculos
AFTER INSERT OR UPDATE OR DELETE ON incluye
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- Qué hace: Al insertar, modificar o borrar en incluye_comercio: anota qué experiencias revisar cuando cambian sus vínculos; se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en los
 * comercios incluidos.
 *
 * @restriction RR-124.
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a incluye_comercio y delega la identificación de
 * las ediciones afectadas en tf_experiencia_vinculos(). La función de
 * disparo considera OLD y NEW según el evento y el cambio de clave de
 * la edición.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencia_vinculos
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_incluye_comercio_vinculos
AFTER INSERT OR UPDATE OR DELETE ON incluye_comercio
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencia_vinculos();

-- Qué hace: Revisa las experiencias de una ruta si cambia su composición (RR-125, RR-126).
/**
 * @brief Revalida las experiencias vinculadas a una ruta cuya
 * composición o clasificación ha cambiado.
 *
 * @restriction RR-125, RR-126.
 *
 * @return trigger. Retorna NULL para los triggers AFTER asociados.
 *
 * @details Distingue mediante TG_TABLE_NAME si el evento procede de
 * conforma o de una especialización de ruta. Recupera de OLD los
 * atributos territoriales correspondientes y el nombre de la ruta.
 *
 * Consulta transcurre para localizar las ediciones vinculadas a esa
 * clave anterior. Las recorre en orden de título y fecha de activación
 * y delega cada validación en fn_verificar_experiencia().
 *
 * @note Evita que las reglas de pertenencia de hitos y de tipo o
 * visibilidad de ruta se comprueben únicamente al registrar la
 * experiencia. No recorre otras rutas no vinculadas a la clave
 * anterior.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_experiencia
 */
CREATE FUNCTION tf_experiencias_de_ruta() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    estado varchar;
    municipio varchar;
    experiencia record;
BEGIN
    IF TG_TABLE_NAME='conforma' THEN
        estado := OLD.estado_ruta;
        municipio := OLD.municipio_ruta;
    ELSE
        estado := OLD.nombre_estado;
        municipio := OLD.nombre_municipio;
    END IF;
    FOR experiencia IN SELECT titulo,fecha_activacion FROM transcurre
        WHERE (nombre_estado,nombre_municipio,nombre_ruta)=(estado,municipio,OLD.nombre_ruta)
        ORDER BY titulo,fecha_activacion LOOP
        PERFORM fn_verificar_experiencia(experiencia.titulo,experiencia.fecha_activacion);
    END LOOP;
    RETURN NULL;
END;
$$;

-- Qué hace: Al modificar o borrar en conforma: revisa las experiencias de una ruta si cambia su composición (RR-125, RR-126); se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en la
 * pertenencia de los hitos a la ruta.
 *
 * @restriction RR-125.
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a conforma y delega la identificación de las
 * ediciones afectadas en tf_experiencias_de_ruta(). Revalida las
 * experiencias que utilizan la clave anterior de la ruta.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencias_de_ruta
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_conforma_experiencias
AFTER UPDATE OR DELETE ON conforma
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

-- Qué hace: Al modificar o borrar en ruta_dinamica: revisa las experiencias de una ruta si cambia su composición (RR-125, RR-126); se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en el
 * tipo o la visibilidad de la ruta dinámica.
 *
 * @restriction RR-126.
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a ruta_dinamica y delega la identificación de las
 * ediciones afectadas en tf_experiencias_de_ruta(). Revalida las
 * experiencias que utilizan la clave anterior de la ruta.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencias_de_ruta
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_ruta_dinamica_experiencias
AFTER UPDATE OR DELETE ON ruta_dinamica
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

-- Qué hace: Al modificar o borrar en ruta_fija: revisa las experiencias de una ruta si cambia su composición (RR-125, RR-126); se comprueba al COMMIT.
/**
 * @brief Programa la comprobación de experiencias ante cambios en la
 * especialización de la ruta fija.
 *
 * @restriction RR-126.
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED.
 * @granularity FOR EACH ROW.
 *
 * @details Se asocia a ruta_fija y delega la identificación de las
 * ediciones afectadas en tf_experiencias_de_ruta(). Revalida las
 * experiencias que utilizan la clave anterior de la ruta.
 *
 * @note Al ser un trigger de restricción inicialmente diferido, permite
 * completar operaciones relacionadas dentro de una misma transacción.
 * La comprobación ocurre al confirmar o antes si se fuerza mediante SET
 * CONSTRAINTS. No sustituye las claves foráneas ni las demás
 * restricciones declarativas.
 *
 * @see tf_experiencias_de_ruta
 * @see fn_verificar_experiencia
 */
CREATE CONSTRAINT TRIGGER tg_ruta_fija_experiencias
AFTER UPDATE OR DELETE ON ruta_fija
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_experiencias_de_ruta();

-- Qué hace: Lista las rutas que pueden mostrar promociones al visitante (RR-126).
/**
 * @brief Recupera las rutas que pueden ofrecer promociones al
 * visitante.
 *
 * @restriction RR-126.
 *
 * @return TABLE (nombre_estado varchar, nombre_municipio varchar,
 * nombre_ruta varchar). Cada fila representa la clave natural de una
 * ruta candidata.
 *
 * @details Comprueba la identidad mediante fn_visitante_actual().
 * Combina con UNION ALL las rutas fijas y las rutas dinámicas cuya
 * visibilidad es pública. No consulta las ediciones de experiencia ni
 * exige que haya promociones vigentes.
 *
 * @note Implementa la selección inicial de rutas de HU-32. Una ruta
 * candidata puede no contener ninguna experiencia disponible. La
 * consulta de vigencia se realiza por separado.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. La fase 04
 * concede EXECUTE a rol_visitante.
 *
 * @see fn_visitante_actual
 * @see fn_experiencias_vigentes
 */
CREATE FUNCTION fn_rutas_para_promociones()
RETURNS TABLE (nombre_estado varchar, nombre_municipio varchar, nombre_ruta varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY
        SELECT f.nombre_estado, f.nombre_municipio, f.nombre_ruta FROM ruta_fija f
        UNION ALL
        SELECT d.nombre_estado, d.nombre_municipio, d.nombre_ruta FROM ruta_dinamica d
        WHERE d.visibilidad='pública';
END;
$$;

-- Qué hace: Lista las promociones vigentes de una ruta (RR-126).
/**
 * @brief Consulta las promociones vigentes asociadas a la ruta
 * seleccionada por el visitante.
 *
 * @param p_estado Estado de origen de la ruta (varchar).
 * @param p_municipio Municipio de origen de la ruta (varchar).
 * @param p_ruta Nombre de la ruta turística (varchar).
 *
 * @return TABLE con los siguientes atributos:
 * - titulo: Título de la experiencia.
 * - fecha_activacion: Fecha inicial de la edición.
 * - descripcion: Descripción de la oferta.
 * - precio_total: Precio registrado de la experiencia.
 * - porcentaje_descuento: Descuento registrado.
 * - cupo_maximo: Capacidad máxima indicada por la edición.
 * - codigo_promocional: Código de promoción registrado.
 *
 * @details Resuelve la identidad del visitante y une transcurre con
 * experiencia_turistica mediante la clave de la edición. Filtra por la
 * clave completa de la ruta solicitada.
 *
 * Obtiene la fecha actual de Venezuela mediante CURRENT_TIMESTAMP AT
 * TIME ZONE 'America/Caracas'. BETWEEN incluye tanto la fecha de
 * activación como la fecha de vencimiento.
 *
 * Ordena por título y fecha de activación. Si no hay coincidencias,
 * devuelve un conjunto vacío.
 *
 * @note Implementa HU-32. La vigencia temporal no equivale a
 * disponibilidad de una reserva ni calcula los cupos restantes. La
 * función no comprueba de forma independiente la visibilidad de la
 * ruta; RR-126 se controla mediante las restricciones de las
 * experiencias.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. Comprueba
 * la identidad del visitante antes de consultar. La fase 04 concede
 * EXECUTE a rol_visitante.
 *
 * @see fn_visitante_actual
 * @see fn_rutas_para_promociones
 * @see fn_verificar_experiencia
 */
CREATE FUNCTION fn_experiencias_vigentes(p_estado varchar, p_municipio varchar, p_ruta varchar)
RETURNS TABLE (titulo varchar, fecha_activacion date, descripcion text, precio_total numeric,
               porcentaje_descuento numeric, cupo_maximo integer, codigo_promocional varchar)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_visitante_actual();
    RETURN QUERY
        SELECT e.titulo, e.fecha_activacion, e.descripcion, e.precio_total,
               e.porcentaje_descuento, e.cupo_maximo, e.codigo_promocional
        FROM transcurre AS t JOIN experiencia_turistica AS e USING (titulo,fecha_activacion)
        WHERE (t.nombre_estado,t.nombre_municipio,t.nombre_ruta)=(p_estado,p_municipio,p_ruta)
          AND (CURRENT_TIMESTAMP AT TIME ZONE 'America/Caracas')::date BETWEEN e.fecha_activacion AND e.fecha_vencimiento
        ORDER BY e.titulo, e.fecha_activacion;
END;
$$;

-- Qué hace: Devuelve si la sesión es un comercio o un guía que gestiona experiencias.
/**
 * @brief Resuelve la identidad del comercio promotor o del guía que
 * opera sobre experiencias.
 *
 * @param[out] rif RIF jurídico del comercio autenticado (varchar).
 *
 * @param[out] rtn Registro turístico nacional del guía autenticado
 * (varchar).
 *
 * @param[out] licencia Código de licencia que completa la clave del
 * guía (varchar).
 *
 * @return record con los tres parámetros de salida. La identidad
 * correspondiente al otro tipo de actor permanece NULL.
 *
 * @details Examina current_setting('role') para identificar el rol
 * efectivo solicitado por la aplicación. Para rol_comercio obtiene el
 * RIF mediante fn_comercio_actual(). Para rol_guia recupera RTN y
 * licencia mediante fn_guia_actual().
 *
 * SELECT INTO STRICT exige exactamente una fila en la resolución del
 * guía. No acepta un RIF, RTN ni licencia proporcionados por el cliente
 * como prueba de identidad.
 *
 * @exception insufficient_privilege (42501) Si el rol no corresponde a
 * comercio o guía. Los errores de las funciones de identidad también
 * pueden propagarse.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. El rol
 * distingue el tipo de actor y las funciones de identidad resuelven su
 * cuenta lógica.
 *
 * @note Es la frontera auxiliar de identidad utilizada por HU-18 y
 * RP-2; las rutinas que la invocan aplican sus propios filtros de
 * pertenencia.
 *
 * @see fn_comercio_actual
 * @see fn_guia_actual
 */
CREATE FUNCTION fn_actor_experiencias(OUT rif varchar, OUT rtn varchar, OUT licencia varchar)
RETURNS record LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    CASE current_setting('role')
        WHEN 'rol_comercio' THEN rif := fn_comercio_actual();
        WHEN 'rol_guia' THEN SELECT g.rtn, g.codigo_licencia INTO STRICT rtn, licencia FROM fn_guia_actual() g;
        ELSE RAISE EXCEPTION 'Se requiere un comercio o un guía' USING ERRCODE='42501';
    END CASE;
END;
$$;

/**
 * @brief Identifica las rutas habilitadas para asociar nuevas
 * experiencias.
 *
 * @restriction RR-126.
 *
 * @details Proyecta la clave natural de ruta_fija y la une mediante
 * UNION ALL con las claves de ruta_dinamica cuya visibilidad es
 * pública. No consulta experiencias existentes.
 *
 * @note Proporciona el catálogo de selección utilizado en V11. Las
 * comprobaciones de integridad al guardar corresponden a
 * fn_verificar_experiencia().
 *
 * @security Vista convencional de uso interno, sin concesiones directas
 * a los actores en la fase 04. No constituye por sí sola una frontera
 * de autorización.
 *
 * @see fn_opciones_experiencia
 */
CREATE VIEW v_ruta_para_experiencia AS
SELECT nombre_estado,nombre_municipio,nombre_ruta FROM ruta_fija
UNION ALL
SELECT nombre_estado,nombre_municipio,nombre_ruta FROM ruta_dinamica WHERE visibilidad='pública';

/**
 * @brief Agrupa los hitos de cada ruta turística en su orden de visita.
 *
 * @details Agrupa conforma por estado_ruta, municipio_ruta y
 * nombre_ruta. Construye stops mediante jsonb_agg de arreglos con la
 * estructura [estado_hito, municipio_hito, parroquia_hito,
 * nombre_hito].
 *
 * El ORDER BY de la agregación conserva el atributo orden de la ruta.
 * No incorpora las paradas de transporte de usa: el nombre stops
 * representa aquí hitos patrimoniales seleccionables.
 *
 * @note Permite recuperar las opciones de hitos mediante LEFT JOIN sin
 * multiplicar las filas de las rutas. Una ruta sin hitos no produce un
 * grupo; el consumidor representa esa ausencia con un arreglo vacío.
 *
 * @security Vista convencional de uso interno, sin concesiones directas
 * a los actores en la fase 04. No constituye por sí sola una frontera
 * de autorización.
 *
 * @see fn_opciones_experiencia
 */
CREATE VIEW v_ruta_paradas_experiencia AS
SELECT c.estado_ruta,c.municipio_ruta,c.nombre_ruta,
    jsonb_agg(jsonb_build_array(c.estado_hito,c.municipio_hito,c.parroquia_hito,c.nombre_hito) ORDER BY c.orden) AS stops
FROM conforma c
GROUP BY c.estado_ruta,c.municipio_ruta,c.nombre_ruta;

/**
 * @brief Agrupa los hitos incluidos en cada edición de experiencia.
 *
 * @details Consulta incluye y agrupa por titulo y fecha_activacion.
 * Cada elemento de stops es un arreglo JSONB [nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito]. Ordena los
 * elementos por esa clave territorial y nominal, no por la secuencia de
 * la ruta.
 *
 * @note Se utiliza en V11 para incorporar los hitos seleccionados sin
 * repetir filas de experiencia. La pertenencia a la ruta se controla
 * mediante RR-125, fuera de esta vista.
 *
 * @security Vista convencional de uso interno, sin concesiones directas
 * a los actores en la fase 04. No constituye por sí sola una frontera
 * de autorización.
 *
 * @see fn_mis_experiencias
 * @see fn_verificar_experiencia
 */
CREATE VIEW v_experiencia_paradas AS
SELECT i.titulo,i.fecha_activacion,
    jsonb_agg(jsonb_build_array(i.nombre_estado,i.nombre_municipio,i.nombre_parroquia,i.nombre_hito)
        ORDER BY i.nombre_estado,i.nombre_municipio,i.nombre_parroquia,i.nombre_hito) AS stops
FROM incluye i
GROUP BY i.titulo,i.fecha_activacion;

/**
 * @brief Agrupa las denominaciones de los comercios incluidos por
 * edición.
 *
 * @details Une incluye_comercio con comercio mediante rif_juridico.
 * Agrupa por titulo y fecha_activacion y construye services mediante
 * jsonb_agg de las razones sociales, ordenadas por ese mismo atributo.
 *
 * @note El resultado contiene denominaciones comerciales y no los RIF
 * utilizados para registrar las inclusiones. No aplica DISTINCT;
 * conserva las ocurrencias resultantes de la unión. Permite recuperar
 * los servicios con LEFT JOIN sin multiplicar las filas de experiencia.
 *
 * @security Vista convencional de uso interno, sin concesiones directas
 * a los actores en la fase 04. No constituye por sí sola una frontera
 * de autorización.
 *
 * @see fn_mis_experiencias
 */
CREATE VIEW v_experiencia_servicios AS
SELECT i.titulo,i.fecha_activacion,jsonb_agg(s.razon_social ORDER BY s.razon_social) AS services
FROM incluye_comercio i JOIN comercio s USING(rif_juridico)
GROUP BY i.titulo,i.fecha_activacion;

-- Qué hace: Devuelve las listas que necesita el formulario de experiencias.
/**
 * @brief Construye los catálogos y la identidad propia requeridos por
 * el formulario de experiencias.
 *
 * @return JSONB con las siguientes propiedades:
 * - ownMerchant: RIF del comercio actual o NULL.
 * - ownGuide: Arreglo [RTN, licencia] del guía actual o NULL.
 * - merchants: Arreglo de objetos con id (RIF) y name (razón social).
 * - guides: Arreglo de claves [RTN, licencia].
 * - routes: Arreglo de objetos con key (clave de ruta) y stops (claves
 * de sus hitos).
 *
 * @details Resuelve la identidad del actor. Construye por separado los
 * catálogos de comercio y guía, ordenando por razón social y por clave
 * del guía, respectivamente.
 *
 * Recupera las rutas admitidas mediante v_ruta_para_experiencia y
 * agrega los hitos mediante LEFT JOIN con v_ruta_paradas_experiencia.
 * COALESCE representa la ausencia de registros con arreglos JSONB
 * vacíos, incluyendo las rutas sin hitos.
 *
 * @note Contrato de opciones de V11. Los catálogos no se restringen al
 * comercio o guía actual: sirven para seleccionar la contraparte y las
 * inclusiones. No autorizan por sí mismos el registro de una
 * experiencia.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad se obtiene mediante fn_actor_experiencias(), sin recibir
 * el identificador del actor autenticado como parámetro de
 * autorización. La fase 04 concede EXECUTE a rol_comercio y rol_guia.
 *
 * @see fn_actor_experiencias
 * @see v_ruta_para_experiencia
 * @see v_ruta_paradas_experiencia
 * @see sp_registrar_experiencia
 */
CREATE FUNCTION fn_opciones_experiencia() RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    actor record;
    comercios jsonb;
    guias jsonb;
    rutas jsonb;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    SELECT COALESCE(jsonb_agg(jsonb_build_object('id',rif_juridico,'name',razon_social) ORDER BY razon_social),'[]'::jsonb)
    INTO comercios FROM comercio;
    SELECT COALESCE(jsonb_agg(jsonb_build_array(rtn,codigo_licencia) ORDER BY rtn,codigo_licencia),'[]'::jsonb)
    INTO guias FROM guia;
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'key',jsonb_build_array(r.nombre_estado,r.nombre_municipio,r.nombre_ruta),
        'stops',COALESCE(p.stops,'[]'::jsonb))
        ORDER BY r.nombre_estado,r.nombre_municipio,r.nombre_ruta),'[]'::jsonb)
    INTO rutas
    FROM v_ruta_para_experiencia r
    LEFT JOIN v_ruta_paradas_experiencia p
        ON (p.estado_ruta,p.municipio_ruta,p.nombre_ruta)=(r.nombre_estado,r.nombre_municipio,r.nombre_ruta);
    RETURN jsonb_build_object(
        'ownMerchant',actor.rif,
        'ownGuide',CASE WHEN actor.rtn IS NOT NULL THEN jsonb_build_array(actor.rtn,actor.licencia) END,
        'merchants',comercios,
        'guides',guias,
        'routes',rutas);
END;
$$;

-- Qué hace: Lista las experiencias del comercio o guía de la sesión.
/**
 * @brief Consulta las ediciones de experiencia en las que participa el
 * comercio promotor o guía autenticado.
 *
 * @return SETOF JSONB. Cada objeto contiene los atributos de
 * experiencia_turistica y las propiedades merchant (razón social),
 * guide (clave del guía), route (clave de ruta), stops (hitos
 * incluidos) y services (denominaciones comerciales).
 *
 * @details Une experiencia_turistica con promueve, comercio, dirige y
 * transcurre para recuperar los vínculos obligatorios. Incorpora las
 * agregaciones de hitos y comercios mediante LEFT JOIN, sustituyendo su
 * ausencia por arreglos vacíos.
 *
 * Utiliza to_jsonb(e) y el operador || para incorporar las propiedades
 * de presentación. Restringe las ediciones a aquellas cuyo promotor
 * tiene el RIF del actor o cuyo guía coincide con su RTN y licencia.
 *
 * Ordena por fecha de activación descendente y título. Si el actor no
 * tiene ediciones asociadas, devuelve un conjunto vacío.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad se obtiene mediante fn_actor_experiencias(), sin recibir
 * el identificador del actor autenticado como parámetro de
 * autorización. El filtro de pertenencia se aplica a cada edición. La
 * fase 04 concede EXECUTE a rol_comercio y rol_guia.
 *
 * @see fn_actor_experiencias
 * @see v_experiencia_paradas
 * @see v_experiencia_servicios
 */
CREATE FUNCTION fn_mis_experiencias() RETURNS SETOF jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    RETURN QUERY SELECT to_jsonb(e) || jsonb_build_object(
        'merchant',c.razon_social,'guide',jsonb_build_array(d.rtn,d.codigo_licencia),
        'route',jsonb_build_array(t.nombre_estado,t.nombre_municipio,t.nombre_ruta),
        'stops',COALESCE(x.stops,'[]'::jsonb),
        'services',COALESCE(sv.services,'[]'::jsonb))
        FROM experiencia_turistica e JOIN promueve p USING(titulo,fecha_activacion)
        JOIN comercio c USING(rif_juridico) JOIN dirige d USING(titulo,fecha_activacion)
        JOIN transcurre t USING(titulo,fecha_activacion)
        LEFT JOIN v_experiencia_paradas x ON (x.titulo,x.fecha_activacion)=(e.titulo,e.fecha_activacion)
        LEFT JOIN v_experiencia_servicios sv ON (sv.titulo,sv.fecha_activacion)=(e.titulo,e.fecha_activacion)
        WHERE p.rif_juridico=actor.rif OR (d.rtn,d.codigo_licencia)=(actor.rtn,actor.licencia)
        ORDER BY e.fecha_activacion DESC,e.titulo;
END;
$$;

-- Qué hace: Registra una experiencia turística propia con lo que incluye.
/**
 * @brief Registra una edición de experiencia turística junto con sus
 * asociaciones obligatorias y sus inclusiones.
 *
 * @param p_titulo Título de la edición (varchar).
 * @param p_inicio Fecha de activación de la edición (date).
 * @param p_fin Fecha de vencimiento de la edición (date).
 * @param p_descripcion Descripción de la experiencia (text).
 * @param p_precio Precio total de la experiencia (numeric).
 * @param p_cupo Cupo máximo por grupo indicado para la edición
 * (integer).
 * @param p_descuento Porcentaje de descuento registrado (numeric).
 * @param p_codigo Código promocional registrado (varchar).
 * @param p_promotor RIF jurídico del comercio promotor (varchar).
 * @param p_guia Arreglo JSONB [RTN, código de licencia] del guía.
 * @param p_ruta Arreglo JSONB [estado, municipio, nombre de ruta].
 * @param p_hitos Arreglo JSONB de claves [estado, municipio, parroquia,
 * hito].
 * @param p_servicios Arreglo JSONB de RIF jurídicos de comercios
 * incluidos.
 *
 * @pre La cuenta actual debe corresponder a un comercio o guía. Los
 * identificadores referenciados deben satisfacer las restricciones del
 * modelo.
 *
 * @details Resuelve el actor mediante fn_actor_experiencias(). Si es
 * comercio, exige que p_promotor coincida con su RIF; si es guía, exige
 * que p_guia coincida con el arreglo de su propia clave. IS DISTINCT
 * FROM permite rechazar también una identidad ausente.
 *
 * Inserta la edición en experiencia_turistica y sus asociaciones en
 * promueve, dirige y transcurre. Extrae las claves posicionales de los
 * arreglos mediante ->>.
 *
 * Utiliza jsonb_array_elements para convertir los arreglos de hitos en
 * filas de incluye y jsonb_array_elements_text para convertir los RIF
 * en filas de incluye_comercio.
 *
 * @exception insufficient_privilege (42501) Si el actor intenta
 * registrar una edición en la que no participa con su identidad
 * correspondiente.
 *
 * @transaction Las inserciones forman parte de la transacción del
 * invocador. Los triggers diferidos comprueban las participaciones y
 * destinos al finalizar la transacción, salvo ejecución anticipada de
 * las restricciones.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad se obtiene mediante fn_actor_experiencias(), sin recibir
 * el identificador del actor autenticado como parámetro de
 * autorización. No sustituye las comprobaciones de FK, CHECK y triggers
 * por validaciones de aplicación.
 *
 * @note Implementa el alta administrativa de experiencias de HU-18 para
 * comercios y guías.
 *
 * @see fn_actor_experiencias
 * @see fn_verificar_experiencia
 */
CREATE PROCEDURE sp_registrar_experiencia(
    p_titulo varchar, p_inicio date, p_fin date, p_descripcion text, p_precio numeric,
    p_cupo integer, p_descuento numeric, p_codigo varchar, p_promotor varchar,
    p_guia jsonb, p_ruta jsonb, p_hitos jsonb, p_servicios jsonb
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    IF (actor.rif IS NOT NULL AND p_promotor IS DISTINCT FROM actor.rif)
       OR (actor.rtn IS NOT NULL AND p_guia IS DISTINCT FROM jsonb_build_array(actor.rtn,actor.licencia)) THEN
        RAISE EXCEPTION 'Solo puedes registrar tus propias experiencias' USING ERRCODE='42501';
    END IF;
    INSERT INTO experiencia_turistica VALUES
        (p_titulo,p_inicio,p_descripcion,p_precio,p_cupo,p_descuento,p_fin,p_codigo);
    INSERT INTO promueve VALUES (p_titulo,p_inicio,p_promotor);
    INSERT INTO dirige VALUES (p_titulo,p_inicio,p_guia->>0,p_guia->>1);
    INSERT INTO transcurre VALUES (p_titulo,p_inicio,p_ruta->>0,p_ruta->>1,p_ruta->>2);
    INSERT INTO incluye SELECT p_titulo,p_inicio,h->>0,h->>1,h->>2,h->>3 FROM jsonb_array_elements(p_hitos) h;
    INSERT INTO incluye_comercio SELECT p_titulo,p_inicio,rif FROM jsonb_array_elements_text(p_servicios) rif;
END;
$$;

-- Qué hace: Comprueba que la experiencia sea de la sesión y la bloquea antes de editarla o borrarla.
/**
 * @brief Verifica la pertenencia de una edición al actor autenticado y
 * bloquea los registros necesarios antes de modificarla o eliminarla.
 *
 * @param p_titulo Título de la experiencia turística (varchar).
 * @param p_inicio Fecha de activación de la edición (date).
 *
 * @return void. Si la edición no está disponible para el actor, produce
 * una excepción.
 *
 * @details Resuelve la identidad del actor. Une experiencia_turistica
 * con promueve y dirige mediante la clave de la edición y exige que el
 * RIF del promotor o la clave compuesta del guía coincidan con su
 * identidad.
 *
 * FOR UPDATE OF e bloquea la fila de la edición para proteger la
 * operación posterior. FOR SHARE OF p,d protege los vínculos de
 * pertenencia frente a modificaciones incompatibles concurrentes.
 *
 * @exception insufficient_privilege (42501) Si no existe una edición
 * que cumpla simultáneamente la clave solicitada y el filtro de
 * pertenencia. No distingue públicamente entre inexistencia y falta de
 * autorización.
 *
 * @transaction Los bloqueos se conservan en la transacción del
 * invocador. La función no modifica ni confirma datos.
 *
 * @security Función auxiliar con privilegios del invocador. Fija
 * search_path a rutasvzla, pg_temp. La autorización de la edición se
 * comprueba dentro de la función.
 *
 * @note Auxiliar de HU-18.3 y HU-18.4.
 *
 * @see fn_actor_experiencias
 * @see sp_modificar_experiencia
 * @see sp_eliminar_experiencia
 */
CREATE FUNCTION fn_bloquear_experiencia_propia(p_titulo varchar, p_inicio date) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    PERFORM 1 FROM experiencia_turistica e
        JOIN promueve p USING (titulo,fecha_activacion)
        JOIN dirige d USING (titulo,fecha_activacion)
        WHERE (e.titulo,e.fecha_activacion)=(p_titulo,p_inicio)
          AND (p.rif_juridico=actor.rif OR (d.rtn,d.codigo_licencia)=(actor.rtn,actor.licencia))
        FOR UPDATE OF e FOR SHARE OF p,d;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La experiencia ya no está disponible para esta cuenta' USING ERRCODE='42501';
    END IF;
END;
$$;

-- Qué hace: Edita una experiencia propia sin dejar fuera credenciales ya vendidas (RR-134).
/**
 * @brief Actualiza los atributos de una edición propia sin excluir las
 * credenciales ya asociadas.
 *
 * @restriction RR-134.
 *
 * @param p_original Título anterior que identifica la edición
 * (varchar).
 * @param p_fecha_original Fecha de activación anterior (date).
 * @param p_titulo Título de la edición (varchar).
 * @param p_inicio Fecha de activación de la edición (date).
 * @param p_fin Fecha de vencimiento de la edición (date).
 * @param p_descripcion Descripción de la experiencia (text).
 * @param p_precio Precio total de la experiencia (numeric).
 * @param p_cupo Cupo máximo por grupo indicado para la edición
 * (integer).
 * @param p_descuento Porcentaje de descuento registrado (numeric).
 * @param p_codigo Código promocional registrado (varchar).
 *
 * @details Verifica y bloquea la edición original mediante
 * fn_bloquear_experiencia_propia(). Consulta ampara y
 * credencial_digital para comprobar que todas las credenciales
 * existentes mantienen una cantidad de beneficiarios que no excede el
 * nuevo cupo y una fecha programada comprendida entre las nuevas
 * fechas, inclusive.
 *
 * La comprobación no filtra las credenciales por estado. La fecha se
 * obtiene mediante la conversión a date expresada en el código, sin
 * introducir otra zona horaria.
 *
 * Actualiza la clave de la edición y sus atributos en
 * experiencia_turistica. No reemplaza directamente las asociaciones de
 * promotor, guía, ruta o inclusiones; sus efectos referenciales
 * dependen de las FK del modelo.
 *
 * @exception check_violation (23514) Si una credencial existente supera
 * el nuevo cupo o tiene una fecha programada fuera de la nueva
 * vigencia. Identifica la restricción ck_ampara_vigencia_cupo.
 *
 * @transaction Las comprobaciones y la escritura participan en la
 * transacción del invocador, conservando los bloqueos obtenidos por el
 * auxiliar.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. La
 * pertenencia se valida mediante fn_bloquear_experiencia_propia(), que
 * puede rechazar la operación con 42501.
 *
 * @note Implementa HU-18.3. La comprobación de RR-134 se realiza por
 * credencial, no mediante la suma global de beneficiarios.
 *
 * @see fn_bloquear_experiencia_propia
 */
CREATE PROCEDURE sp_modificar_experiencia(
    p_original varchar, p_fecha_original date, p_titulo varchar, p_inicio date, p_fin date,
    p_descripcion text, p_precio numeric, p_cupo integer, p_descuento numeric, p_codigo varchar
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_bloquear_experiencia_propia(p_original,p_fecha_original);
    -- RR-134. La fecha y el cupo por grupo deben servir para cada reserva existente.
    IF EXISTS (SELECT FROM ampara a JOIN credencial_digital c USING (codigo_credencial)
               WHERE (a.titulo,a.fecha_activacion)=(p_original,p_fecha_original)
                 AND (c.cantidad_beneficiarios > p_cupo OR c.fecha_hora_programada::date NOT BETWEEN p_inicio AND p_fin)) THEN
        RAISE EXCEPTION 'Las nuevas fechas o el cupo excluyen una credencial existente'
            USING ERRCODE='23514', CONSTRAINT='ck_ampara_vigencia_cupo';
    END IF;
    UPDATE experiencia_turistica SET titulo=p_titulo, fecha_activacion=p_inicio, fecha_vencimiento=p_fin,
        descripcion=p_descripcion, precio_total=p_precio, cupo_maximo=p_cupo,
        porcentaje_descuento=p_descuento, codigo_promocional=p_codigo
        WHERE (titulo,fecha_activacion)=(p_original,p_fecha_original);
END;
$$;

-- Qué hace: Borra una experiencia propia.
/**
 * @brief Elimina una edición de experiencia perteneciente al comercio
 * promotor o guía autenticado.
 *
 * @param p_titulo Título de la experiencia turística (varchar).
 * @param p_inicio Fecha de activación de la edición (date).
 *
 * @details Verifica y bloquea la edición mediante
 * fn_bloquear_experiencia_propia(). Elimina de experiencia_turistica la
 * fila identificada por su título y fecha de activación.
 *
 * No elimina directamente las entidades comercio, guía o ruta. Los
 * efectos sobre las asociaciones y la posibilidad de eliminar la
 * edición dependen de las acciones referenciales y restricciones
 * declaradas en el modelo.
 *
 * @transaction La comprobación de pertenencia, los bloqueos y la
 * eliminación se realizan dentro de la transacción del invocador.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp. La
 * autorización por edición se exige antes de ejecutar DELETE; los
 * errores del auxiliar se propagan.
 *
 * @note Implementa HU-18.4.
 *
 * @see fn_bloquear_experiencia_propia
 */
CREATE PROCEDURE sp_eliminar_experiencia(p_titulo varchar, p_inicio date)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_bloquear_experiencia_propia(p_titulo,p_inicio);
    DELETE FROM experiencia_turistica WHERE (titulo,fecha_activacion)=(p_titulo,p_inicio);
END;
$$;