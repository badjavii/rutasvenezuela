-- ============================================================
/**
 * @file database/03_reglas/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Reglas y operaciones de guias contrataciones.
 * @note Las restricciones conservan la autoridad del gestor.
 * @spec SDD-MR-01
 * @note Las firmas y el SQL de esta fase conservan su implementación original.
 */
-- ============================================================

-- 03_reglas/guias-contrataciones.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/guias-contrataciones/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Sección 8 de la spec: registrar un guía escribe el guía, su cuenta, sus idiomas,
-- sus especialidades y sus zonas en la misma transacción, y contratar escribe la
-- contratación con su visitante, su guía y su ruta: RR-37 a RR-43 se verifican al
-- confirmar. RR-117 se verifica al adscribir (y al quitar la zona de una ruta
-- adscrita, que dejaría la adscripción sin zona). RR-118 se verifica al contratar:
-- quitar después la adscripción (HU-28, criterio 3) no invalida las contrataciones
-- ya hechas. Las cascadas de ON UPDATE CASCADE (renombrar un guía, un municipio o
-- una ruta) cambian las tablas en pasos distintos; como estas reglas se verifican
-- al confirmar, ven el resultado final.

-- RR-37, RR-38, RR-39 y RR-40
-- ------------------------------------------------------------
/**
 * @brief Verificar guia.
 * @spec SDD-MR-01
 * @restriction RR-37, RR-38, RR-39, RR-40
 * @param p_rtn Registro turístico nacional del guía (guia.rtn%TYPE).
 * @param p_codigo_licencia Código de licencia del guía (guia.codigo_licencia%TYPE).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: guia, cuenta_guia, guia_idioma, guia_especialidad, trabaja.
 * @exception check_violation RR-37: el guía % % debe tener su cuenta.; RR-38: el guía % %
 * debe hablar al menos un idioma.; RR-39: el guía % % debe tener al menos una especialidad.;
 * RR-40: el guía % % debe tener al menos una zona asignada..
 *
 * @note Documentación previa conservada:
 * param[in] p_rtn Valor de rtn utilizado en la operación.
 * param[in] p_codigo_licencia Valor de codigo licencia utilizado en la operación.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-37, RR-38, RR-39, RR-40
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
    IF NOT EXISTS (SELECT 1 FROM cuenta_guia WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-37: el guía % % debe tener su cuenta.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM guia_idioma WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-38: el guía % % debe hablar al menos un idioma.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM guia_especialidad WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-39: el guía % % debe tener al menos una especialidad.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM trabaja WHERE rtn = p_rtn AND codigo_licencia = p_codigo_licencia) THEN
        RAISE EXCEPTION 'RR-40: el guía % % debe tener al menos una zona asignada.', p_rtn, p_codigo_licencia
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- RR-37, RR-38, RR-39 y RR-40: el guía nuevo o renombrado (NEW) y el guía del que se
-- quita una cuenta, idioma, especialidad o zona (OLD).
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición guia completo según el contrato de la capacidad.
 * @spec SDD-MR-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_guia.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_guia
 */
CREATE FUNCTION tf_guia_completo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_TABLE_NAME = 'guia' THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_guia(NEW.rtn, NEW.codigo_licencia);
    ELSE
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_guia(OLD.rtn, OLD.codigo_licencia);
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_guia_completo ante cambios en guia.
 * @spec SDD-MR-01
 * @event INSERT OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_guia_completo
    AFTER INSERT OR UPDATE OF rtn, codigo_licencia ON guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

/**
 * @brief Ejecuta tf_guia_completo ante cambios en cuenta_guia.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON cuenta_guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

/**
 * @brief Ejecuta tf_guia_completo ante cambios en guia_idioma.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_guia_idioma_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON guia_idioma
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

/**
 * @brief Ejecuta tf_guia_completo ante cambios en guia_especialidad.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_guia_especialidad_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON guia_especialidad
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

/**
 * @brief Ejecuta tf_guia_completo ante cambios en trabaja.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF rtn, codigo_licencia
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_guia_completo
 */
CREATE CONSTRAINT TRIGGER tg_trabaja_completo
    AFTER DELETE OR UPDATE OF rtn, codigo_licencia ON trabaja
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_guia_completo();

