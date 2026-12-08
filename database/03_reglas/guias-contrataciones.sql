-- ============================================================
/**
 * @file database/03_reglas/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Implementa las restricciones relacionales y las operaciones
 * de administración, adscripción y contratación de guías turísticos.
 * @spec SDD-MR-01
 *
 * @restriction RR-37, RR-38, RR-39, RR-40, RR-41, RR-42, RR-43,
 * RR-117, RR-118
 *
 * @views
 * 1. v_guia_idiomas
 * 2. v_guia_especialidades
 * 3. v_guia_zonas
 * 4. v_guia_rutas
 * 5. v_guia_experiencias
 * 6. v_guia_contrataciones
 * 7. v_guia_validaciones
 * 8. v_guia_resumen
 *
 * @functions
 * 1. fn_verificar_guia
 * 2. tf_guia_completo
 * 3. fn_verificar_contratacion
 * 4. tf_contratacion_completa
 * 5. fn_verificar_zona_guia
 * 6. tf_sirve_en_zona
 * 7. fn_verificar_contratacion_adscrita
 * 8. tf_contratacion_guia_adscrito
 * 9. fn_hash_contrasena_guia
 * 10. fn_consultar_guias
 * 11. fn_consultar_guia
 * 12. fn_consultar_guias_ruta
 *
 * @procedures
 * 1. sp_guardar_listas_guia
 * 2. sp_registrar_guia
 * 3. sp_modificar_guia
 * 4. sp_eliminar_guia
 * 5. sp_adscribir_guia
 * 6. sp_quitar_adscripcion
 * 7. sp_contratar_guia
 *
 * @triggers
 * 1. tg_guia_completo
 * 2. tg_cuenta_guia_completo
 * 3. tg_guia_idioma_completo
 * 4. tg_guia_especialidad_completo
 * 5. tg_trabaja_completo
 * 6. tg_contratacion_completa
 * 7. tg_contrata_visitante_completa
 * 8. tg_contrata_guia_completa
 * 9. tg_contrata_ruta_completa
 * 10. tg_sirve_en_zona
 * 11. tg_trabaja_en_zona
 * 12. tg_contrata_guia_adscrito
 * 13. tg_contrata_ruta_adscrito
 *
 * @pre Las relaciones, claves foráneas y funciones de identidad
 * correspondientes deben existir.
 *
 * @note Las restricciones de participación obligatoria se comprueban
 * mediante constraint triggers diferidos. Esto permite registrar
 * las entidades y sus asociaciones en una misma transacción.
 *
 * RR-117 se comprueba al adscribir un guía y al modificar las zonas
 * que respaldan sus adscripciones.
 *
 * RR-118 se comprueba al contratar. La eliminación posterior de una
 * adscripción no invalida las contrataciones históricas, conforme
 * al criterio 3 de HU-28.
 *
 * Las comprobaciones diferidas permiten evaluar el resultado final
 * de las modificaciones propagadas mediante ON UPDATE CASCADE.
 *
 * @security Las operaciones administrativas y de visitantes comprueban
 * la identidad del actor mediante las funciones correspondientes.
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

-- Qué hace: Revisa que el guía tenga cuenta, idioma, especialidad y zona (RR-37 a RR-40).
/**
 * @brief Comprueba las participaciones obligatorias de un guía
 * turístico.
 * @restriction RR-37, RR-38, RR-39, RR-40
 *
 * @param p_rtn Registro turístico nacional del guía (guia.rtn%TYPE).
 * @param p_codigo_licencia Código de licencia (guia.codigo_licencia%TYPE).
 *
 * @return void. No devuelve un valor de negocio.
 *
 * @details Comprueba la existencia del guía mediante su clave
 * profesional compuesta. Si ya no existe, finaliza sin exigir
 * sus asociaciones.
 *
 * RR-37: El guía debe tener una cuenta lógica.
 *
 * RR-38: El guía debe hablar al menos un idioma.
 *
 * RR-39: El guía debe tener al menos una especialidad.
 *
 * RR-40: El guía debe tener al menos una zona de trabajo.
 *
 * @exception check_violation (23514) Si el guía existe y falta
 * alguna de las asociaciones obligatorias.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @see tf_guia_completo
 * @see sp_guardar_listas_guia
 */
