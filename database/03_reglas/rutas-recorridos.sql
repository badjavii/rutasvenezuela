-- ============================================================
/**
 * @file database/03_reglas/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Gestiona el inicio, seguimiento, finalización y consulta de
 * recorridos turísticos.
 * @spec SDD-MR-05
 *
 * @views
 * 1. v_recorrido_pasos
 *
 * @functions
 * 1. tf_recorrido_con_visitante
 * 2. tf_recorrido_con_ruta
 * 3. tf_sobre_ruta_permitida
 * 4. tf_transita_paso_valido
 * 5. tf_recorrido_pasos_en_rango
 * 6. fn_verificar_recorrido_completo
 * 7. tf_recorrido_completo
 * 8. fn_consultar_mis_recorridos
 * 9. fn_consultar_mi_recorrido
 *
 * @procedures
 * 1. sp_iniciar_recorrido
 * 2. sp_registrar_paso
 * 3. sp_terminar_recorrido
 *
 * @triggers
 * 1. tg_recorrido_con_visitante
 * 2. tg_realiza_con_visitante
 * 3. tg_recorrido_con_ruta
 * 4. tg_sobre_con_ruta
 * 5. tg_sobre_ruta_permitida
 * 6. tg_realiza_ruta_permitida
 * 7. tg_transita_paso_valido
 * 8. tg_recorrido_pasos_en_rango
 * 9. tg_recorrido_completo
 *
 * @pre Las relaciones y restricciones de las fases 01 y 02 deben existir. Las
 * rutinas auxiliares de otras capacidades deben estar disponibles cuando se
 * invoquen.
 *
 * @note Implementa HU-21. RR-44, RR-45, RR-112 y RR-115 se verifican de
 * manera diferida; RR-114 se comprueba al registrar o cambiar la hora de un
 * paso y al cambiar el intervalo del recorrido. Los cambios posteriores en la
 * ruta no revalidan el historial: los triggers no se instalan sobre las
 * tablas de gestión de rutas. Los cambios de claves por cascada no equivalen
 * a nuevos pasos.
 *
 * @security Las rutinas funcionales resuelven al visitante actual y
 * comprueban la pertenencia del recorrido. Las funciones de trigger aplican
 * integridad, no autenticación.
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

-- Qué hace: Revisa que todo recorrido tenga el visitante que lo hace (RR-44).
/**
 * @brief Comprueba la participación obligatoria del visitante en el
 * recorrido.
 *
 * @restriction RR-44
 *
 * @return TRIGGER. Retorna NULL en un disparador AFTER.
 *
 * @details Obtiene id_recorrido desde NEW cuando el disparo procede de
 * recorrido y desde OLD cuando procede de realiza. Si el recorrido todavía
 * existe pero no tiene asociación en realiza, rechaza el estado final
 * (RR-44).
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @exception check_violation RR-44: el recorrido % debe tener el visitante
 * que lo hace.
 */
CREATE FUNCTION tf_recorrido_con_visitante() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_id recorrido.id_recorrido%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'recorrido' THEN
        v_id := NEW.id_recorrido;
    ELSE
        v_id := OLD.id_recorrido;
    END IF;
    IF EXISTS (SELECT 1 FROM recorrido WHERE id_recorrido = v_id)
       AND NOT EXISTS (SELECT 1 FROM realiza WHERE id_recorrido = v_id) THEN
        RAISE EXCEPTION 'RR-44: el recorrido % debe tener el visitante que lo hace.', v_id
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar en recorrido: revisa que todo recorrido tenga el visitante que lo hace (RR-44); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en recorrido.
 *
 * @event INSERT
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_recorrido_con_visitante al producirse INSERT en
 * recorrido. Al ser un trigger de restricción inicialmente diferido,
 * comprueba el estado al confirmar la transacción, salvo que SET CONSTRAINTS
 * adelante la comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_recorrido_con_visitante
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_con_visitante
    AFTER INSERT ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_visitante();

-- Qué hace: Al borrar o modificar en realiza: revisa que todo recorrido tenga el visitante que lo hace (RR-44); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en realiza.
 *
 * @event DELETE OR UPDATE OF id_recorrido
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_recorrido_con_visitante al producirse DELETE OR UPDATE
 * OF id_recorrido en realiza. Al ser un trigger de restricción inicialmente
 * diferido, comprueba el estado al confirmar la transacción, salvo que SET
 * CONSTRAINTS adelante la comprobación. Esto permite cambios intermedios
 * coordinados.
 *
 * @see tf_recorrido_con_visitante
 */