-- RR-41, RR-42 y RR-43
-- ------------------------------------------------------------
/**
 * @brief Verificar contratacion.
 * @spec SDD-MR-01
 * @restriction RR-41, RR-42, RR-43
 * @param p_nro nro (contratacion.nro_contratacion%TYPE).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: contratacion, contrata_visitante, contrata_guia,
 * contrata_ruta.
 * @exception check_violation RR-41: la contratación % debe tener el visitante que la hace.;
 * RR-42: la contratación % debe ser de un guía.; RR-43: la contratación % debe ser para una
 * ruta fija..
 *
 * @note Documentación previa conservada:
 * param[in] p_nro Valor de nro utilizado en la operación.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-41, RR-42, RR-43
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
    IF NOT EXISTS (SELECT 1 FROM contrata_visitante WHERE nro_contratacion = p_nro) THEN
        RAISE EXCEPTION 'RR-41: la contratación % debe tener el visitante que la hace.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM contrata_guia WHERE nro_contratacion = p_nro) THEN
        RAISE EXCEPTION 'RR-42: la contratación % debe ser de un guía.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM contrata_ruta WHERE nro_contratacion = p_nro) THEN
        RAISE EXCEPTION 'RR-43: la contratación % debe ser para una ruta fija.', p_nro
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- RR-41, RR-42 y RR-43: la contratación nueva (NEW) y la contratación de la que se
-- quita el visitante, el guía o la ruta (OLD).
-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición contratacion completa según el contrato de la capacidad.
 * @spec SDD-MR-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_contratacion.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_contratacion
 */
CREATE FUNCTION tf_contratacion_completa() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF TG_TABLE_NAME = 'contratacion' THEN
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_contratacion(NEW.nro_contratacion);
    ELSE
        -- Comprobar las reglas de integridad.
        PERFORM fn_verificar_contratacion(OLD.nro_contratacion);
    END IF;
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_contratacion_completa ante cambios en contratacion.
 * @spec SDD-MR-01
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contratacion_completa
    AFTER INSERT ON contratacion
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

/**
 * @brief Ejecuta tf_contratacion_completa ante cambios en contrata_visitante.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF nro_contratacion
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contrata_visitante_completa
    AFTER DELETE OR UPDATE OF nro_contratacion ON contrata_visitante
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

/**
 * @brief Ejecuta tf_contratacion_completa ante cambios en contrata_guia.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF nro_contratacion
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contrata_guia_completa
    AFTER DELETE OR UPDATE OF nro_contratacion ON contrata_guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

/**
 * @brief Ejecuta tf_contratacion_completa ante cambios en contrata_ruta.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE OF nro_contratacion
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_contratacion_completa
 */
CREATE CONSTRAINT TRIGGER tg_contrata_ruta_completa
    AFTER DELETE OR UPDATE OF nro_contratacion ON contrata_ruta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_completa();

-- RR-117: la adscripción nueva o cambiada (NEW en sirve) y la zona que se quita o
-- cambia (OLD en trabaja). Se rechaza si queda una adscripción del guía en ese
-- municipio sin su zona. La comprobación es una función para que adscribir y
-- modificar un guía avisen en la misma llamada; el trigger diferido la repite al
-- confirmar.
-- ------------------------------------------------------------
/**
 * @brief Comprueba que las adscripciones del guía en un municipio tienen esa zona.
 * @spec SDD-MR-01
 * @restriction RR-117
 * @param p_rtn Registro turístico nacional del guía (guia.rtn%TYPE).
 * @param p_codigo_licencia Código de licencia del guía (guia.codigo_licencia%TYPE).
 * @param p_estado Nombre del estado (trabaja.nombre_estado%TYPE).
 * @param p_municipio Nombre del municipio (trabaja.nombre_municipio%TYPE).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: sirve, trabaja.
 * @exception check_violation RR-117: el guía % % está adscrito a una ruta de %, %, que no es
 * una de sus zonas..
 *
 * @note Documentación previa conservada:
 * brief Comprueba que las adscripciones del guía en un municipio tienen esa zona.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * param[in] p_estado Estado del municipio.
 * param[in] p_municipio Municipio de las rutas adscritas.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-117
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

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición sirve en zona según el contrato de la capacidad.
 * @spec SDD-MR-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_zona_guia.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_zona_guia
 *
 * @note Documentación previa conservada:
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-117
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
    -- Comprobar las reglas de integridad.
    PERFORM fn_verificar_zona_guia(v_rtn, v_codigo_licencia, v_estado, v_municipio);
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_sirve_en_zona ante cambios en sirve.
 * @spec SDD-MR-01
 * @event INSERT OR UPDATE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_sirve_en_zona
 */
CREATE CONSTRAINT TRIGGER tg_sirve_en_zona
    AFTER INSERT OR UPDATE ON sirve
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sirve_en_zona();