CREATE FUNCTION fn_verificar_guia(p_rtn guia.rtn%TYPE, p_codigo_licencia guia.codigo_licencia%TYPE)
RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM guia WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RETURN;
    END IF;

    -- RR-37: participación obligatoria en cuenta_guia.
    IF NOT EXISTS (SELECT 1 FROM cuenta_guia WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-37: el guía % % debe tener su cuenta.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-38: participación mínima en guia_idioma.
    IF NOT EXISTS (SELECT 1 FROM guia_idioma WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-38: el guía % % debe hablar al menos un idioma.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-39: participación mínima en guia_especialidad.
    IF NOT EXISTS (SELECT 1 FROM guia_especialidad WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-39: el guía % % debe tener al menos una especialidad.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-40: participación mínima en trabaja.
    IF NOT EXISTS (SELECT 1 FROM trabaja WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-40: el guía % % debe tener al menos una zona asignada.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que el guía no se quede sin cuenta, idioma, especialidad ni zona (RR-37 a RR-40).
/**
 * @brief Revalida las participaciones obligatorias del guía cuando
 * se modifica su identidad o se retiran sus asociaciones.
 * @restriction RR-37, RR-38, RR-39, RR-40
 *
 * @details Utiliza NEW cuando el evento proviene de guia, para
 * comprobar al guía registrado o cuya clave fue modificada.
 *
 * Utiliza OLD cuando el evento proviene de cuenta_guia,
 * guia_idioma, guia_especialidad o trabaja, para comprobar
 * al guía que pudo perder una asociación.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_guia
 */
CREATE FUNCTION tf_guia_completo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_TABLE_NAME = 'guia' THEN
        PERFORM fn_verificar_guia(NEW.rtn, NEW.codigo_licencia);
    ELSE
        PERFORM fn_verificar_guia(OLD.rtn, OLD.codigo_licencia);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en guia: revisa que el guía no se quede sin cuenta, idioma, especialidad ni zona (RR-37 a RR-40); se comprueba al COMMIT.
/**
 * @brief Comprueba las participaciones obligatorias al registrar
 * un guía o modificar su clave profesional.
 * @restriction RR-37, RR-38, RR-39, RR-40
 *
 * @event INSERT OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar el guía y sus asociaciones mediante
 * sentencias independientes de una misma transacción.
 *
 * La comprobación se realiza al confirmar la transacción, salvo
 * evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_guia_completo
    AFTER INSERT OR UPDATE OF rtn, codigo_licencia ON guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

-- Qué hace: Al borrar o modificar en cuenta_guia: revisa que el guía no se quede sin cuenta, idioma, especialidad ni zona (RR-37 a RR-40); se comprueba al COMMIT.
/**
 * @brief Revalida la cuenta obligatoria del guía al retirar o
 * modificar su asociación de identidad.
 * @restriction RR-37
 *
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el guía anteriormente asociado conserve
 * una cuenta lógica al evaluar la restricción.
 *
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON cuenta_guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

-- Qué hace: Al borrar o modificar en guia_idioma: revisa que el guía no se quede sin cuenta, idioma, especialidad ni zona (RR-37 a RR-40); se comprueba al COMMIT.
/**
 * @brief Revalida la participación mínima del guía en guia_idioma.
 * @restriction RR-38
 *
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite sustituir los idiomas durante la transacción,
 * comprobando que el guía conserve al menos uno al evaluarla.
 *
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_guia_idioma_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON guia_idioma
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

-- Qué hace: Al borrar o modificar en guia_especialidad: revisa que el guía no se quede sin cuenta, idioma, especialidad ni zona (RR-37 a RR-40); se comprueba al COMMIT.
/**
 * @brief Revalida la participación mínima del guía en
 * guia_especialidad.
 * @restriction RR-39
 *
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el guía conserve al menos una especialidad
 * después de modificar o retirar sus asociaciones.
 *
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_guia_especialidad_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON guia_especialidad
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

-- Qué hace: Al borrar o modificar en trabaja: revisa que el guía no se quede sin cuenta, idioma, especialidad ni zona (RR-37 a RR-40); se comprueba al COMMIT.
/**
 * @brief Revalida la participación mínima del guía en trabaja.
 * @restriction RR-40
 *
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el guía conserve al menos una zona
 * de trabajo al evaluar la restricción.
 *
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_trabaja_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON trabaja
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

-- Qué hace: Revisa que la contratación tenga visitante, guía y ruta (RR-41 a RR-43).
/**
 * @brief Comprueba las participaciones obligatorias de una
 * contratación de guía turístico.
 * @restriction RR-41, RR-42, RR-43
 *
 * @param p_nro Número identificador de la contratación
 * (contratacion.nro_contratacion%TYPE).
 *
 * @return void. No devuelve un valor de negocio.
 *
 * @details Si la contratación ya no existe, finaliza sin exigir
 * sus asociaciones.
 *
 * RR-41: La contratación debe estar asociada al visitante que
 * la realiza.
 *
 * RR-42: La contratación debe estar asociada a un guía turístico.
 *
 * RR-43: La contratación debe estar asociada a una ruta fija.
 *
 * Las claves foráneas complementan estas comprobaciones de
 * participación, garantizando la existencia de las referencias.
 *
 * @exception check_violation (23514) Si falta alguna de las
 * asociaciones obligatorias.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @see tf_contratacion_completa
 */
CREATE FUNCTION fn_verificar_contratacion(p_nro contratacion.nro_contratacion%TYPE)
RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM contratacion WHERE nro_contratacion = p_nro) THEN
        RETURN;
    END IF;

    -- RR-41: participación obligatoria del visitante.
    IF NOT EXISTS (SELECT 1 FROM contrata_visitante WHERE nro_contratacion = p_nro) THEN
        RAISE EXCEPTION 'RR-41: la contratación % debe tener el visitante que la hace.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-42: participación obligatoria del guía.
    IF NOT EXISTS (SELECT 1 FROM contrata_guia WHERE nro_contratacion = p_nro) THEN
        RAISE EXCEPTION 'RR-42: la contratación % debe ser de un guía.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-43: participación obligatoria de la ruta fija.
    IF NOT EXISTS (SELECT 1 FROM contrata_ruta WHERE nro_contratacion = p_nro) THEN
        RAISE EXCEPTION 'RR-43: la contratación % debe ser para una ruta fija.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que la contratación no quede sin visitante, guía o ruta (RR-41 a RR-43).
/**
 * @brief Revalida las participaciones obligatorias de una contratación
 * al registrarla o retirar alguna de sus asociaciones.
 * @restriction RR-41, RR-42, RR-43
 *
 * @details Utiliza NEW.nro_contratacion cuando el evento proviene
 * de contratacion y OLD.nro_contratacion cuando proviene de alguna
 * de sus relaciones dependientes.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_contratacion
 */
CREATE FUNCTION tf_contratacion_completa() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_TABLE_NAME = 'contratacion' THEN
        PERFORM fn_verificar_contratacion(NEW.nro_contratacion);
    ELSE
        PERFORM fn_verificar_contratacion(OLD.nro_contratacion);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar en contratacion: revisa que la contratación no quede sin visitante, guía o ruta (RR-41 a RR-43); se comprueba al COMMIT.
/**
 * @brief Comprueba las participaciones obligatorias al registrar
 * una contratación.
 * @restriction RR-41, RR-42, RR-43
 *
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite crear la contratación y asociar posteriormente
 * el visitante, el guía y la ruta dentro de la misma transacción.
 *
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contratacion_completa
    AFTER INSERT ON contratacion
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

-- Qué hace: Al borrar o modificar en contrata_visitante: revisa que la contratación no quede sin visitante, guía o ruta (RR-41 a RR-43); se comprueba al COMMIT.
/**
 * @brief Revalida la asociación obligatoria de la contratación
 * con su visitante.
 * @restriction RR-41
 *
 * @event DELETE OR UPDATE OF nro_contratacion
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la contratación anteriormente asociada
 * conserve un visitante, siempre que continúe existiendo.
 *
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contrata_visitante_completa
    AFTER DELETE OR UPDATE OF nro_contratacion ON contrata_visitante
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

-- Qué hace: Al borrar o modificar en contrata_guia: revisa que la contratación no quede sin visitante, guía o ruta (RR-41 a RR-43); se comprueba al COMMIT.
/**
 * @brief Revalida la asociación obligatoria de la contratación
 * con su guía turístico.
 * @restriction RR-42
 *
 * @event DELETE OR UPDATE OF nro_contratacion
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la contratación anteriormente asociada
 * conserve un guía, siempre que continúe existiendo.
 *
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contrata_guia_completa
    AFTER DELETE OR UPDATE OF nro_contratacion ON contrata_guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

-- Qué hace: Al borrar o modificar en contrata_ruta: revisa que la contratación no quede sin visitante, guía o ruta (RR-41 a RR-43); se comprueba al COMMIT.
/**
 * @brief Revalida la asociación obligatoria de la contratación
 * con su ruta fija.
 * @restriction RR-43
 *
 * @event DELETE OR UPDATE OF nro_contratacion
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la contratación anteriormente asociada
 * conserve una ruta fija, siempre que continúe existiendo.
 *
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contrata_ruta_completa
    AFTER DELETE OR UPDATE OF nro_contratacion ON contrata_ruta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

-- Qué hace: Revisa que el guía solo esté adscrito a rutas de sus zonas de trabajo (RR-117).
/**
 * @brief Comprueba que las rutas adscritas a un guía pertenezcan
 * a sus zonas de trabajo.
 * @restriction RR-117
 *
 * @param p_rtn Registro turístico nacional del guía.
 * @param p_codigo_licencia Código de licencia del guía.
 * @param p_estado Estado al que pertenece el municipio.
 * @param p_municipio Municipio de las rutas adscritas.
 *
 * @return void. No devuelve un valor de negocio.
 *
 * @details Consulta sirve para determinar si el guía posee alguna
 * adscripción en el municipio indicado.
 *
 * Si existe una adscripción, exige una asociación correspondiente
 * en trabaja para el mismo guía, estado y municipio.
 *
 * La comprobación puede ejecutarse directamente durante una
 * adscripción o modificación de zonas, y posteriormente mediante
 * los constraint triggers diferidos.
 *
 * @exception check_violation (23514) Si el guía tiene una ruta
 * adscrita en un municipio que no constituye una zona de trabajo.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @see tf_sirve_en_zona
 * @see sp_adscribir_guia
 * @see sp_guardar_listas_guia
 */
CREATE FUNCTION fn_verificar_zona_guia(
    p_rtn guia.rtn%TYPE, p_codigo_licencia guia.codigo_licencia%TYPE,
    p_estado trabaja.nombre_estado%TYPE, p_municipio trabaja.nombre_municipio%TYPE
) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (
           SELECT 1 FROM sirve
            WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia
              AND nombre_estado = p_estado AND nombre_municipio = p_municipio
       )
       AND NOT EXISTS (
           SELECT 1 FROM trabaja
            WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia
              AND nombre_estado = p_estado AND nombre_municipio = p_municipio
       ) THEN
        RAISE EXCEPTION 'RR-117: el guía % % está adscrito a una ruta de %, %, que no es una de sus zonas.',
            p_rtn, p_codigo_licencia, p_municipio, p_estado
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que la ruta adscrita esté en una zona del guía (RR-117).
/**
 * @brief Revalida la correspondencia territorial entre las
 * adscripciones y las zonas de trabajo del guía.
 * @restriction RR-117
 *
 * @details Cuando el evento proviene de sirve, obtiene de NEW
 * la identidad del guía y el municipio de la nueva adscripción.
 *
 * Cuando proviene de trabaja, obtiene de OLD la identidad del
 * guía y el municipio cuya asociación fue retirada o modificada.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_zona_guia
 */
CREATE FUNCTION tf_sirve_en_zona() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_rtn guia.rtn%TYPE;
    v_codigo_licencia guia.codigo_licencia%TYPE;
    v_estado trabaja.nombre_estado%TYPE;
    v_municipio trabaja.nombre_municipio%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'sirve' THEN
        v_rtn := NEW.rtn;
        v_codigo_licencia := NEW.codigo_licencia;
        v_estado := NEW.nombre_estado;
        v_municipio := NEW.nombre_municipio;
    ELSE
        v_rtn := OLD.rtn;
        v_codigo_licencia := OLD.codigo_licencia;
        v_estado := OLD.nombre_estado;
        v_municipio := OLD.nombre_municipio;
    END IF;
    PERFORM fn_verificar_zona_guia(v_rtn, v_codigo_licencia, v_estado, v_municipio);
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en sirve: revisa que la ruta adscrita esté en una zona del guía (RR-117); se comprueba al COMMIT.
/**
 * @brief Comprueba que una adscripción nueva o modificada
 * corresponda a una zona de trabajo del guía.
 * @restriction RR-117
 *
 * @event INSERT OR UPDATE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Evalúa la correspondencia territorial utilizando
 * el estado final de las asociaciones de la transacción.
 *
 * @see tf_sirve_en_zona
 */
CREATE CONSTRAINT TRIGGER tg_sirve_en_zona
    AFTER INSERT OR UPDATE ON sirve
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sirve_en_zona();

-- Qué hace: Al borrar o modificar en trabaja: revisa que la ruta adscrita esté en una zona del guía (RR-117); se comprueba al COMMIT.
/**
 * @brief Comprueba que retirar una zona de trabajo no deje
 * adscripciones del guía sin respaldo territorial.
 * @restriction RR-117
 *
 * @event DELETE OR UPDATE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Revalida las adscripciones correspondientes al
 * municipio anteriormente asociado al guía.
 *
 * @see tf_sirve_en_zona
 */
CREATE CONSTRAINT TRIGGER tg_trabaja_en_zona
    AFTER DELETE OR UPDATE ON trabaja
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sirve_en_zona();

-- Qué hace: Revisa que el guía contratado esté adscrito a esa ruta fija (RR-118).
/**
 * @brief Comprueba que el guía contratado esté adscrito a la
 * ruta fija correspondiente.
 * @restriction RR-118
 *
 * @param p_nro Número identificador de la contratación
 * (contratacion.nro_contratacion%TYPE).
 *
 * @return void. No devuelve un valor de negocio.
 *
 * @details Une contrata_guia y contrata_ruta mediante el número
 * de contratación y comprueba que exista una asociación en sirve
 * entre el guía seleccionado y la ruta contratada.
 *
 * Si alguna de las asociaciones todavía no existe, esta función
 * no rechaza por sí sola la contratación. RR-42 y RR-43 comprueban
 * las participaciones obligatorias correspondientes.
 *
 * @exception check_violation (23514) Si el guía no está adscrito
 * a la ruta fija contratada.
 *
 * @note La comprobación se realiza durante el registro de la
 * contratación. La eliminación posterior de la adscripción
 * no invalida las contrataciones previamente realizadas.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @see tf_contratacion_guia_adscrito
 * @see sp_contratar_guia
 */
CREATE FUNCTION fn_verificar_contratacion_adscrita(p_nro contratacion.nro_contratacion%TYPE) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (
           SELECT 1
             FROM contrata_guia g
             JOIN contrata_ruta r ON r.nro_contratacion = g.nro_contratacion
            WHERE g.nro_contratacion = p_nro
              AND NOT EXISTS (
                  SELECT 1 FROM sirve s
                   WHERE s.rtn = g.rtn AND s.codigo_licencia = g.codigo_licencia
                     AND s.nombre_estado = r.nombre_estado
                     AND s.nombre_municipio = r.nombre_municipio
                     AND s.nombre_ruta = r.nombre_ruta
              )
       ) THEN
        RAISE EXCEPTION 'RR-118: en la contratación %, el guía no está adscrito a la ruta fija contratada.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que solo se contrate a un guía adscrito a la ruta (RR-118).
/**
 * @brief Revalida la adscripción del guía al registrar las
 * asociaciones de una contratación.
 * @restriction RR-118
 *
 * @details Utiliza NEW.nro_contratacion para comprobar la
 * correspondencia entre el guía y la ruta fija contratada.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_contratacion_adscrita
 */
CREATE FUNCTION tf_contratacion_guia_adscrito() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_verificar_contratacion_adscrita(NEW.nro_contratacion);
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar en contrata_guia: revisa que solo se contrate a un guía adscrito a la ruta (RR-118); se comprueba al COMMIT.
/**
 * @brief Comprueba la adscripción del guía al incorporarlo
 * a una contratación.
 * @restriction RR-118
 *
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details La evaluación diferida permite incorporar primero
 * el guía y posteriormente la ruta contratada.
 *
 * @see tf_contratacion_guia_adscrito
 */
CREATE CONSTRAINT TRIGGER tg_contrata_guia_adscrito
    AFTER INSERT ON contrata_guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_guia_adscrito();

-- Qué hace: Al insertar en contrata_ruta: revisa que solo se contrate a un guía adscrito a la ruta (RR-118); se comprueba al COMMIT.
/**
 * @brief Comprueba la adscripción del guía al incorporar
 * la ruta fija a una contratación.
 * @restriction RR-118
 *
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Verifica la correspondencia entre ambos actores
 * de la asociación una vez constituida la contratación.
 *
 * @see tf_contratacion_guia_adscrito
 */
CREATE CONSTRAINT TRIGGER tg_contrata_ruta_adscrito
    AFTER INSERT ON contrata_ruta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_guia_adscrito();

-- Qué hace: Convierte la contraseña del guía en un hash bcrypt; nunca se guarda en claro.
/**
 * @brief Genera el hash de la contraseña de un guía mediante bcrypt.
 *
 * @param p_contrasena Contraseña en texto plano (TEXT), de entre
 * 1 y 72 bytes.
 *
 * @return TEXT. Hash bcrypt con una sal aleatoria y un factor
 * de costo de 10.
 *
 * @details Comprueba la longitud en bytes de la contraseña y
 * utiliza crypt() y gen_salt() de pgcrypto.
 *
 * @exception invalid_parameter_value (22023) Si la contraseña
 * es nula o su longitud se encuentra fuera del intervalo admitido.
 *
 * @security Utiliza los privilegios del invocador. No deben
 * registrarse ni exponerse los valores de la contraseña recibida.
 *
 * @see sp_registrar_guia
 * @see sp_modificar_guia
 */
CREATE FUNCTION fn_hash_contrasena_guia(p_contrasena TEXT) RETURNS TEXT
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF p_contrasena IS NULL OR octet_length(p_contrasena) NOT BETWEEN 1 AND 72 THEN
        RAISE EXCEPTION 'La contraseña del guía debe tener entre 1 y 72 bytes.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;
    RETURN extensions.crypt(p_contrasena, extensions.gen_salt('bf', 10));
END;
$$;

-- Qué hace: Reemplaza los idiomas, especialidades y zonas del guía (RR-38 a RR-40).
/**
 * @brief Sustituye los idiomas, especialidades y zonas de trabajo
 * asociados a un guía turístico.
 * @restriction RR-38, RR-39, RR-40, RR-117
 *
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_idiomas Arreglo de idiomas del guía (VARCHAR[]).
 * @param p_especialidades Arreglo de especialidades (VARCHAR[]).
 * @param p_zonas Arreglo JSONB de objetos con las propiedades
 * estado y municipio.
 *
 * @pre El guía y los municipios indicados deben existir.
 *
 * @details Comprueba la estructura del arreglo de zonas y elimina
 * las asociaciones anteriores en guia_idioma, guia_especialidad
 * y trabaja.
 *
 * Utiliza unnest() y jsonb_array_elements() para convertir los
 * arreglos recibidos en registros relacionales. SELECT DISTINCT
 * elimina asociaciones duplicadas dentro de cada conjunto.
 *
 * Comprueba las participaciones obligatorias del guía y revalida
 * las zonas correspondientes a todas sus rutas adscritas.
 *
 * @post Si la operación se completa, las listas anteriores quedan
 * sustituidas dentro de la transacción del llamador.
 *
 * @exception invalid_parameter_value (22023) Si p_zonas no
 * corresponde a un arreglo JSONB válido.
 *
 * @exception foreign_key_violation (23503) Si alguna zona no
 * corresponde a un municipio registrado.
 *
 * @exception check_violation (23514) Si falta alguna participación
 * obligatoria o una adscripción queda sin su zona de trabajo.
 *
 * @security Procedimiento auxiliar que utiliza los privilegios
 * del invocador. La autorización administrativa corresponde
 * a los procedimientos que lo invocan.
 *
 * @see fn_verificar_guia
 * @see fn_verificar_zona_guia
 */
CREATE PROCEDURE sp_guardar_listas_guia(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_idiomas VARCHAR[], p_especialidades VARCHAR[], p_zonas JSONB)
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    IF p_zonas IS NULL OR jsonb_typeof(p_zonas) <> 'array' THEN
        RAISE EXCEPTION 'Las zonas del guía deben ser una lista de municipios.'
            USING ERRCODE = 'invalid_parameter_value';
    END IF;

    -- Retira las asociaciones anteriores antes de sustituirlas.
    DELETE FROM guia_idioma WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia;
    DELETE FROM guia_especialidad WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia;
    DELETE FROM trabaja WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia;

    INSERT INTO guia_idioma (rtn, codigo_licencia, idioma)
        SELECT DISTINCT p_rtn, p_codigo_licencia, i FROM unnest(p_idiomas) AS i;
    INSERT INTO guia_especialidad (rtn, codigo_licencia, especialidad)
        SELECT DISTINCT p_rtn, p_codigo_licencia, e FROM unnest(p_especialidades) AS e;
    BEGIN
        INSERT INTO trabaja (rtn, codigo_licencia, nombre_estado, nombre_municipio)
            SELECT DISTINCT p_rtn, p_codigo_licencia, z ->> 'estado', z ->> 'municipio'
            FROM jsonb_array_elements(p_zonas) AS z;
    EXCEPTION WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'Una de las zonas del guía no es un municipio registrado.'
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;

    -- RR-38, RR-39 y RR-40: verifica las participaciones mínimas.
    PERFORM fn_verificar_guia(p_rtn, p_codigo_licencia);

    -- RR-117: revalida los municipios de las rutas adscritas.
    PERFORM fn_verificar_zona_guia(p_rtn, p_codigo_licencia, s.nombre_estado, s.nombre_municipio)
    FROM sirve s
    WHERE s.rtn = p_rtn AND s.codigo_licencia = p_codigo_licencia
    GROUP BY s.nombre_estado, s.nombre_municipio;
END;
$$;

-- Qué hace: Registra un guía nuevo con su cuenta, idiomas, especialidades y zonas (administrador).
/**
 * @brief Registra un guía turístico junto con su cuenta lógica,
 * idiomas, especialidades y zonas de trabajo.
 * @restriction RR-37, RR-38, RR-39, RR-40, RR-61
 *
 * @param p_rtn Registro turístico nacional (VARCHAR).
 * @param p_codigo_licencia Código de licencia profesional (VARCHAR).
 * @param p_acreditacion Acreditación profesional (VARCHAR).
 * @param p_anios_trayectoria Años de trayectoria profesional (INTEGER).
 * @param p_tarifa_horaria Tarifa del servicio por hora (NUMERIC).
 * @param p_contrasena Contraseña de acceso (TEXT).
 * @param p_idiomas Arreglo de idiomas (VARCHAR[]).
 * @param p_especialidades Arreglo de especialidades (VARCHAR[]).
 * @param p_zonas Arreglo JSONB de municipios de trabajo.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Registra el perfil profesional del guía, genera el
 * hash de su contraseña y crea la cuenta lógica correspondiente.
 *
 * Establece la asociación en cuenta_guia y delega el registro
 * de idiomas, especialidades y zonas en sp_guardar_listas_guia().
 *
 * Captura las violaciones de unicidad del perfil y conserva
 * el código de error y el nombre de la restricción original.
 *
 * @post Si las restricciones de la transacción se satisfacen,
 * el guía queda registrado con sus asociaciones obligatorias.
 *
 * @exception insufficient_privilege (42501) Si la identidad
 * administrativa no es válida.
 *
 * @exception unique_violation (23505) Si existe un guía con
 * una clave que entra en conflicto con la nueva.
 *
 * @exception invalid_parameter_value (22023) Si la contraseña
 * o el arreglo de zonas no satisfacen sus condiciones.
 *
 * @exception check_violation (23514) Si se incumplen las
 * restricciones de integridad del guía.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_guia
 * @see sp_guardar_listas_guia
 */
CREATE PROCEDURE sp_registrar_guia(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_acreditacion VARCHAR, p_anios_trayectoria INTEGER,
    p_tarifa_horaria NUMERIC, p_contrasena TEXT, p_idiomas VARCHAR[], p_especialidades VARCHAR[], p_zonas JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_cuenta cuenta.id_cuenta%TYPE;
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();
    BEGIN
        INSERT INTO guia (rtn, codigo_licencia, acreditacion, anios_trayectoria, tarifa_horaria)
        VALUES (p_rtn, p_codigo_licencia, p_acreditacion, p_anios_trayectoria, p_tarifa_horaria);
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'Ya existe un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;

    -- RR-37: establece la cuenta lógica del guía.
    INSERT INTO cuenta (contrasena) VALUES (fn_hash_contrasena_guia(p_contrasena))
        RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO cuenta_guia (rtn, codigo_licencia, id_cuenta) VALUES (p_rtn, p_codigo_licencia, v_cuenta);

    CALL sp_guardar_listas_guia(p_rtn, p_codigo_licencia, p_idiomas, p_especialidades, p_zonas);
END;
$$;

/**
 * @brief Agrupa los idiomas asociados a cada guía turístico.
 *
 * @details Agrupa guia_idioma mediante la clave compuesta
 * del guía y construye un arreglo ordenado por idioma.
 *
 * @note Vista auxiliar de uso interno. Permite incorporar los
 * idiomas mediante JOIN sin utilizar subconsultas en SELECT.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_idiomas AS
SELECT i.rtn, i.codigo_licencia, array_agg(i.idioma ORDER BY i.idioma) AS idiomas
FROM guia_idioma i
GROUP BY i.rtn, i.codigo_licencia;

/**
 * @brief Agrupa las especialidades profesionales de cada guía.
 *
 * @details Construye un arreglo ordenado de especialidades
 * mediante array_agg(), agrupando por RTN y código de licencia.
 *
 * @note Vista auxiliar de uso interno.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_especialidades AS
SELECT e.rtn, e.codigo_licencia, array_agg(e.especialidad ORDER BY e.especialidad) AS especialidades
FROM guia_especialidad e
GROUP BY e.rtn, e.codigo_licencia;

/**
 * @brief Obtiene la cantidad y el conjunto de zonas de trabajo
 * de cada guía turístico.
 *
 * @details Agrupa trabaja mediante la clave profesional del guía.
 * Calcula la cantidad de municipios asociados y construye un
 * arreglo JSONB de objetos con las propiedades estado y municipio.
 *
 * Los municipios se ordenan por estado y nombre de municipio.
 *
 * @note Vista auxiliar de uso interno.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_zonas AS
SELECT t.rtn, t.codigo_licencia, count(*)::INTEGER AS zonas,
       jsonb_agg(jsonb_build_object('estado', t.nombre_estado, 'municipio', t.nombre_municipio)
                 ORDER BY t.nombre_estado, t.nombre_municipio) AS municipios
FROM trabaja t
GROUP BY t.rtn, t.codigo_licencia;

/**
 * @brief Obtiene la cantidad y el conjunto de rutas fijas
 * adscritas a cada guía turístico.
 *
 * @details Agrupa sirve mediante la clave profesional del guía.
 * Calcula la cantidad de adscripciones y construye un arreglo
 * JSONB con las propiedades estado, municipio y nombre_ruta.
 *
 * @note Vista auxiliar de uso interno.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_rutas AS
SELECT s.rtn, s.codigo_licencia, count(*)::INTEGER AS rutas,
       jsonb_agg(jsonb_build_object('estado', s.nombre_estado, 'municipio', s.nombre_municipio,
                                    'nombre_ruta', s.nombre_ruta)
                 ORDER BY s.nombre_estado, s.nombre_municipio, s.nombre_ruta) AS lista_rutas
FROM sirve s
GROUP BY s.rtn, s.codigo_licencia;

/**
 * @brief Calcula la cantidad de experiencias turísticas dirigidas
 * por cada guía.
 *
 * @details Agrupa las asociaciones registradas en dirige mediante
 * RTN y código de licencia.
 *
 * @note El indicador contabiliza asociaciones existentes, sin
 * aplicar filtros temporales sobre las experiencias.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_experiencias AS
SELECT d.rtn, d.codigo_licencia, count(*)::INTEGER AS experiencias
FROM dirige d
GROUP BY d.rtn, d.codigo_licencia;

/**
 * @brief Calcula la cantidad de contrataciones asociadas
 * a cada guía turístico.
 *
 * @details Agrupa los registros de contrata_guia mediante
 * la clave profesional del guía.
 *
 * @note Incluye las contrataciones históricas aunque la
 * adscripción correspondiente haya sido retirada posteriormente.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_contrataciones AS
SELECT c.rtn, c.codigo_licencia, count(*)::INTEGER AS contrataciones
FROM contrata_guia c
GROUP BY c.rtn, c.codigo_licencia;

/**
 * @brief Calcula la cantidad de credenciales asociadas
 * a cada guía como cuenta validadora.
 *
 * @details Une cuenta_guia y valida mediante id_cuenta.
 * Agrupa las asociaciones mediante RTN y código de licencia.
 *
 * @note Contabiliza las asignaciones como validador, no
 * exclusivamente las credenciales efectivamente canjeadas.
 *
 * @see v_guia_resumen
 */
CREATE VIEW v_guia_validaciones AS
SELECT cg.rtn, cg.codigo_licencia, count(*)::INTEGER AS validaciones
FROM cuenta_guia cg
JOIN valida v ON v.id_cuenta = cg.id_cuenta
GROUP BY cg.rtn, cg.codigo_licencia;

/**
 * @brief Consolida el perfil profesional y los indicadores
 * de actividad de cada guía turístico.
 *
 * @details Integra mediante LEFT JOIN las vistas de idiomas,
 * especialidades, zonas, rutas, experiencias, contrataciones
 * y validaciones.
 *
 * Cada vista auxiliar agrega previamente sus registros por
 * la clave profesional del guía. De esta forma se evita la
 * multiplicación de filas entre asociaciones independientes.
 *
 * Utiliza COALESCE para representar asociaciones inexistentes
 * mediante arreglos vacíos o indicadores con valor cero.
 *
 * @note Conserva los guías que no tienen rutas adscritas,
 * contrataciones, experiencias o credenciales asignadas.
 *
 * @security Vista de uso interno. La autorización corresponde
 * a las funciones que la consultan.
 *
 * @see fn_consultar_guias
 * @see fn_consultar_guia
 * @see fn_consultar_guias_ruta
 */
CREATE VIEW v_guia_resumen AS
SELECT g.rtn, g.codigo_licencia, g.acreditacion, g.anios_trayectoria, g.tarifa_horaria,
       COALESCE(i.idiomas, '{}') AS idiomas,
       COALESCE(e.especialidades, '{}') AS especialidades,
       COALESCE(z.zonas, 0) AS zonas,
       COALESCE(z.municipios, '[]'::jsonb) AS municipios,
       COALESCE(r.rutas, 0) AS rutas,
       COALESCE(r.lista_rutas, '[]'::jsonb) AS lista_rutas,
       COALESCE(x.experiencias, 0) AS experiencias,
       COALESCE(c.contrataciones, 0) AS contrataciones,
       COALESCE(v.validaciones, 0) AS validaciones
FROM guia g
LEFT JOIN v_guia_idiomas i ON i.rtn = g.rtn AND i.codigo_licencia = g.codigo_licencia
LEFT JOIN v_guia_especialidades e ON e.rtn = g.rtn AND e.codigo_licencia = g.codigo_licencia
LEFT JOIN v_guia_zonas z ON z.rtn = g.rtn AND z.codigo_licencia = g.codigo_licencia
LEFT JOIN v_guia_rutas r ON r.rtn = g.rtn AND r.codigo_licencia = g.codigo_licencia
LEFT JOIN v_guia_experiencias x ON x.rtn = g.rtn AND x.codigo_licencia = g.codigo_licencia
LEFT JOIN v_guia_contrataciones c ON c.rtn = g.rtn AND c.codigo_licencia = g.codigo_licencia
LEFT JOIN v_guia_validaciones v ON v.rtn = g.rtn AND v.codigo_licencia = g.codigo_licencia;

-- Qué hace: Lista los guías con sus idiomas, especialidades, zonas y tarifa (V18).
/**
 * @brief Consulta el resumen administrativo de todos los guías
 * turísticos registrados.
 *
 * @return TABLE con los datos profesionales, arreglos de idiomas
 * y especialidades, cantidad de zonas y rutas, municipios e
 * indicadores de experiencias, contrataciones y validaciones.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera los registros consolidados en v_guia_resumen
 * y los ordena por RTN y código de licencia.
 *
 * @exception insufficient_privilege (42501) Si la identidad
 * administrativa no es válida.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 * No devuelve contraseñas ni sus hashes.
 *
 * @see fn_administrador_actual
 * @see v_guia_resumen
 */
CREATE FUNCTION fn_consultar_guias()
RETURNS TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR, anios_trayectoria INTEGER,
               tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades VARCHAR[], zonas INTEGER, rutas INTEGER,
               municipios JSONB, experiencias INTEGER, contrataciones INTEGER, validaciones INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT g.rtn, g.codigo_licencia, g.acreditacion, g.anios_trayectoria, g.tarifa_horaria,
               g.idiomas, g.especialidades, g.zonas, g.rutas, g.municipios,
               g.experiencias, g.contrataciones, g.validaciones
        FROM v_guia_resumen g
        ORDER BY g.rtn, g.codigo_licencia;
END;
$$;

-- Qué hace: Devuelve todos los datos de un guía para editarlo.
/**
 * @brief Consulta el detalle administrativo de un guía turístico.
 *
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 *
 * @return TABLE con su acreditación, trayectoria, tarifa horaria,
 * idiomas, especialidades, zonas y rutas adscritas.
 *
 * Las zonas y rutas se representan mediante arreglos JSONB.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Restringe v_guia_resumen mediante la clave profesional
 * compuesta del guía.
 *
 * @exception no_data_found (P0002) Si el guía no existe.
 * @exception insufficient_privilege (42501) Si la identidad
 * administrativa no es válida.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_administrador_actual
 * @see v_guia_resumen
 */
CREATE FUNCTION fn_consultar_guia(p_rtn VARCHAR, p_codigo_licencia VARCHAR)
RETURNS TABLE (acreditacion VARCHAR, anios_trayectoria INTEGER, tarifa_horaria NUMERIC, idiomas VARCHAR[],
               especialidades VARCHAR[], zonas JSONB, rutas JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT g.acreditacion, g.anios_trayectoria, g.tarifa_horaria, g.idiomas, g.especialidades,
               g.municipios, g.lista_rutas
        FROM v_guia_resumen g
        WHERE g.rtn = p_rtn AND g.codigo_licencia = p_codigo_licencia;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- Qué hace: Edita un guía; la contraseña solo cambia si se envía una nueva.
/**
 * @brief Modifica el perfil profesional, la contraseña opcional
 * y las asociaciones de un guía turístico.
 * @restriction RR-37, RR-38, RR-39, RR-40, RR-117
 *
 * @param p_rtn Registro turístico nacional actual (VARCHAR).
 * @param p_codigo_licencia Código de licencia actual (VARCHAR).
 * @param p_nuevo_rtn Nuevo registro turístico nacional (VARCHAR).
 * @param p_nuevo_codigo_licencia Nuevo código de licencia (VARCHAR).
 * @param p_acreditacion Acreditación profesional (VARCHAR).
 * @param p_anios_trayectoria Años de trayectoria (INTEGER).
 * @param p_tarifa_horaria Tarifa por hora (NUMERIC).
 *
 * @param p_contrasena Nueva contraseña de acceso (TEXT).
 * NULL conserva el hash existente.
 *
 * @param p_idiomas Nuevo arreglo de idiomas (VARCHAR[]).
 * @param p_especialidades Nuevo arreglo de especialidades (VARCHAR[]).
 * @param p_zonas Nuevo arreglo JSONB de municipios de trabajo.
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 * @pre El guía que se desea modificar debe existir.
 *
 * @details Bloquea el perfil del guía mediante FOR UPDATE antes
 * de modificar sus datos.
 *
 * Las claves foráneas ON UPDATE CASCADE propagan los cambios
 * de RTN y código de licencia hacia las asociaciones correspondientes.
 *
 * Si se proporciona una contraseña, actualiza el hash de la
 * cuenta lógica asociada. Posteriormente sustituye las listas
 * mediante sp_guardar_listas_guia(), que comprueba las participaciones
 * obligatorias y la correspondencia territorial de las adscripciones.
 *
 * @post Si la transacción se confirma correctamente, el guía
 * conserva su cuenta lógica y presenta los datos actualizados.
 *
 * @exception no_data_found (P0002) Si el guía no existe.
 * @exception unique_violation (23505) Si la modificación
 * produce una clave profesional duplicada.
 * @exception check_violation (23514) Si faltan participaciones
 * obligatorias o alguna adscripción queda sin zona de trabajo.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y verifica la identidad administrativa.
 *
 * @note La modificación de contraseña no revoca directamente
 * las sesiones web previamente emitidas.
 *
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_guia
 * @see sp_guardar_listas_guia
 */
CREATE PROCEDURE sp_modificar_guia(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_nuevo_rtn VARCHAR, p_nuevo_codigo_licencia VARCHAR,
    p_acreditacion VARCHAR, p_anios_trayectoria INTEGER, p_tarifa_horaria NUMERIC, p_contrasena TEXT,
    p_idiomas VARCHAR[], p_especialidades VARCHAR[], p_zonas JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();
    PERFORM 1 FROM guia WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'no_data_found';
    END IF;
    BEGIN
        UPDATE guia
        SET rtn = p_nuevo_rtn, codigo_licencia = p_nuevo_codigo_licencia, acreditacion = p_acreditacion,
            anios_trayectoria = p_anios_trayectoria, tarifa_horaria = p_tarifa_horaria
        WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia;
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'Ya existe un guía con RTN % y licencia %.', p_nuevo_rtn, p_nuevo_codigo_licencia
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;

    IF p_contrasena IS NOT NULL THEN
        UPDATE cuenta SET contrasena = fn_hash_contrasena_guia(p_contrasena)
        WHERE id_cuenta = (SELECT c.id_cuenta FROM cuenta_guia c
                           WHERE c.rtn = p_nuevo_rtn AND c.codigo_licencia = p_nuevo_codigo_licencia);
    END IF;
    CALL sp_guardar_listas_guia(p_nuevo_rtn, p_nuevo_codigo_licencia, p_idiomas, p_especialidades, p_zonas);
END;
$$;

-- Qué hace: Borra un guía y su cuenta si no tiene contrataciones ni experiencias.
/**
 * @brief Elimina un guía turístico y su cuenta lógica cuando
 * las restricciones de integridad referencial lo permiten.
 *
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Recupera la cuenta asociada y bloquea la fila de
 * guia mediante FOR UPDATE.
 *
 * Elimina primero el perfil profesional y posteriormente su
 * cuenta lógica. Las acciones referenciales determinan cuáles
 * asociaciones se eliminan en cascada y cuáles impiden el borrado.
 *
 * Captura los errores de integridad referencial y utiliza
 * GET STACKED DIAGNOSTICS para identificar la restricción
 * responsable del rechazo.
 *
 * Traduce los conflictos de adscripciones, contrataciones,
 * experiencias y credenciales a mensajes específicos.
 *
 * @post Si ambas eliminaciones se completan y la transacción
 * se confirma, el guía y su cuenta lógica dejan de existir.
 *
 * @exception no_data_found (P0002) Si no se encuentra el guía
 * con su cuenta asociada.
 *
 * @exception foreign_key_violation (23503) Si una referencia
 * impide completar la eliminación.
 *
 * @exception restrict_violation (23001) Si se produce una
 * violación de una restricción de tipo RESTRICT.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note No confirma parcialmente las operaciones de eliminación.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_guia(p_rtn VARCHAR, p_codigo_licencia VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_cuenta cuenta.id_cuenta%TYPE;
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();
    SELECT c.id_cuenta INTO v_cuenta
    FROM guia g
    JOIN cuenta_guia c ON c.rtn = g.rtn AND c.codigo_licencia = g.codigo_licencia
    WHERE g.rtn = p_rtn AND g.codigo_licencia = p_codigo_licencia
    FOR UPDATE OF g;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'no_data_found';
    END IF;
    DELETE FROM guia WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia;
    DELETE FROM cuenta WHERE id_cuenta = v_cuenta;
EXCEPTION WHEN foreign_key_violation OR restrict_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'El guía % % no se elimina porque tiene %.', p_rtn, p_codigo_licencia,
        CASE
            WHEN v_clave = 'fk_sirve_guia' THEN 'rutas adscritas'
            WHEN v_clave = 'fk_contrata_guia_guia' THEN 'contrataciones'
            WHEN v_clave LIKE 'fk_dirige%' THEN 'experiencias que dirige'
            WHEN v_clave LIKE '%valida%' THEN 'credenciales validadas'
            ELSE 'registros asociados'
        END
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- Qué hace: Asigna un guía a una ruta fija de su zona (RR-117).
/**
 * @brief Adscribe un guía turístico a una ruta fija ubicada
 * dentro de sus zonas de trabajo.
 * @restriction RR-117
 *
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta fija (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Registra la asociación entre el guía y la ruta fija
 * en sirve.
 *
 * Captura los errores de referencia y unicidad para distinguir
 * guías inexistentes, rutas inexistentes y adscripciones duplicadas.
 *
 * Comprueba explícitamente RR-117 antes de finalizar, sin depender
 * exclusivamente de la evaluación diferida del constraint trigger.
 *
 * @post Si la operación y las restricciones se satisfacen,
 * el guía queda adscrito a la ruta fija.
 *
 * @exception foreign_key_violation (23503) Si el guía o la
 * ruta fija no existen.
 *
 * @exception unique_violation (23505) Si la adscripción ya existe.
 *
 * @exception check_violation (23514) Si el municipio de la
 * ruta no constituye una zona de trabajo del guía.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y verifica la identidad administrativa.
 *
 * @see fn_administrador_actual
 * @see fn_verificar_zona_guia
 */
CREATE PROCEDURE sp_adscribir_guia(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_clave TEXT;
BEGIN
    PERFORM fn_administrador_actual();
    BEGIN
        INSERT INTO sirve (rtn, codigo_licencia, nombre_estado, nombre_municipio, nombre_ruta)
        VALUES (p_rtn, p_codigo_licencia, p_estado, p_municipio, p_ruta);
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
            RAISE EXCEPTION '%', CASE v_clave
                    WHEN 'fk_sirve_guia' THEN format('No hay un guía con RTN %s y licencia %s.', p_rtn, p_codigo_licencia)
                    ELSE format('La ruta fija %s no existe en %s, %s.', p_ruta, p_municipio, p_estado) END
                USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
        WHEN unique_violation THEN
            GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
            RAISE EXCEPTION 'El guía % % ya está adscrito a la ruta %.', p_rtn, p_codigo_licencia, p_ruta
                USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;
    PERFORM fn_verificar_zona_guia(p_rtn, p_codigo_licencia, p_estado, p_municipio);
END;
$$;

-- Qué hace: Quita a un guía de una ruta fija (no puede tener contrataciones en ella, RR-118).
/**
 * @brief Retira la adscripción de un guía turístico a una ruta fija.
 *
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta fija (VARCHAR).
 *
 * @pre La cuenta actual debe corresponder a un administrador.
 *
 * @details Elimina la asociación en sirve mediante las claves
 * naturales del guía y de la ruta.
 *
 * @post Si la operación se confirma, la adscripción indicada
 * deja de existir.
 *
 * @exception no_data_found (P0002) Si no existe la adscripción.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y verifica la identidad administrativa.
 *
 * @note Conforme a HU-28, la eliminación de una adscripción
 * no elimina ni invalida las contrataciones históricas.
 * RR-118 se comprueba al registrar nuevas contrataciones.
 *
 * @see fn_administrador_actual
 * @see sp_adscribir_guia
 */
CREATE PROCEDURE sp_quitar_adscripcion(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM sirve
    WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia
      AND nombre_estado = p_estado AND nombre_municipio = p_municipio AND nombre_ruta = p_ruta;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El guía % % no está adscrito a la ruta %.', p_rtn, p_codigo_licencia, p_ruta
            USING ERRCODE = 'no_data_found';
    END IF;
END;
$$;

-- Qué hace: Lista los guías adscritos a una ruta fija para que el visitante elija.
/**
 * @brief Consulta los guías turísticos adscritos a una ruta fija.
 *
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta fija (VARCHAR).
 *
 * @return TABLE con RTN, licencia, acreditación, años de
 * trayectoria, tarifa horaria, idiomas y especialidades.
 *
 * Los registros se ordenan por tarifa horaria y RTN.
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre La ruta fija indicada debe existir.
 *
 * @details Comprueba la existencia de la ruta y consulta sirve
 * para identificar los guías adscritos. Recupera sus datos
 * profesionales mediante v_guia_resumen.
 *
 * @exception no_data_found (P0002) Si la ruta fija no existe.
 * @exception insufficient_privilege (42501) Si la identidad
 * del visitante no es válida.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Una ruta existente sin guías adscritos produce un
 * conjunto vacío. La adscripción se comprueba nuevamente al contratar.
 *
 * @see fn_visitante_actual
 * @see v_guia_resumen
 * @see sp_contratar_guia
 */
CREATE FUNCTION fn_consultar_guias_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR, anios_trayectoria INTEGER,
               tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades VARCHAR[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    PERFORM fn_visitante_actual();
    PERFORM 1 FROM ruta_fija f
    WHERE f.nombre_estado = p_estado AND f.nombre_municipio = p_municipio AND f.nombre_ruta = p_ruta;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_ruta, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    RETURN QUERY
        SELECT g.rtn, g.codigo_licencia, g.acreditacion, g.anios_trayectoria, g.tarifa_horaria,
               g.idiomas, g.especialidades
        FROM sirve s
        JOIN v_guia_resumen g ON g.rtn = s.rtn AND g.codigo_licencia = s.codigo_licencia
        WHERE s.nombre_estado = p_estado AND s.nombre_municipio = p_municipio AND s.nombre_ruta = p_ruta
        ORDER BY g.tarifa_horaria, g.rtn;
END;
$$;

-- Qué hace: Registra que el visitante de la sesión contrata a un guía adscrito a la ruta (RR-41 a RR-43, RR-118).
/**
 * @brief Registra la contratación de un guía turístico adscrito
 * a la ruta fija seleccionada por el visitante actual.
 * @restriction RR-41, RR-42, RR-43, RR-118
 *
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_estado Estado de origen de la ruta (VARCHAR).
 * @param p_municipio Municipio de origen de la ruta (VARCHAR).
 * @param p_ruta Nombre de la ruta fija (VARCHAR).
 * @param p_fecha Fecha de la contratación (DATE).
 *
 * @param[out] p_nro_contratacion Número generado para la
 * contratación (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un visitante.
 * @pre El guía debe estar adscrito a la ruta fija seleccionada.
 *
 * @details Recupera la identidad del visitante desde el contexto
 * transaccional y comprueba la existencia de la ruta fija mediante
 * un bloqueo FOR SHARE.
 *
 * Registra la contratación y recupera su identificador generado.
 * Establece las asociaciones con el visitante, el guía y la ruta.
 *
 * Finalmente comprueba la adscripción del guía mediante
 * fn_verificar_contratacion_adscrita().
 *
 * Los constraint triggers diferidos complementan las comprobaciones
 * de participación obligatoria y adscripción.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, la contratación queda registrada.
 *
 * @exception no_data_found (P0002) Si la ruta fija no existe.
 *
 * @exception foreign_key_violation (23503) Si el guía u otra
 * referencia obligatoria no existe.
 *
 * @exception check_violation (23514) Si el guía no está adscrito
 * a la ruta o se incumplen otras restricciones de integridad.
 *
 * @exception insufficient_privilege (42501) Si la identidad
 * del visitante no es válida.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * El documento del visitante contratante se obtiene mediante
 * fn_visitante_actual(), no mediante parámetros del cliente.
 *
 * @note Todas las escrituras participan en la transacción
 * del llamador.
 *
 * @see fn_visitante_actual
 * @see fn_verificar_contratacion_adscrita
 */
CREATE PROCEDURE sp_contratar_guia(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR,
    p_fecha DATE, OUT p_nro_contratacion INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_clave TEXT;
BEGIN
    v_visitante := fn_visitante_actual();
    PERFORM 1 FROM ruta_fija f
    WHERE f.nombre_estado = p_estado AND f.nombre_municipio = p_municipio AND f.nombre_ruta = p_ruta
    FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La ruta fija % no existe en %, %.', p_ruta, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    INSERT INTO contratacion (fecha_contratacion) VALUES (p_fecha)
        RETURNING nro_contratacion INTO p_nro_contratacion;

    -- RR-41: establece el visitante contratante.
    INSERT INTO contrata_visitante (nro_contratacion, cedula_pasaporte) VALUES (p_nro_contratacion, v_visitante);

    -- RR-42: establece el guía contratado.
    BEGIN
        INSERT INTO contrata_guia (nro_contratacion, rtn, codigo_licencia)
        VALUES (p_nro_contratacion, p_rtn, p_codigo_licencia);
    EXCEPTION WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'No hay un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;

    -- RR-43: establece la ruta fija contratada.
    INSERT INTO contrata_ruta (nro_contratacion, nombre_estado, nombre_municipio, nombre_ruta)
    VALUES (p_nro_contratacion, p_estado, p_municipio, p_ruta);

    -- RR-118: verifica la adscripción del guía a la ruta fija.
    PERFORM fn_verificar_contratacion_adscrita(p_nro_contratacion);
END;
$$;