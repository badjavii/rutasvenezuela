-- ============================================================
/**
 * @file database/03_reglas/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Reglas y operaciones de rutas recorridos.
 * @note Las restricciones conservan la autoridad del gestor.
 * @spec SDD-MR-05
 */
-- ============================================================

-- 03_reglas/rutas-recorridos.sql · Responsable: Sebastián Armas
-- Spec: specs/mobility-routes/rutas-recorridos/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- Sección 8 de la spec: RR-112, RR-114 y RR-115 se verifican cuando se escribe el
-- recorrido (al iniciarlo, registrar un paso o terminarlo), no cuando la ruta
-- cambia después. Por eso ningún trigger de esta capacidad está en las tablas de
-- rutas-gestion: cambiar la secuencia o la visibilidad de una ruta no invalida el
-- historial. Por lo mismo, los UPDATE de realiza, sobre y transita no se revisan:
-- llegan por ON UPDATE CASCADE al renombrar una ruta o un hito, y ninguna rutina
-- cambia el visitante o la ruta de un recorrido ni le quita pasos.
--
-- Iniciar un recorrido escribe recorrido, realiza y sobre juntos, en cualquier
-- orden: RR-44, RR-45 y RR-112 se verifican al confirmar. Terminar puede registrar
-- el último paso y el fin en la misma transacción: RR-115 también se verifica al
-- confirmar. RR-114 se verifica al escribir cada paso o cambiar el inicio o el fin.

-- RR-44
-- ------------------------------------------------------------
/**
 * @brief Recorrido con visitante.
 * @spec SDD-MR-05
 * @restriction RR-44
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: recorrido, realiza.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-44: el recorrido % debe tener el visitante que lo hace..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-44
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

/**
 * @brief Ejecuta tf_recorrido_con_visitante ante cambios en recorrido.
 * @spec SDD-MR-05
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_recorrido_con_visitante
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_con_visitante
    AFTER INSERT ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_visitante();

/**
 * @brief Ejecuta tf_recorrido_con_visitante ante cambios en realiza.
 * @spec SDD-MR-05
 * @event DELETE OR UPDATE OF id_recorrido
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_recorrido_con_visitante
 */
CREATE CONSTRAINT TRIGGER tg_realiza_con_visitante
    AFTER DELETE OR UPDATE OF id_recorrido ON realiza
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_visitante();

-- RR-45
-- ------------------------------------------------------------
/**
 * @brief Recorrido con ruta.
 * @spec SDD-MR-05
 * @restriction RR-45
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: recorrido, sobre.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-45: el recorrido % debe ser sobre una ruta..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-45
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

/**
 * @brief Ejecuta tf_recorrido_con_ruta ante cambios en recorrido.
 * @spec SDD-MR-05
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_recorrido_con_ruta
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_con_ruta
    AFTER INSERT ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_ruta();

/**
 * @brief Ejecuta tf_recorrido_con_ruta ante cambios en sobre.
 * @spec SDD-MR-05
 * @event DELETE OR UPDATE OF id_recorrido
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_recorrido_con_ruta
 */
CREATE CONSTRAINT TRIGGER tg_sobre_con_ruta
    AFTER DELETE OR UPDATE OF id_recorrido ON sobre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_con_ruta();

-- RR-112 (HU-21, criterio 2): la ruta es fija, dinámica pública o dinámica creada
-- por el mismo visitante. Se revisa al iniciar el recorrido, cuando se insertan sobre
-- y realiza. Si todavía falta uno de los dos, lo reclaman RR-44 o RR-45.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la visibilidad de la ruta para el visitante.
 * @spec SDD-MR-05
 * @restriction RR-112
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: sobre, realiza, ruta_fija, ruta_dinamica, crea.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-112: el recorrido % no puede ser sobre la ruta % (%, %): solo
 * rutas fijas, dinámicas públicas o las del propio visitante..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-112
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

/**
 * @brief Ejecuta tf_sobre_ruta_permitida ante cambios en sobre.
 * @spec SDD-MR-05
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_sobre_ruta_permitida
 */
CREATE CONSTRAINT TRIGGER tg_sobre_ruta_permitida
    AFTER INSERT ON sobre
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sobre_ruta_permitida();

/**
 * @brief Ejecuta tf_sobre_ruta_permitida ante cambios en realiza.
 * @spec SDD-MR-05
 * @event INSERT
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_sobre_ruta_permitida
 */
CREATE CONSTRAINT TRIGGER tg_realiza_ruta_permitida
    AFTER INSERT ON realiza
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_sobre_ruta_permitida();