CREATE CONSTRAINT TRIGGER tg_realiza_con_visitante
    AFTER DELETE OR UPDATE OF id_recorrido ON realiza
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_visitante();

-- Qué hace: Revisa que todo recorrido sea sobre una ruta (RR-45).
/**
 * @brief Comprueba la asociación obligatoria entre recorrido y ruta.
 *
 * @restriction RR-45
 *
 * @return TRIGGER. Retorna NULL en un disparador AFTER.
 *
 * @details Obtiene la identidad del recorrido desde NEW u OLD según la tabla
 * que origina el disparo. Exige una fila en sobre únicamente si el recorrido
 * todavía existe; permite la eliminación coordinada del recorrido (RR-45).
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @exception check_violation RR-45: el recorrido % debe ser sobre una ruta.
 */
CREATE FUNCTION tf_recorrido_con_ruta() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_id recorrido.id_recorrido%TYPE;
BEGIN
    IF TG_TABLE_NAME = 'recorrido' THEN
        v_id := NEW.id_recorrido;
    ELSE
        v_id := OLD.id_recorrido;
    END IF;
    IF EXISTS (SELECT 1 FROM recorrido WHERE id_recorrido = v_id)
       AND NOT EXISTS (SELECT 1 FROM sobre WHERE id_recorrido = v_id) THEN
        RAISE EXCEPTION 'RR-45: el recorrido % debe ser sobre una ruta.', v_id
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar en recorrido: revisa que todo recorrido sea sobre una ruta (RR-45); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en recorrido.
 *
 * @event INSERT
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_recorrido_con_ruta al producirse INSERT en recorrido. Al
 * ser un trigger de restricción inicialmente diferido, comprueba el estado al
 * confirmar la transacción, salvo que SET CONSTRAINTS adelante la
 * comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_recorrido_con_ruta
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_con_ruta
    AFTER INSERT ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_ruta();

-- Qué hace: Al borrar o modificar en sobre: revisa que todo recorrido sea sobre una ruta (RR-45); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en sobre.
 *
 * @event DELETE OR UPDATE OF id_recorrido
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_recorrido_con_ruta al producirse DELETE OR UPDATE OF
 * id_recorrido en sobre. Al ser un trigger de restricción inicialmente
 * diferido, comprueba el estado al confirmar la transacción, salvo que SET
 * CONSTRAINTS adelante la comprobación. Esto permite cambios intermedios
 * coordinados.
 *
 * @see tf_recorrido_con_ruta
 */
CREATE CONSTRAINT TRIGGER tg_sobre_con_ruta
    AFTER DELETE OR UPDATE OF id_recorrido ON sobre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_ruta();

-- Qué hace: Impide recorrer una ruta privada ajena (RR-112).
/**
 * @brief Comprueba que la ruta sea permitida al iniciar un recorrido.
 *
 * @restriction RR-112
 *
 * @return TRIGGER. Retorna NULL.
 *
 * @details Recupera sobre y realiza mediante NEW.id_recorrido. Si todavía
 * falta una asociación, deja la comprobación de existencia a RR-44 o RR-45.
 * Cuando ambas existen exige una ruta fija, dinámica pública o creada por el
 * mismo visitante, mediante tres predicados EXISTS. Implementa RR-112 al
 * iniciar el recorrido, no al cambiar después la visibilidad.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @exception check_violation RR-112: el recorrido % no puede ser sobre la
 * ruta % (%, %): solo rutas fijas, dinámicas públicas o las del propio
 * visitante.
 */
CREATE FUNCTION tf_sobre_ruta_permitida() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_sobre sobre%ROWTYPE;
    v_visitante realiza.cedula_pasaporte%TYPE;