/**
 * @brief Ejecuta tf_sirve_en_zona ante cambios en trabaja.
 * @spec SDD-MR-01
 * @event DELETE OR UPDATE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_sirve_en_zona
 */
CREATE CONSTRAINT TRIGGER tg_trabaja_en_zona
    AFTER DELETE OR UPDATE ON trabaja
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sirve_en_zona();

-- RR-118: al contratar, el guía está adscrito a la ruta fija contratada. Solo se
-- revisa al escribir el guía o la ruta de la contratación (INSERT); los UPDATE
-- llegan por ON UPDATE CASCADE al renombrar. sp_contratar_guia llama a la misma
-- función para avisar en la misma llamada.
-- ------------------------------------------------------------
/**
 * @brief Comprueba que el guía de una contratación está adscrito a su ruta fija.
 * @spec SDD-MR-01
 * @restriction RR-118
 * @param p_nro nro (contratacion.nro_contratacion%TYPE).
 * @return void. No devuelve un valor de negocio; la comprobación puede abortar con una
 * excepción.
 * @details Orígenes consultados: contrata_guia, contrata_ruta, sirve.
 * @exception check_violation RR-118: en la contratación %, el guía no está adscrito a la ruta
 * fija contratada..
 *
 * @note Documentación previa conservada:
 * brief Comprueba que el guía de una contratación está adscrito a su ruta fija.
 * param[in] p_nro Número de la contratación.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-118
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

-- ------------------------------------------------------------
/**
 * @brief Comprueba la condición contratacion guia adscrito según el contrato de la capacidad.
 * @spec SDD-MR-01
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_contratacion_adscrita.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Fija search_path a
 * rutasvzla, pg_temp.
 * @see fn_verificar_contratacion_adscrita
 *
 * @note Documentación previa conservada:
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-118
 */
CREATE FUNCTION tf_contratacion_guia_adscrito() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar las reglas de integridad.
    PERFORM fn_verificar_contratacion_adscrita(NEW.nro_contratacion);
    RETURN NULL;
END;
$$;

/**
 * @brief Ejecuta tf_contratacion_guia_adscrito ante cambios en contrata_guia.
 * @spec SDD-MR-01
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_contratacion_guia_adscrito
 */
CREATE CONSTRAINT TRIGGER tg_contrata_guia_adscrito
    AFTER INSERT ON contrata_guia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_guia_adscrito();

/**
 * @brief Ejecuta tf_contratacion_guia_adscrito ante cambios en contrata_ruta.
 * @spec SDD-MR-01
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al finalizar la transacción, salvo evaluación anticipada con
 * SET CONSTRAINTS. Permite cambios intermedios coordinados.
 * @see tf_contratacion_guia_adscrito
 */
CREATE CONSTRAINT TRIGGER tg_contrata_ruta_adscrito
    AFTER INSERT ON contrata_ruta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_contratacion_guia_adscrito();

-- ============================================================
-- Rutinas que llama la aplicación: HU-29.1 a HU-29.4 y HU-28 (administrador) y VA-3
-- (visitante). Cada una comprueba la cuenta con la función de identidad de su actor
-- (contrato de seguridad, sección 4). Las listas del guía llegan completas: idiomas
-- y especialidades como arreglos de texto, y zonas como arreglo JSON de
-- {"estado", "municipio"}. Guardarlas reemplaza las anteriores.
-- ============================================================