-- RR-114, al registrar un paso: el hito está en la secuencia de la ruta del
-- recorrido y el paso ocurre entre el inicio y el fin. Solo se revisa el paso
-- escrito, no los anteriores, que pudieron ser válidos con la secuencia de entonces.
-- Tampoco se revisa cuando cambia el hito de un paso: eso solo pasa al renombrar el
-- hito (ON UPDATE CASCADE hacia transita y conforma, en pasos distintos), y no es
-- un paso nuevo.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la validez del paso registrado por un hito.
 * @spec SDD-MR-05
 * @restriction RR-114
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: sobre, conforma, recorrido.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-114: el hito % no es parte de la ruta del recorrido %.;
 * RR-114: el paso por % debe ocurrir entre el inicio y el fin del recorrido %..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-114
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

/**
 * @brief Ejecuta tf_transita_paso_valido ante cambios en transita.
 * @spec SDD-MR-05
 * @event INSERT OR UPDATE OF fecha_hora_paso
 * @timing AFTER
 * @granularity FOR EACH ROW
 * @details Se activa en el momento indicado para el evento declarado.
 * @see tf_transita_paso_valido
 */
CREATE TRIGGER tg_transita_paso_valido
    AFTER INSERT OR UPDATE OF fecha_hora_paso ON transita
    FOR EACH ROW EXECUTE FUNCTION tf_transita_paso_valido();

-- RR-114, al cambiar el inicio o el fin: los pasos ya registrados quedan dentro.
-- ------------------------------------------------------------
/**
 * @brief Recorrido pasos en rango.
 * @spec SDD-MR-05
 * @restriction RR-114
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Orígenes consultados: transita.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @exception check_violation RR-114: el recorrido % tiene pasos fuera de su inicio y su fin..
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-114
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

/**
 * @brief Ejecuta tf_recorrido_pasos_en_rango ante cambios en recorrido.
 * @spec SDD-MR-05
 * @event UPDATE OF fecha_hora_inicio, fecha_hora_fin
 * @timing AFTER
 * @granularity FOR EACH ROW
 * @details Se activa en el momento indicado para el evento declarado.
 * @see tf_recorrido_pasos_en_rango
 */
CREATE TRIGGER tg_recorrido_pasos_en_rango
    AFTER UPDATE OF fecha_hora_inicio, fecha_hora_fin ON recorrido
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_pasos_en_rango();

-- RR-115: un recorrido completado pasó por todos los hitos de su ruta. Se revisa al
-- terminarlo como completado, contra la secuencia que la ruta tiene en ese momento.
-- La comprobación es una función para que sp_terminar_recorrido avise en la misma
-- llamada; el trigger diferido la repite al confirmar.
-- ------------------------------------------------------------
/**
 * @brief Comprueba la cobertura de hitos requerida para un recorrido completado.
 * @spec SDD-MR-05
 * @restriction RR-115
 * @param p_id_recorrido id recorrido (recorrido.id_recorrido%TYPE).
 * @return void. Sin valor de negocio; las comprobaciones pueden producir errores.
 * @details Orígenes consultados: recorrido, sobre, conforma, transita.
 * @exception check_violation RR-115: el recorrido % está completado y le falta pasar por
 * algún hito de su ruta..
 *
 * @note Documentación previa conservada:
 * param[in] p_id_recorrido Recorrido que se revisa.
 * return Sin valor de retorno.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-115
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

-- ------------------------------------------------------------
/**
 * @brief Comprueba las condiciones de un recorrido completo.
 * @spec SDD-MR-05
 * @return trigger. Retorna NULL en la rama correspondiente.
 * @details Delega comprobaciones o cálculos en fn_verificar_recorrido_completo.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_verificar_recorrido_completo
 *
 * @note Documentación previa conservada:
 * return Resultado exigido por el trigger.
 * throws 23514: incumplimiento de una condición de integridad.
 * rr RR-115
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

/**
 * @brief Ejecuta tf_recorrido_completo ante cambios en recorrido.
 * @spec SDD-MR-05
 * @event INSERT OR UPDATE OF estado_recorrido
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 * @details Comprueba el estado al cierre de la transacción, salvo SET CONSTRAINTS; permite
 * cambios intermedios coordinados.
 * @see tf_recorrido_completo
 */
CREATE CONSTRAINT TRIGGER tg_recorrido_completo
    AFTER INSERT OR UPDATE OF estado_recorrido ON recorrido
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_recorrido_completo();