BEGIN
    SELECT * INTO v_sobre FROM sobre WHERE id_recorrido = NEW.id_recorrido;
    SELECT cedula_pasaporte INTO v_visitante FROM realiza WHERE id_recorrido = NEW.id_recorrido;
    IF v_sobre.id_recorrido IS NULL OR v_visitante IS NULL THEN
        RETURN NULL;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ruta_fija
                   WHERE nombre_estado = v_sobre.nombre_estado AND nombre_municipio = v_sobre.nombre_municipio
                     AND nombre_ruta = v_sobre.nombre_ruta)
       AND NOT EXISTS (SELECT 1 FROM ruta_dinamica
                       WHERE nombre_estado = v_sobre.nombre_estado AND nombre_municipio = v_sobre.nombre_municipio
                         AND nombre_ruta = v_sobre.nombre_ruta AND visibilidad = 'pública')
       AND NOT EXISTS (SELECT 1 FROM crea
                       WHERE nombre_estado = v_sobre.nombre_estado AND nombre_municipio = v_sobre.nombre_municipio
                         AND nombre_ruta = v_sobre.nombre_ruta AND cedula_pasaporte = v_visitante) THEN
        RAISE EXCEPTION 'RR-112: el recorrido % no puede ser sobre la ruta % (%, %): solo rutas fijas, dinámicas públicas o las del propio visitante.',
            NEW.id_recorrido, v_sobre.nombre_ruta, v_sobre.nombre_municipio, v_sobre.nombre_estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar en sobre: impide recorrer una ruta privada ajena (RR-112); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en sobre.
 *
 * @event INSERT
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_sobre_ruta_permitida al producirse INSERT en sobre. Al
 * ser un trigger de restricción inicialmente diferido, comprueba el estado al
 * confirmar la transacción, salvo que SET CONSTRAINTS adelante la
 * comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_sobre_ruta_permitida
 */
CREATE CONSTRAINT TRIGGER tg_sobre_ruta_permitida
    AFTER INSERT ON sobre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sobre_ruta_permitida();

-- Qué hace: Al insertar en realiza: impide recorrer una ruta privada ajena (RR-112); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en realiza.
 *
 * @event INSERT
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_sobre_ruta_permitida al producirse INSERT en realiza. Al
 * ser un trigger de restricción inicialmente diferido, comprueba el estado al
 * confirmar la transacción, salvo que SET CONSTRAINTS adelante la
 * comprobación. Esto permite cambios intermedios coordinados.
 *
 * @see tf_sobre_ruta_permitida
 */
CREATE CONSTRAINT TRIGGER tg_realiza_ruta_permitida
    AFTER INSERT ON realiza
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sobre_ruta_permitida();

-- Qué hace: Revisa que el hito marcado sea de la ruta y que el paso caiga entre inicio y fin (RR-114).
/**
 * @brief Verifica la pertenencia del hito a la ruta y la validez temporal del
 * paso.
 *
 * @restriction RR-114
 *
 * @return TRIGGER. Retorna NULL.
 *
 * @details Une sobre con conforma y comprueba la clave completa del hito de
 * NEW. Recupera después el recorrido y rechaza fechas anteriores al inicio o
 * posteriores al fin. Si aún no existe fin, la comparación con NULL no impone
 * un límite superior. RR-114 se evalúa al insertar un paso o modificar su
 * hora, no al renombrar el hito por cascada.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @exception check_violation RR-114: el hito % no es parte de la ruta del
 * recorrido %.; RR-114: el paso por % debe ocurrir entre el inicio y el fin
 * del recorrido %.
 */
CREATE FUNCTION tf_transita_paso_valido() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_recorrido recorrido%ROWTYPE;
BEGIN
    IF NOT EXISTS (SELECT 1
                   FROM sobre s
                   JOIN conforma c ON c.estado_ruta = s.nombre_estado
                                  AND c.municipio_ruta = s.nombre_municipio
                                  AND c.nombre_ruta = s.nombre_ruta
                   WHERE s.id_recorrido = NEW.id_recorrido
                     AND c.estado_hito = NEW.nombre_estado AND c.municipio_hito = NEW.nombre_municipio
                     AND c.parroquia_hito = NEW.nombre_parroquia AND c.nombre_hito = NEW.nombre_hito) THEN
        RAISE EXCEPTION 'RR-114: el hito % no es parte de la ruta del recorrido %.',
            NEW.nombre_hito, NEW.id_recorrido
            USING ERRCODE = 'check_violation';
    END IF;
    SELECT * INTO v_recorrido FROM recorrido WHERE id_recorrido = NEW.id_recorrido;
    IF NEW.fecha_hora_paso < v_recorrido.fecha_hora_inicio
       OR NEW.fecha_hora_paso > v_recorrido.fecha_hora_fin THEN
        RAISE EXCEPTION 'RR-114: el paso por % debe ocurrir entre el inicio y el fin del recorrido %.',
            NEW.nombre_hito, NEW.id_recorrido
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en transita: revisa que el hito marcado sea de la ruta y que el paso caiga entre inicio y fin (RR-114).
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en transita.
 *
 * @event INSERT OR UPDATE OF fecha_hora_paso
 *
 * @timing AFTER
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_transita_paso_valido al producirse INSERT OR UPDATE OF
 * fecha_hora_paso en transita. Se ejecuta después de la operación indicada,
 * por cada fila afectada; no espera hasta el cierre de la transacción.
 *
 * @see tf_transita_paso_valido
 */