-- ------------------------------------------------------------
/**
 * @brief Calcula el hash bcrypt de la contraseña de un guía.
 * @spec SDD-MR-01
 * @param p_contrasena Contraseña recibida para la operación; no registrar su valor (TEXT).
 * @return TEXT. Resultado según los parámetros y las comprobaciones de la rutina.
 * @exception invalid_parameter_value La contraseña del guía debe tener entre 1 y 72 bytes..
 *
 * @note Documentación previa conservada:
 * brief Calcula el hash bcrypt de la contraseña de un guía.
 * param[in] p_contrasena Contraseña en claro, de 1 a 72 bytes (límite de bcrypt).
 * return Hash que se guarda en cuenta.
 * throws 22023: contraseña vacía o demasiado larga.
 * security Interna: sin EXECUTE para los roles. La contraseña no se guarda en claro.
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

-- ------------------------------------------------------------
/**
 * @brief Reemplaza los idiomas, las especialidades y las zonas de un guía.
 * @spec SDD-MR-01
 * @restriction RR-37, RR-40, RR-117
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_idiomas idiomas (VARCHAR[]).
 * @param p_especialidades especialidades (VARCHAR[]).
 * @param p_zonas zonas (JSONB).
 * @details Orígenes consultados: guia_idioma, guia_especialidad, trabaja, sirve. Escrituras
 * declaradas: DELETE FROM guia_idioma; DELETE FROM guia_especialidad; DELETE FROM trabaja;
 * INSERT INTO guia_idioma; INSERT INTO guia_especialidad; INSERT INTO trabaja. Delega
 * comprobaciones o cálculos en fn_verificar_guia, fn_verificar_zona_guia.
 * @exception invalid_parameter_value Las zonas del guía deben ser una lista de municipios..
 * @see fn_verificar_guia
 * @see fn_verificar_zona_guia
 *
 * @note Documentación previa conservada:
 * brief Reemplaza los idiomas, las especialidades y las zonas de un guía.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * param[in] p_idiomas Idiomas que habla.
 * param[in] p_especialidades Especialidades temáticas.
 * param[in] p_zonas Arreglo JSON de municipios {"estado", "municipio"}.
 * throws 22023: las zonas no son un arreglo.
 * throws 23503: una zona no existe.
 * throws 23514: queda sin idioma, especialidad o zona (RR-38 a RR-40), o una ruta
 * adscrita queda fuera de sus zonas (RR-117).
 * security Interna: sin EXECUTE para los roles.
 * rr RR-38, RR-39, RR-40, RR-117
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
    -- RR-37 a RR-40 y RR-117 se verifican de nuevo al confirmar; revisarlas aquí
    -- devuelve el error en la misma llamada.
    PERFORM fn_verificar_guia(p_rtn, p_codigo_licencia);
    PERFORM fn_verificar_zona_guia(p_rtn, p_codigo_licencia, s.nombre_estado, s.nombre_municipio)
    FROM sirve s
    WHERE s.rtn = p_rtn AND s.codigo_licencia = p_codigo_licencia
    GROUP BY s.nombre_estado, s.nombre_municipio;
END;
$$;

-- ------------------------------------------
-- HU-29.1: el guía, su cuenta con la contraseña en bcrypt (criterio 3) y sus listas
-- (criterio 2), en la misma operación (sección 8). La combinación de RTN y licencia
-- repetida la rechaza la clave (criterio 1). Una persona que también es visitante
-- tiene otra cuenta (criterio 4, RR-61).
-- ------------------------------------------------------------
/**
 * @brief Registra un guía con su cuenta, idiomas, especialidades y zonas.
 * @spec SDD-MR-01
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_acreditacion acreditacion (VARCHAR).
 * @param p_anios_trayectoria anios trayectoria (INTEGER).
 * @param p_tarifa_horaria tarifa horaria (NUMERIC).
 * @param p_contrasena Contraseña recibida para la operación; no registrar su valor (TEXT).
 * @param p_idiomas idiomas (VARCHAR[]).
 * @param p_especialidades especialidades (VARCHAR[]).
 * @param p_zonas zonas (JSONB).
 * @details Escrituras declaradas: INSERT INTO guia; INSERT INTO cuenta; INSERT INTO
 * cuenta_guia. Delega comprobaciones o cálculos en fn_administrador_actual,
 * fn_hash_contrasena_guia, sp_guardar_listas_guia.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_guia
 * @see sp_guardar_listas_guia
 *
 * @note Documentación previa conservada:
 * brief Registra un guía con su cuenta, idiomas, especialidades y zonas.
 * param[in] p_rtn Número de Registro Turístico Nacional.
 * param[in] p_codigo_licencia Código de licencia.
 * param[in] p_acreditacion Acreditación oficial.
 * param[in] p_anios_trayectoria Años de trayectoria.
 * param[in] p_tarifa_horaria Tarifa horaria.
 * param[in] p_contrasena Contraseña para entrar.
 * param[in] p_idiomas Idiomas que habla.
 * param[in] p_especialidades Especialidades temáticas.
 * param[in] p_zonas Arreglo JSON de municipios {"estado", "municipio"}.
 * throws 23505: ya existe un guía con ese RTN y esa licencia.
 * throws 23503: una zona no existe.
 * throws 23514: incumple RR-38 a RR-40 o RR-116.
 * throws 22023: contraseña inválida o zonas que no son una lista.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-37, RR-38, RR-39, RR-40, RR-116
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
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    BEGIN
        INSERT INTO guia (rtn, codigo_licencia, acreditacion, anios_trayectoria, tarifa_horaria)
        VALUES (p_rtn, p_codigo_licencia, p_acreditacion, p_anios_trayectoria, p_tarifa_horaria);
    EXCEPTION WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'Ya existe un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;
    INSERT INTO cuenta (contrasena) VALUES (fn_hash_contrasena_guia(p_contrasena))
        RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO cuenta_guia (rtn, codigo_licencia, id_cuenta) VALUES (p_rtn, p_codigo_licencia, v_cuenta);
    CALL sp_guardar_listas_guia(p_rtn, p_codigo_licencia, p_idiomas, p_especialidades, p_zonas);
END;
$$;

-- ------------------------------------------
-- Vistas de apoyo de los listados de guías. Cada una resume una lista hija por guía
-- (un renglón por guía que tiene algo en esa lista); v_guia_resumen las une a todas
-- con LEFT JOIN, así las consultas no ponen una subconsulta en el SELECT.
-- Sin GRANT: solo las leen las funciones SECURITY DEFINER de este archivo.
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de guia idiomas.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * guia_idioma. Agrupa las filas para obtener resultados por clave.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_idiomas AS
SELECT i.rtn, i.codigo_licencia, array_agg(i.idioma ORDER BY i.idioma) AS idiomas
FROM guia_idioma i
GROUP BY i.rtn, i.codigo_licencia;

/**
 * @brief Expone la relación auxiliar de guia especialidades.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * guia_especialidad. Agrupa las filas para obtener resultados por clave.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_especialidades AS
SELECT e.rtn, e.codigo_licencia, array_agg(e.especialidad ORDER BY e.especialidad) AS especialidades
FROM guia_especialidad e
GROUP BY e.rtn, e.codigo_licencia;

/**
 * @brief Expone la relación auxiliar de guia zonas.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * trabaja. Agrupa las filas para obtener resultados por clave. Construye agregados JSONB.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_zonas AS
SELECT t.rtn, t.codigo_licencia, count(*)::INTEGER AS zonas,
       jsonb_agg(jsonb_build_object('estado', t.nombre_estado, 'municipio', t.nombre_municipio)
                 ORDER BY t.nombre_estado, t.nombre_municipio) AS municipios
FROM trabaja t
GROUP BY t.rtn, t.codigo_licencia;

/**
 * @brief Expone la relación auxiliar de guia rutas.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos: sirve.
 * Agrupa las filas para obtener resultados por clave. Construye agregados JSONB.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_rutas AS
SELECT s.rtn, s.codigo_licencia, count(*)::INTEGER AS rutas,
       jsonb_agg(jsonb_build_object('estado', s.nombre_estado, 'municipio', s.nombre_municipio,
                                    'nombre_ruta', s.nombre_ruta)
                 ORDER BY s.nombre_estado, s.nombre_municipio, s.nombre_ruta) AS lista_rutas
FROM sirve s
GROUP BY s.rtn, s.codigo_licencia;

/**
 * @brief Expone la relación auxiliar de guia experiencias.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * dirige. Agrupa las filas para obtener resultados por clave.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_experiencias AS
SELECT d.rtn, d.codigo_licencia, count(*)::INTEGER AS experiencias
FROM dirige d
GROUP BY d.rtn, d.codigo_licencia;

/**
 * @brief Expone la relación auxiliar de guia contrataciones.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * contrata_guia. Agrupa las filas para obtener resultados por clave.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_contrataciones AS
SELECT c.rtn, c.codigo_licencia, count(*)::INTEGER AS contrataciones
FROM contrata_guia c
GROUP BY c.rtn, c.codigo_licencia;

-- Credenciales que validó el guía con su cuenta (valida, de Valeria).
/**
 * @brief Expone la relación auxiliar de guia validaciones.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos:
 * cuenta_guia, valida. Agrupa las filas para obtener resultados por clave.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
 */