-- ============================================================
-- Rutinas que llama la aplicación (HU-21). Solo el visitante las ejecuta; cada una
-- obtiene su cédula con fn_visitante_actual() (contrato de seguridad, sección 4).
-- Las horas las pone el gestor con clock_timestamp(), no el navegador (sección 8 de
-- la spec): así dos pasos de la misma transacción tienen horas distintas.
-- No hay rutinas para modificar ni eliminar un recorrido terminado (criterios 5 y 6).
-- ============================================================

-- ------------------------------------------
-- HU-21, criterios 1 y 2: el recorrido nuevo, con el visitante de la sesión, la ruta y
-- la hora de inicio. La ruta es fija, dinámica pública o dinámica del mismo visitante
-- (RR-112, que el trigger diferido repite al confirmar). Una ruta privada ajena
-- responde igual que una que no existe.
-- ------------------------------------------------------------
/**
 * @brief Inicia un recorrido del visitante de la sesión sobre una ruta.
 * @spec SDD-MR-05
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_ruta Nombre de la ruta (VARCHAR).
 * @param[out] p_id_recorrido id recorrido (INTEGER).
 * @details Orígenes consultados: ruta_turistica, ruta_fija, ruta_dinamica, crea. Escrituras
 * declaradas: INSERT INTO recorrido; INSERT INTO realiza; INSERT INTO sobre. Delega
 * comprobaciones o cálculos en fn_visitante_actual.
 * @note Bloqueos de filas: FOR SHARE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No hay una ruta llamada % en %, % que puedas recorrer..
 * @see fn_visitante_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_estado Estado de la ruta.
 * param[in] p_municipio Municipio de la ruta.
 * param[in] p_ruta Nombre de la ruta.
 * param[out] p_id_recorrido Identificador que genera el gestor.
 * throws P0002: la ruta no existe o el visitante no puede recorrerla.
 * security Resuelve la identidad mediante fn_visitante_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-27, RR-28, RR-44, RR-45, RR-112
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

-- ------------------------------------------
-- HU-21, criterio 3: el paso por un hito, con la hora del gestor. Solo el visitante
-- del recorrido lo registra, y solo mientras está en curso: después del fin, RR-114
-- no admite pasos. Que el hito esté en la ruta lo exige RR-114 al insertar.
-- ------------------------------------------------------------
/**
 * @brief Registra el paso del visitante por un hito de la ruta del recorrido.
 * @spec SDD-MR-05
 * @restriction RR-114
 * @param p_id_recorrido id recorrido (INTEGER).
 * @param p_estado Nombre del estado (VARCHAR).
 * @param p_municipio Nombre del municipio (VARCHAR).
 * @param p_parroquia Nombre de la parroquia (VARCHAR).
 * @param p_hito Nombre del hito (VARCHAR).
 * @details Orígenes consultados: recorrido, realiza. Escrituras declaradas: INSERT INTO
 * transita. Delega comprobaciones o cálculos en fn_visitante_actual.
 * @note Bloqueos de filas: FOR UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No tienes un recorrido con el número %..
 * @exception object_not_in_prerequisite_state El recorrido % ya terminó: no admite pasos
 * (RR-114)..
 * @see fn_visitante_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_id_recorrido Recorrido en curso del visitante.
 * param[in] p_estado Estado del hito.
 * param[in] p_municipio Municipio del hito.
 * param[in] p_parroquia Parroquia del hito.
 * param[in] p_hito Nombre del hito.
 * throws P0002: el visitante no tiene ese recorrido.
 * throws 55000: el recorrido ya terminó.
 * throws 23505: ya pasó por ese hito en este recorrido.
 * throws 23514: el hito no es parte de la ruta (RR-114).
 * security Resuelve la identidad mediante fn_visitante_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-114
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

-- ------------------------------------------
-- HU-21, criterio 4: la hora de fin, posterior a la de inicio, y el estado: completado
-- o abandonado (RR-113). Completado exige haber pasado por todos sus hitos (RR-115).
-- Un recorrido terminado no se vuelve a terminar (criterio 5: no se modifica).
-- ------------------------------------------------------------
/**
 * @brief Termina un recorrido en curso del visitante de la sesión.
 * @spec SDD-MR-05
 * @restriction RR-113
 * @param p_id_recorrido id recorrido (INTEGER).
 * @param p_estado_recorrido estado recorrido (VARCHAR).
 * @details Orígenes consultados: recorrido, realiza. Escrituras declaradas: UPDATE recorrido.
 * Delega comprobaciones o cálculos en fn_visitante_actual, fn_verificar_recorrido_completo.
 * @note Bloqueos de filas: FOR UPDATE. Se conservan según la transacción del llamador.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No tienes un recorrido con el número %..
 * @exception object_not_in_prerequisite_state El recorrido % ya terminó y no se modifica..
 * @see fn_visitante_actual
 * @see fn_verificar_recorrido_completo
 *
 * @note Documentación previa conservada:
 * param[in] p_id_recorrido Recorrido en curso del visitante.
 * param[in] p_estado_recorrido completado o abandonado.
 * throws P0002: el visitante no tiene ese recorrido.
 * throws 55000: el recorrido ya terminó.
 * throws 23514: estado inválido (RR-113) o faltan hitos para completarlo (RR-115).
 * security Resuelve la identidad mediante fn_visitante_actual.
 * transaction Participa en la transacción del invocador.
 * rr RR-113, RR-115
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

-- ------------------------------------------
-- Cuántos pasos (transita) tiene cada recorrido, para unirlo con LEFT JOIN en vez de
-- una subconsulta en el SELECT. Sin GRANT: solo la leen las funciones SECURITY DEFINER.
-- ------------------------------------------------------------
/**
 * @brief Expone la relación auxiliar de recorrido pasos.
 * @spec SDD-MR-05
 * @details Vista convencional. Orígenes expresos: transita. Agrupa filas por clave.
 * @security La vista no es por sí sola una frontera de autorización; revisar propietario y
 * privilegios de fase 04.
 */