CREATE TRIGGER tg_transita_paso_valido
    AFTER INSERT OR UPDATE OF fecha_hora_paso ON transita
    FOR EACH ROW EXECUTE FUNCTION tf_transita_paso_valido();

-- Qué hace: Revisa que los pasos sigan dentro del inicio y el fin si cambian las fechas del recorrido (RR-114).
/**
 * @brief Comprueba que los pasos existentes permanezcan dentro del intervalo
 * del recorrido.
 *
 * @restriction RR-114
 *
 * @return TRIGGER. Retorna NULL.
 *
 * @details Consulta transita para detectar pasos del recorrido de NEW
 * anteriores al inicio o posteriores al fin. Se ejecuta al modificar las
 * fechas del recorrido, complementando la validación individual de pasos de
 * RR-114.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @exception check_violation RR-114: el recorrido % tiene pasos fuera de su
 * inicio y su fin.
 */
CREATE FUNCTION tf_recorrido_pasos_en_rango() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM transita
               WHERE id_recorrido = NEW.id_recorrido
                 AND (fecha_hora_paso < NEW.fecha_hora_inicio OR fecha_hora_paso > NEW.fecha_hora_fin)) THEN
        RAISE EXCEPTION 'RR-114: el recorrido % tiene pasos fuera de su inicio y su fin.', NEW.id_recorrido
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al modificar en recorrido: revisa que los pasos sigan dentro del inicio y el fin si cambian las fechas del recorrido (RR-114).
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en recorrido.
 *
 * @event UPDATE OF fecha_hora_inicio, fecha_hora_fin
 *
 * @timing AFTER
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_recorrido_pasos_en_rango al producirse UPDATE OF
 * fecha_hora_inicio, fecha_hora_fin en recorrido. Se ejecuta después de la
 * operación indicada, por cada fila afectada; no espera hasta el cierre de la
 * transacción.
 *
 * @see tf_recorrido_pasos_en_rango
 */
CREATE TRIGGER tg_recorrido_pasos_en_rango
    AFTER UPDATE OF fecha_hora_inicio, fecha_hora_fin ON recorrido
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_pasos_en_rango();

-- Qué hace: Revisa que un recorrido «completado» haya pasado por todos los hitos (RR-115).
/**
 * @brief Comprueba la cobertura de los hitos de un recorrido completado.
 *
 * @restriction RR-115
 *
 * @param p_id_recorrido Identificador del recorrido
 * (recorrido.id_recorrido%TYPE).
 *
 * @return VOID. Finaliza sin valor o señala incumplimiento de RR-115.
 *
 * @details Comprueba la condición de recorrido completado y busca hitos de la
 * secuencia de la ruta que no tengan paso correspondiente en transita. RR-115
 * exige cobertura completa; no se exige esa cobertura al abandonar un
 * recorrido.
 *
 * @security Auxiliar de uso interno que utiliza los privilegios del
 * invocador; no autentica por sí mismo a los actores.
 *
 * @exception check_violation RR-115: el recorrido % está completado y le
 * falta pasar por algún hito de su ruta.
 */
CREATE FUNCTION fn_verificar_recorrido_completo(p_id_recorrido recorrido.id_recorrido%TYPE) RETURNS void
LANGUAGE plpgsql
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_id recorrido.id_recorrido%TYPE := p_id_recorrido;
BEGIN
    IF EXISTS (SELECT 1
               FROM recorrido x
               JOIN sobre s ON s.id_recorrido = x.id_recorrido
               JOIN conforma c ON c.estado_ruta = s.nombre_estado
                              AND c.municipio_ruta = s.nombre_municipio
                              AND c.nombre_ruta = s.nombre_ruta
               WHERE x.id_recorrido = v_id
                 AND x.estado_recorrido = 'completado'
                 AND NOT EXISTS (SELECT 1 FROM transita t
                                 WHERE t.id_recorrido = x.id_recorrido
                                   AND t.nombre_estado = c.estado_hito AND t.nombre_municipio = c.municipio_hito
                                   AND t.nombre_parroquia = c.parroquia_hito AND t.nombre_hito = c.nombre_hito)) THEN
        RAISE EXCEPTION 'RR-115: el recorrido % está completado y le falta pasar por algún hito de su ruta.', v_id
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