CREATE VIEW v_guia_validaciones AS
SELECT cg.rtn, cg.codigo_licencia, count(*)::INTEGER AS validaciones
FROM cuenta_guia cg
JOIN valida v ON v.id_cuenta = cg.id_cuenta
GROUP BY cg.rtn, cg.codigo_licencia;

-- Un renglón por guía con todas sus listas; las vacías quedan en '{}', '[]' o 0.
/**
 * @brief Expone la relación auxiliar de guia resumen.
 * @spec SDD-MR-01
 * @details Vista convencional; su consulta se evalúa al utilizarla. Orígenes expresos: guia,
 * v_guia_idiomas, v_guia_especialidades, v_guia_zonas, v_guia_rutas, v_guia_experiencias,
 * v_guia_contrataciones, v_guia_validaciones.
 * @security La vista no constituye por sí sola una frontera de autorización; revisar su
 * propietario y los privilegios de fase 04.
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

-- ------------------------------------------
-- HU-29.2, criterio 1: el listado de guías con sus idiomas y especialidades.
-- ------------------------------------------------------------
/**
 * @brief Lista los guías registrados. Para V18 devuelve además los municipios de su zona y.
 * @spec SDD-MR-01
 * @return TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR,
 * anios_trayectoria INTEGER, tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades
 * VARCHAR[], zonas INTEGER, rutas INTEGER, municipios JSONB, experiencias INTEGER,
 * contrataciones INTEGER, validaciones INTEGER). Resultado según los parámetros y las
 * comprobaciones de la rutina.
 * @details Orígenes consultados: v_guia_resumen. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * brief Lista los guías registrados. Para V18 devuelve además los municipios de su zona y
 * cuántas experiencias dirige y cuántas contrataciones tiene (sección 8 de la spec).
 * return Resultado de tipo TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR,
 * anios_trayectoria INTEGER, tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades
 * VARCHAR[], zonas INTEGER, rutas INTEGER, municipios JSONB, experiencias INTEGER,
 * contrataciones INTEGER, validaciones INTEGER).
 * security Resuelve la identidad mediante fn_administrador_actual.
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
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    RETURN QUERY
        SELECT g.rtn, g.codigo_licencia, g.acreditacion, g.anios_trayectoria, g.tarifa_horaria,
               g.idiomas, g.especialidades, g.zonas, g.rutas, g.municipios,
               g.experiencias, g.contrataciones, g.validaciones
        FROM v_guia_resumen g
        ORDER BY g.rtn, g.codigo_licencia;
END;
$$;

-- ------------------------------------------
-- HU-29.2, criterio 2: todos los datos de un guía, con sus zonas y sus rutas.
-- ------------------------------------------------------------
/**
 * @brief Muestra un guía con todos sus datos.
 * @spec SDD-MR-01
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @return TABLE (acreditacion VARCHAR, anios_trayectoria INTEGER, tarifa_horaria NUMERIC,
 * idiomas VARCHAR[], especialidades VARCHAR[], zonas JSONB, rutas JSONB). Resultado según los
 * parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: v_guia_resumen. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No hay un guía con RTN % y licencia %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * brief Muestra un guía con todos sus datos.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * return Resultado de tipo TABLE (acreditacion VARCHAR, anios_trayectoria INTEGER,
 * tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades VARCHAR[], zonas JSONB, rutas
 * JSONB).
 * throws P0002: el guía no existe.
 * security Resuelve la identidad mediante fn_administrador_actual.
 */