CREATE VIEW v_recorrido_pasos AS
SELECT t.id_recorrido, count(*)::INTEGER AS pasos
FROM transita t
GROUP BY t.id_recorrido;

-- ------------------------------------------
-- HU-21, criterio 7: los recorridos del visitante de la sesión, con su ruta, fechas,
-- estado y cuántos hitos pasó; los más recientes primero.
-- ------------------------------------------------------------
/**
 * @brief Lista los recorridos del visitante de la sesión.
 * @spec SDD-MR-05
 * @return TABLE (id_recorrido INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR,
 * nombre_ruta VARCHAR, fecha_hora_inicio TIMESTAMP, fecha_hora_fin TIMESTAMP,
 * estado_recorrido VARCHAR, pasos INTEGER, tipo_ruta TEXT, total_hitos INTEGER,
 * segundos_transcurridos INTEGER). Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: clock_timestamp, realiza, recorrido, sobre,
 * v_recorrido_pasos, ruta_fija, v_ruta_conteo_hitos. Delega comprobaciones o cálculos en
 * fn_visitante_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_visitante_actual
 *
 * @note Documentación previa conservada:
 * return Resultado de tipo TABLE (id_recorrido INTEGER, nombre_estado VARCHAR,
 * nombre_municipio VARCHAR, nombre_ruta VARCHAR, fecha_hora_inicio TIMESTAMP, fecha_hora_fin
 * TIMESTAMP, estado_recorrido VARCHAR, pasos INTEGER, tipo_ruta TEXT, total_hitos INTEGER,
 * segundos_transcurridos INTEGER).
 * note tipo_ruta, total_hitos y segundos_transcurridos (solo en curso, con el reloj del
 * gestor que fijó la hora de inicio) son datos de la vista V06.
 * security Resuelve la identidad mediante fn_visitante_actual.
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

-- ------------------------------------------
-- HU-21, criterio 3: los hitos de la ruta del recorrido, en orden, con la hora en que
-- el visitante pasó por cada uno (NULL si todavía no pasó). Solo el recorrido propio.
-- ------------------------------------------------------------
/**
 * @brief Muestra los hitos de un recorrido propio y cuándo pasó por cada uno.
 * @spec SDD-MR-05
 * @param p_id_recorrido id recorrido (INTEGER).
 * @return TABLE (orden INTEGER, nombre_estado VARCHAR, nombre_municipio VARCHAR,
 * nombre_parroquia VARCHAR, nombre_hito VARCHAR, fecha_hora_paso TIMESTAMP). Resultado según
 * los parámetros de la rutina.
 * @details Orígenes consultados: realiza, sobre, conforma, transita. Delega comprobaciones o
 * cálculos en fn_visitante_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_visitante_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found No tienes un recorrido con el número %..
 * @see fn_visitante_actual
 *
 * @note Documentación previa conservada:
 * param[in] p_id_recorrido Recorrido del visitante.
 * return Resultado de tipo TABLE (orden INTEGER, nombre_estado VARCHAR, nombre_municipio
 * VARCHAR, nombre_parroquia VARCHAR, nombre_hito VARCHAR, fecha_hora_paso TIMESTAMP).
 * throws P0002: el visitante no tiene ese recorrido.
 * security Resuelve la identidad mediante fn_visitante_actual.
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