-- Qué hace: Revisa que el recorrido completado pase por todos los hitos (RR-115).
/**
 * @brief Delega la verificación de cobertura de un recorrido completado.
 *
 * @return TRIGGER. Retorna NULL.
 *
 * @details Utiliza la identidad de NEW para invocar
 * fn_verificar_recorrido_completo. La comprobación diferida permite registrar
 * el último paso y finalizar dentro de una misma transacción.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La función de trigger
 * comprueba integridad; no autentica actores.
 *
 * @see fn_verificar_recorrido_completo
 */
CREATE FUNCTION tf_recorrido_completo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
BEGIN
    -- Comprobar las reglas de integridad.
    PERFORM fn_verificar_recorrido_completo(NEW.id_recorrido);
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar o modificar en recorrido: revisa que el recorrido completado pase por todos los hitos (RR-115); se comprueba al COMMIT.
/**
 * @brief Revalida las condiciones de integridad correspondientes a los
 * cambios en recorrido.
 *
 * @event INSERT OR UPDATE OF estado_recorrido
 *
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 *
 * @granularity FOR EACH ROW
 *
 * @details Invoca tf_recorrido_completo al producirse INSERT OR UPDATE OF
 * estado_recorrido en recorrido. Al ser un trigger de restricción
 * inicialmente diferido, comprueba el estado al confirmar la transacción,
 * salvo que SET CONSTRAINTS adelante la comprobación. Esto permite cambios
 * intermedios coordinados.
 *
 * @see tf_recorrido_completo
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_completo
    AFTER INSERT OR UPDATE OF estado_recorrido ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_completo();

-- Qué hace: Inicia un recorrido del visitante de la sesión sobre una ruta que puede ver (RR-112).
/**
 * @brief Crea un recorrido del visitante actual sobre una ruta permitida.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @param[out] p_id_recorrido Identificador del recorrido generado por la
 * inserción (INTEGER).
 *
 * @details Resuelve al visitante y verifica la visibilidad de la ruta,
 * permitiendo las fijas, dinámicas públicas y dinámicas propias. Bloquea la
 * fila general mediante FOR SHARE OF r para impedir su eliminación
 * concurrente durante el inicio.
 *
 * Inserta recorrido con la hora del gestor mediante clock_timestamp(),
 * recupera el identificador generado en el parámetro OUT y crea las
 * asociaciones realiza y sobre. Las restricciones diferidas comprueban RR-44,
 * RR-45 y RR-112. Implementa HU-21.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found No hay una ruta llamada % en %, % que puedas
 * recorrer.
 *
 * @see fn_visitante_actual
 */