CREATE FUNCTION fn_consultar_guia(p_rtn VARCHAR, p_codigo_licencia VARCHAR)
RETURNS TABLE (acreditacion VARCHAR, anios_trayectoria INTEGER, tarifa_horaria NUMERIC, idiomas VARCHAR[],
               especialidades VARCHAR[], zonas JSONB, rutas JSONB)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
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

-- ------------------------------------------
-- HU-29.3: cualquier dato, incluso el RTN y la licencia (criterio 1); cambiarlos
-- arrastra su cuenta, listas, rutas y contrataciones (ON UPDATE CASCADE). La
-- combinación de otro guía se rechaza (criterio 2). p_contrasena en NULL conserva
-- la que tiene.
-- ------------------------------------------------------------
/**
 * @brief Modifica un guía.
 * @spec SDD-MR-01
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_nuevo_rtn nuevo rtn (VARCHAR).
 * @param p_nuevo_codigo_licencia nuevo codigo licencia (VARCHAR).
 * @param p_acreditacion acreditacion (VARCHAR).
 * @param p_anios_trayectoria anios trayectoria (INTEGER).
 * @param p_tarifa_horaria tarifa horaria (NUMERIC).
 * @param p_contrasena Contraseña recibida para la operación; no registrar su valor (TEXT).
 * @param p_idiomas idiomas (VARCHAR[]).
 * @param p_especialidades especialidades (VARCHAR[]).
 * @param p_zonas zonas (JSONB).
 * @details Orígenes consultados: guia, cuenta_guia. Escrituras declaradas: UPDATE guia;
 * UPDATE cuenta. Delega comprobaciones o cálculos en fn_administrador_actual,
 * fn_hash_contrasena_guia, sp_guardar_listas_guia.
 * @note Bloqueos explícitos de filas: FOR UPDATE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No hay un guía con RTN % y licencia %..
 * @see fn_administrador_actual
 * @see fn_hash_contrasena_guia
 * @see sp_guardar_listas_guia
 *
 * @note Documentación previa conservada:
 * brief Modifica un guía.
 * param[in] p_rtn RTN actual.
 * param[in] p_codigo_licencia Código de licencia actual.
 * param[in] p_nuevo_rtn RTN nuevo.
 * param[in] p_nuevo_codigo_licencia Código de licencia nuevo.
 * param[in] p_acreditacion Acreditación oficial.
 * param[in] p_anios_trayectoria Años de trayectoria.
 * param[in] p_tarifa_horaria Tarifa horaria.
 * param[in] p_contrasena Contraseña nueva, o NULL para conservarla.
 * param[in] p_idiomas Idiomas que habla.
 * param[in] p_especialidades Especialidades temáticas.
 * param[in] p_zonas Arreglo JSON de municipios {"estado", "municipio"}.
 * throws P0002: el guía no existe.
 * throws 23505: ya existe otro guía con el RTN y la licencia nuevos.
 * throws 23514: incumple RR-38 a RR-40, RR-116 o RR-117.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-38, RR-39, RR-40, RR-116, RR-117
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
    -- Comprobar la identidad del actor.
    PERFORM fn_administrador_actual();
    -- Bloquear el guía: otra modificación o eliminación del mismo guía espera a esta.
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

-- ------------------------------------------
-- HU-29.4: sin rutas adscritas, experiencias que dirija, contrataciones ni
-- credenciales validadas se elimina, junto con su cuenta (criterio 1, sección 8).
-- Con alguna de ellas, las claves con ON DELETE RESTRICT lo impiden y el mensaje
-- dice qué tiene (criterio 2).
-- ------------------------------------------------------------
/**
 * @brief Elimina un guía y su cuenta.
 * @spec SDD-MR-01
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @details Orígenes consultados: guia, cuenta_guia, cuenta. Escrituras declaradas: DELETE
 * FROM guia; DELETE FROM cuenta. Delega comprobaciones o cálculos en fn_administrador_actual.
 * @note Bloqueos explícitos de filas: FOR UPDATE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No hay un guía con RTN % y licencia %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * brief Elimina un guía y su cuenta.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * throws P0002: el guía no existe.
 * throws 23001: tiene rutas, experiencias, contrataciones o credenciales validadas.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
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
    -- Comprobar la identidad del actor.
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
    -- Borra en cascada su cuenta_guia, idiomas, especialidades y zonas; después, la cuenta.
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

-- ------------------------------------------
-- HU-28, criterios 1 y 2: adscribir un guía registrado a una ruta fija, en una de sus
-- zonas (RR-117). La ficha de la ruta con sus guías (criterio 4) es
-- fn_consultar_ruta_fija, de rutas-gestion.
-- ------------------------------------------------------------
/**
 * @brief Adscribe un guía a una ruta fija.
 * @spec SDD-MR-01
 * @restriction RR-117
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 * @details Escrituras declaradas: INSERT INTO sirve. Delega comprobaciones o cálculos en
 * fn_administrador_actual, fn_verificar_zona_guia.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 * @see fn_verificar_zona_guia
 *
 * @note Documentación previa conservada:
 * brief Adscribe un guía a una ruta fija.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta fija.
 * throws 23503: el guía no está registrado o la ruta fija no existe.
 * throws 23505: el guía ya está adscrito a esa ruta.
 * throws 23514: la ruta está fuera de las zonas del guía (RR-117).
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-117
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
    -- Comprobar la identidad del actor.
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
    -- RR-117 se repite al confirmar; revisarla aquí devuelve el error en la misma llamada.
    PERFORM fn_verificar_zona_guia(p_rtn, p_codigo_licencia, p_estado, p_municipio);
END;
$$;

-- ------------------------------------------
-- HU-28, criterio 3: quitar la adscripción. Las contrataciones ya hechas se conservan
-- (RR-118 se verifica solo al contratar).
-- ------------------------------------------------------------
/**
 * @brief Quita la adscripción de un guía a una ruta fija.
 * @spec SDD-MR-01
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 * @details Orígenes consultados: sirve. Escrituras declaradas: DELETE FROM sirve. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found El guía % % no está adscrito a la ruta %..
 * @see fn_administrador_actual
 *
 * @note Documentación previa conservada:
 * brief Quita la adscripción de un guía a una ruta fija.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta fija.
 * throws P0002: el guía no está adscrito a esa ruta.
 * security Resuelve la identidad mediante fn_administrador_actual.
 * transaction Participa en la transacción del invocador.
 */