CREATE PROCEDURE sp_iniciar_recorrido(
    p_estado VARCHAR, p_municipio VARCHAR, p_ruta VARCHAR, OUT p_id_recorrido INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    -- La ruta queda bloqueada en modo compartido: no se elimina mientras empieza el recorrido.
    PERFORM 1
    FROM ruta_turistica r
    LEFT JOIN ruta_fija f ON f.nombre_estado = r.nombre_estado AND f.nombre_municipio = r.nombre_municipio
                         AND f.nombre_ruta = r.nombre_ruta
    LEFT JOIN ruta_dinamica d ON d.nombre_estado = r.nombre_estado AND d.nombre_municipio = r.nombre_municipio
                             AND d.nombre_ruta = r.nombre_ruta
    LEFT JOIN crea c ON c.nombre_estado = r.nombre_estado AND c.nombre_municipio = r.nombre_municipio
                    AND c.nombre_ruta = r.nombre_ruta
    WHERE r.nombre_estado = p_estado AND r.nombre_municipio = p_municipio AND r.nombre_ruta = p_ruta
      AND (f.nombre_ruta IS NOT NULL OR d.visibilidad = 'pública' OR c.cedula_pasaporte = v_visitante)
    FOR SHARE OF r;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay una ruta llamada % en %, % que puedas recorrer.', p_ruta, p_municipio, p_estado
            USING ERRCODE = 'no_data_found';
    END IF;
    INSERT INTO recorrido (fecha_hora_inicio) VALUES (clock_timestamp()::TIMESTAMP)
        RETURNING id_recorrido INTO p_id_recorrido;
    INSERT INTO realiza (id_recorrido, cedula_pasaporte) VALUES (p_id_recorrido, v_visitante);
    INSERT INTO sobre (id_recorrido, nombre_estado, nombre_municipio, nombre_ruta)
    VALUES (p_id_recorrido, p_estado, p_municipio, p_ruta);
END;
$$;

-- Qué hace: Guarda «Pasé por aquí»: la hora de paso por un hito de un recorrido propio en curso (RR-114).
/**
 * @brief Registra la hora de paso por un hito de un recorrido propio en
 * curso.
 *
 * @restriction RR-114
 *
 * @param p_id_recorrido Identificador del recorrido (INTEGER).
 *
 * @param p_estado Estado del hito que se registra (VARCHAR).
 *
 * @param p_municipio Municipio del hito que se registra (VARCHAR).
 *
 * @param p_parroquia Parroquia del hito (VARCHAR).
 *
 * @param p_hito Nombre del hito patrimonial (VARCHAR).
 *
 * @details Resuelve al visitante y busca su recorrido mediante realiza,
 * bloqueando la fila de recorrido con FOR UPDATE OF x. Rechaza recorridos
 * ajenos, inexistentes o finalizados. Inserta el paso con clock_timestamp()
 * del gestor; el trigger verifica pertenencia y rango temporal (RR-114).
 * Captura unique_violation para explicar un paso repetido, manteniendo
 * SQLSTATE y CONSTRAINT. Implementa HU-21.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception no_data_found No tienes un recorrido con el número %.
 *
 * @exception object_not_in_prerequisite_state El recorrido % ya terminó: no
 * admite pasos (RR-114).
 *
 * @transaction El bloqueo serializa el registro de pasos con la finalización
 * del mismo recorrido.
 *
 * @see fn_visitante_actual
 */
CREATE PROCEDURE sp_registrar_paso(
    p_id_recorrido INTEGER, p_estado VARCHAR, p_municipio VARCHAR, p_parroquia VARCHAR, p_hito VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_fin recorrido.fecha_hora_fin%TYPE;
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    -- Bloquear el recorrido propio: terminarlo a la vez espera a este paso.
    SELECT x.fecha_hora_fin INTO v_fin
    FROM recorrido x
    JOIN realiza r ON r.id_recorrido = x.id_recorrido
    WHERE x.id_recorrido = p_id_recorrido AND r.cedula_pasaporte = v_visitante
    FOR UPDATE OF x;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes un recorrido con el número %.', p_id_recorrido
            USING ERRCODE = 'no_data_found';
    END IF;
    IF v_fin IS NOT NULL THEN
        RAISE EXCEPTION 'El recorrido % ya terminó: no admite pasos (RR-114).', p_id_recorrido
            USING ERRCODE = 'object_not_in_prerequisite_state';
    END IF;
    INSERT INTO transita (id_recorrido, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito,
                          fecha_hora_paso)
    VALUES (p_id_recorrido, p_estado, p_municipio, p_parroquia, p_hito, clock_timestamp()::TIMESTAMP);
EXCEPTION WHEN unique_violation THEN
    GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
    RAISE EXCEPTION 'Ya registraste el paso por % en el recorrido %.', p_hito, p_id_recorrido
        USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
END;
$$;

-- Qué hace: Termina un recorrido propio como completado o abandonado y guarda la hora de fin (RR-113).
/**
 * @brief Finaliza un recorrido propio registrando su estado y hora de cierre.
 *
 * @restriction RR-113
 *
 * @param p_id_recorrido Identificador del recorrido (INTEGER).
 *
 * @param p_estado_recorrido Estado final solicitado: completado o abandonado
 * (VARCHAR).
 *
 * @details Resuelve al visitante, comprueba pertenencia y bloquea la fila de
 * recorrido mediante FOR UPDATE. Rechaza un recorrido inexistente, ajeno o ya
 * terminado. Actualiza fecha_hora_fin con clock_timestamp() y
 * estado_recorrido; reformula las violaciones de los CHECK de estado y
 * terminación (RR-113), relanzando las demás. Comprueba la cobertura de hitos
 * mediante fn_verificar_recorrido_completo. Implementa HU-21.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception no_data_found No tienes un recorrido con el número %.
 *
 * @exception object_not_in_prerequisite_state El recorrido % ya terminó y no
 * se modifica.
 *
 * @transaction El bloqueo se mantiene durante la transacción y coordina la
 * finalización con el registro concurrente de pasos.
 *
 * @see fn_visitante_actual
 * @see fn_verificar_recorrido_completo
 */
CREATE PROCEDURE sp_terminar_recorrido(p_id_recorrido INTEGER, p_estado_recorrido VARCHAR)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
    v_fin recorrido.fecha_hora_fin%TYPE;
    v_clave TEXT;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    SELECT x.fecha_hora_fin INTO v_fin
    FROM recorrido x
    JOIN realiza r ON r.id_recorrido = x.id_recorrido
    WHERE x.id_recorrido = p_id_recorrido AND r.cedula_pasaporte = v_visitante
    FOR UPDATE OF x;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes un recorrido con el número %.', p_id_recorrido
            USING ERRCODE = 'no_data_found';
    END IF;
    IF v_fin IS NOT NULL THEN
        RAISE EXCEPTION 'El recorrido % ya terminó y no se modifica.', p_id_recorrido
            USING ERRCODE = 'object_not_in_prerequisite_state';
    END IF;
    BEGIN
        UPDATE recorrido
        SET fecha_hora_fin = clock_timestamp()::TIMESTAMP, estado_recorrido = p_estado_recorrido
        WHERE id_recorrido = p_id_recorrido;
    EXCEPTION WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_clave = CONSTRAINT_NAME;
        IF v_clave IN ('ck_recorrido_estado', 'ck_recorrido_terminado') THEN
            RAISE EXCEPTION 'Un recorrido termina completado o abandonado (RR-113).'
                USING ERRCODE = SQLSTATE, CONSTRAINT = v_clave;
        END IF;
        RAISE;
    END;
    PERFORM fn_verificar_recorrido_completo(p_id_recorrido);
END;
$$;

/**
 * @brief Cuenta los pasos registrados por recorrido.
 *
 * @details Agrupa transita por id_recorrido y convierte count(*) a INTEGER.
 * Los recorridos sin pasos no aparecen en esta vista; la consulta consumidora
 * incorpora cero mediante LEFT JOIN y COALESCE.
 *
 * @security Vista convencional de uso interno; no es por sí sola una frontera
 * de autorización. Los permisos y las rutinas consumidoras determinan el
 * acceso.
 */
CREATE VIEW v_recorrido_pasos AS
SELECT t.id_recorrido, count(*)::INTEGER AS pasos
FROM transita t
GROUP BY t.id_recorrido;

-- Qué hace: Lista los recorridos del visitante de la sesión con su avance (V06).
/**
 * @brief Consulta el historial y el progreso de los recorridos del visitante
 * actual.
 *
 * @return TABLE con los siguientes atributos:
 *
 * - id_recorrido: Identificador del recorrido (INTEGER).
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_ruta: Nombre de la ruta (VARCHAR).
 * - fecha_hora_inicio: Fecha y hora de inicio (TIMESTAMP).
 * - fecha_hora_fin: Fecha y hora de finalización, o NULL si continúa (TIMESTAMP).
 * - estado_recorrido: Estado final, o NULL en curso (VARCHAR).
 * - pasos: Cantidad de pasos registrados (INTEGER).
 * - tipo_ruta: Tipo de ruta: fija o dinámica (TEXT).
 * - total_hitos: Cantidad de hitos de la secuencia actual (INTEGER).
 * - segundos_transcurridos: Segundos transcurridos en recorridos en curso; NULL en los terminados (INTEGER).
 *
 * @details Resuelve al visitante y une realiza, recorrido y sobre. Incorpora
 * los conteos de pasos y de hitos de la ruta actual, identifica el tipo de
 * ruta y calcula segundos transcurridos solo para recorridos en curso
 * mediante clock_timestamp() y extract(EPOCH). greatest evita devolver un
 * tiempo negativo. Ordena por fecha de inicio descendente y por identificador
 * descendente. Implementa HU-21.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_consultar_mis_recorridos()
RETURNS TABLE (id_recorrido INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_ruta VARCHAR,
               fecha_hora_inicio TIMESTAMP, fecha_hora_fin TIMESTAMP, estado_recorrido VARCHAR, pasos INTEGER,
               tipo_ruta TEXT, total_hitos INTEGER, segundos_transcurridos INTEGER)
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
        SELECT x.id_recorrido, s.nombre_estado, s.nombre_municipio, s.nombre_ruta,
               x.fecha_hora_inicio, x.fecha_hora_fin, x.estado_recorrido,
               COALESCE(t.pasos, 0),
               CASE WHEN f.nombre_ruta IS NOT NULL THEN 'fija' ELSE 'dinámica' END,
               COALESCE(h.hitos, 0),
               CASE WHEN x.estado_recorrido IS NULL
                    THEN greatest(0, extract(EPOCH FROM clock_timestamp()::TIMESTAMP - x.fecha_hora_inicio))::INTEGER END
        FROM realiza r
        JOIN recorrido x ON x.id_recorrido = r.id_recorrido
        JOIN sobre s ON s.id_recorrido = r.id_recorrido
        LEFT JOIN v_recorrido_pasos t ON t.id_recorrido = x.id_recorrido
        LEFT JOIN ruta_fija f ON f.nombre_estado = s.nombre_estado AND f.nombre_municipio = s.nombre_municipio
                             AND f.nombre_ruta = s.nombre_ruta
        LEFT JOIN v_ruta_conteo_hitos h ON h.estado_ruta = s.nombre_estado AND h.municipio_ruta = s.nombre_municipio
                                       AND h.nombre_ruta = s.nombre_ruta
        WHERE r.cedula_pasaporte = v_visitante
        ORDER BY x.fecha_hora_inicio DESC, x.id_recorrido DESC;
END;
$$;

-- Qué hace: Devuelve los hitos de un recorrido propio y a qué hora pasó por cada uno.
/**
 * @brief Recupera los hitos de un recorrido propio y sus horas de paso.
 *
 * @param p_id_recorrido Identificador del recorrido (INTEGER).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - orden: Posición dentro de la secuencia (INTEGER).
 * - nombre_estado: Estado de la ruta o entidad consultada (VARCHAR).
 * - nombre_municipio: Municipio de la ruta o entidad consultada (VARCHAR).
 * - nombre_parroquia: Parroquia del hito (VARCHAR).
 * - nombre_hito: Nombre del hito (VARCHAR).
 * - fecha_hora_paso: Hora del paso registrado, o NULL si no existe (TIMESTAMP).
 *
 * @details Resuelve al visitante y verifica la asociación en realiza antes de
 * consultar. Une sobre con la secuencia actual de conforma y recupera los
 * pasos mediante LEFT JOIN por recorrido y clave de hito; los hitos sin paso
 * devuelven NULL. Ordena por posición. No constituye una copia histórica de
 * la secuencia original de la ruta.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @exception no_data_found No tienes un recorrido con el número %.
 *
 * @see fn_visitante_actual
 */
CREATE FUNCTION fn_consultar_mi_recorrido(p_id_recorrido INTEGER)
RETURNS TABLE (orden INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR, nombre_parroquia VARCHAR,
               nombre_hito VARCHAR, fecha_hora_paso TIMESTAMP)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$
DECLARE
    v_visitante visitante.cedula_pasaporte%TYPE;
BEGIN
    -- Comprobar la identidad del actor.
    v_visitante := fn_visitante_actual();
    PERFORM 1 FROM realiza r WHERE r.id_recorrido = p_id_recorrido AND r.cedula_pasaporte = v_visitante;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No tienes un recorrido con el número %.', p_id_recorrido
            USING ERRCODE = 'no_data_found';
    END IF;
    RETURN QUERY
        SELECT c.orden, c.estado_hito, c.municipio_hito, c.parroquia_hito, c.nombre_hito, t.fecha_hora_paso
        FROM sobre s
        JOIN conforma c ON c.estado_ruta = s.nombre_estado AND c.municipio_ruta = s.nombre_municipio
                       AND c.nombre_ruta = s.nombre_ruta
        LEFT JOIN transita t ON t.id_recorrido = s.id_recorrido
                            AND t.nombre_estado = c.estado_hito AND t.nombre_municipio = c.municipio_hito
                            AND t.nombre_parroquia = c.parroquia_hito AND t.nombre_hito = c.nombre_hito
        WHERE s.id_recorrido = p_id_recorrido
        ORDER BY c.orden;
END;
$$;