CREATE PROCEDURE sp_quitar_adscripcion(
    p_rtn VARCHAR, p_codigo_licencia VARCHAR, p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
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

-- ------------------------------------------
-- VA-3, criterio 1: al elegir una ruta fija, sus guías con idiomas, especialidades y
-- tarifa horaria.
-- ------------------------------------------------------------
/**
 * @brief Lista los guías adscritos a una ruta fija, para el visitante.
 * @spec SDD-MR-01
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 * @return TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR,
 * anios_trayectoria INTEGER, tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades
 * VARCHAR[]). Resultado según los parámetros y las comprobaciones de la rutina.
 * @details Orígenes consultados: ruta_fija, sirve, v_guia_resumen. Delega comprobaciones o
 * cálculos en fn_visitante_actual.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found La ruta fija % no existe en %, %..
 * @see fn_visitante_actual
 *
 * @note Documentación previa conservada:
 * brief Lista los guías adscritos a una ruta fija, para el visitante.
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta fija.
 * return Resultado de tipo TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR,
 * anios_trayectoria INTEGER, tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades
 * VARCHAR[]).
 * throws P0002: la ruta fija no existe.
 * security Resuelve la identidad mediante fn_visitante_actual.
 */
CREATE FUNCTION fn_consultar_guias_ruta(p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR)
RETURNS TABLE (rtn VARCHAR, codigo_licencia VARCHAR, acreditacion VARCHAR, anios_trayectoria INTEGER,
               tarifa_horaria NUMERIC, idiomas VARCHAR[], especialidades VARCHAR[])
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar la identidad del actor.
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

-- ------------------------------------------
-- VA-3, criterios 2 y 3: la contratación con el visitante de la sesión, el guía, la
-- ruta fija y la fecha del recorrido acompañado; el número lo genera el gestor
-- (sección 8). Solo guías adscritos a esa ruta (RR-118, que el trigger diferido
-- repite al confirmar).
-- ------------------------------------------------------------
/**
 * @brief Contrata un guía adscrito a una ruta fija.
 * @spec SDD-MR-01
 * @param p_rtn Registro turístico nacional del guía (VARCHAR).
 * @param p_codigo_licencia Código de licencia del guía (VARCHAR).
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 * @param p_fecha Fecha u hora de la operación (DATE).
 * @param[out] p_nro_contratacion nro contratacion (INTEGER).
 * @details Orígenes consultados: ruta_fija. Escrituras declaradas: INSERT INTO contratacion;
 * INSERT INTO contrata_visitante; INSERT INTO contrata_guia; INSERT INTO contrata_ruta.
 * Delega comprobaciones o cálculos en fn_visitante_actual,
 * fn_verificar_contratacion_adscrita.
 * @note Bloqueos explícitos de filas: FOR SHARE. Se mantienen según la transacción del
 * llamador.
 * @security Ejecuta con los privilegios del propietario, no del invocador. Resuelve o
 * verifica identidad mediante fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found La ruta fija % no existe en %, %..
 * @see fn_visitante_actual
 * @see fn_verificar_contratacion_adscrita
 *
 * @note Documentación previa conservada:
 * brief Contrata un guía adscrito a una ruta fija.
 * param[in] p_rtn RTN del guía.
 * param[in] p_codigo_licencia Código de licencia del guía.
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta fija.
 * param[in] p_fecha Día del recorrido acompañado.
 * param[out] p_nro_contratacion Número que genera el gestor.
 * throws P0002: la ruta fija no existe.
 * throws 23503: el guía no está registrado.
 * throws 23514: el guía no está adscrito a la ruta (RR-118).
 * security Resuelve la identidad mediante fn_visitante_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-24, RR-25, RR-26, RR-41, RR-42, RR-43, RR-118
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
    -- Comprobar la identidad del actor.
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
    INSERT INTO contrata_visitante (nro_contratacion, cedula_pasaporte) VALUES (p_nro_contratacion, v_visitante);
    BEGIN
        INSERT INTO contrata_guia (nro_contratacion, rtn, codigo_licencia)
        VALUES (p_nro_contratacion, p_rtn, p_codigo_licencia);
    EXCEPTION WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        RAISE EXCEPTION 'No hay un guía con RTN % y licencia %.', p_rtn, p_codigo_licencia
            USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
    END;
    INSERT INTO contrata_ruta (nro_contratacion, nombre_estado, nombre_municipio, nombre_ruta)
    VALUES (p_nro_contratacion, p_estado, p_municipio, p_ruta);
    PERFORM fn_verificar_contratacion_adscrita(p_nro_contratacion);
END;
$$;
