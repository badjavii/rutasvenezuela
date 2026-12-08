-- ============================================================
/**
 * @file database/03_reglas/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Implementa las restricciones relacionales y las operaciones
 * de reporte, consulta, verificación, prórroga, vencimiento y cierre
 * de incidencias.
 * @spec SDD-TP-02
 *
 * @restriction RR-18, RR-84, RR-85, RR-86, RR-87, RR-88,
 * RR-89, RR-90, RR-91, RR-92
 *
 * @functions
 * 1. fn_verificar_incidencia
 * 2. tf_incidencia_relaciones
 * 3. tf_conecta_verificar_incidencias
 * 4. tf_actor_verificar_incidencias
 * 5. tf_competencia_verificar_cierres
 * 6. fn_actualizar_vencimientos
 * 7. fn_sincronizar_incidencias
 * 8. fn_estado_incidencia_vigente
 * 9. fn_territorio_incidencia
 * 10. fn_funcionario_competente
 * 11. fn_consultar_incidencias
 * 12. fn_consultar_objetivos_incidencia
 * 13. fn_detalle_incidencias_gestion
 *
 * @procedures
 * 1. sp_reportar_incidencia
 * 2. sp_verificar_incidencia
 * 3. sp_prorrogar_incidencia
 * 4. sp_cerrar_incidencia
 *
 * @triggers
 * 1. tg_incidencia_incidencia
 * 2. tg_genera_incidencia
 * 3. tg_afecta_hito_incidencia
 * 4. tg_afecta_tramo_incidencia
 * 5. tg_cierra_incidencia
 * 6. tg_prorroga_incidencia
 * 7. tg_verifica_incidencia
 * 8. tg_conecta_incidencias
 * 9. tg_cuenta_visitante_incidencias
 * 10. tg_cuenta_guia_incidencias
 * 11. tg_cuenta_funcionario_incidencias
 * 12. tg_pertenece_a_cierres
 * 13. tg_competencia_cierres
 *
 * @pre Las relaciones, claves foráneas y funciones de identidad
 * correspondientes a incidencias, actores, territorio, patrimonio
 * y movilidad deben existir.
 *
 * @note Implementa las operaciones correspondientes a HU-19,
 * HU-20, HU-36 y HU-37, así como los contratos de lectura
 * utilizados por V09 y V12.
 *
 * Las restricciones relacionales se comprueban mediante constraint
 * triggers diferidos. Las operaciones de negocio ejecutan también
 * comprobaciones explícitas antes de finalizar.
 *
 * RR-91 se implementa mediante la sincronización periódica de
 * vencimientos y el cálculo del estado efectivo durante las consultas.
 *
 * Las comprobaciones temporales utilizan la fecha y hora local
 * de Venezuela (America/Caracas).
 *
 * @security La identidad de los actores se obtiene del contexto
 * transaccional. Las operaciones institucionales comprueban la
 * competencia territorial del funcionario.
 *
 * La fase 04 establece los privilegios de ejecución y las políticas
 * RLS aplicables a las funciones de lectura institucional.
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

-- Qué hace: Revisa que la incidencia afecte un hito o tramos, tenga autor y un estado coherente (RR-18, RR-84 a RR-92).
/**
 * @brief Comprueba la integridad relacional de una incidencia,
 * su objetivo, cuenta generadora y estado operativo.
 * @restriction RR-18, RR-84, RR-85, RR-86, RR-87, RR-88,
 * RR-89, RR-90, RR-92
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 * @return void. No devuelve un valor de negocio.
 *
 * @details Recupera la incidencia y bloquea su fila mediante
 * FOR NO KEY UPDATE para coordinar las comprobaciones concurrentes.
 *
 * Si la incidencia ya no existe, finaliza sin exigir sus asociaciones.
 *
 * Comprueba las siguientes restricciones relacionales:
 *
 * RR-18: La incidencia debe estar asociada a una cuenta generadora.
 *
 * RR-84: La incidencia debe afectar un hito patrimonial o uno
 * o varios tramos, pero no ambas clases de objetivo.
 *
 * RR-85: Cuando afecta varios tramos, cada tramo debe encontrarse
 * conectado con al menos otro tramo afectado por la misma incidencia.
 * Se consideran las conexiones en ambos sentidos.
 *
 * RR-86: La cuenta generadora debe corresponder a un visitante,
 * guía turístico o funcionario.
 *
 * RR-87: Una incidencia preliminar debe proceder de un visitante
 * o guía y no puede tener verificación ni cierre.
 *
 * RR-88: Las incidencias generadas por visitantes o guías requieren
 * verificación para abandonar el estado preliminar. Las incidencias
 * generadas por funcionarios no deben tener dicha verificación.
 * Una incidencia descartada requiere verificación.
 *
 * RR-89: Una incidencia se encuentra resuelta si y solo si
 * posee una asociación de cierre.
 *
 * RR-90: El funcionario responsable del cierre debe tener competencia
 * sobre al menos uno de los municipios afectados por la incidencia.
 *
 * RR-92: Una prórroga debe establecer una fecha posterior a la
 * fecha estimada de resolución original. No se admite en incidencias
 * preliminares ni descartadas.
 *
 * Para comprobar RR-85, bloquea los tramos afectados en un orden
 * determinista mediante FOR NO KEY UPDATE. Comparte este mecanismo
 * de coordinación con tf_conecta_verificar_incidencias().
 *
 * Bajo READ COMMITTED, la consulta posterior al bloqueo puede
 * observar los cambios de conexiones confirmados durante la espera.
 *
 * @exception check_violation (23514) Si se incumple alguna
 * de las restricciones relacionales comprobadas.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp. Cuando se ejecuta desde una rutina SECURITY
 * DEFINER, utiliza el contexto de dicha rutina.
 *
 * @note RR-85 comprueba la existencia de vecinos entre los tramos
 * afectados. No implementa una búsqueda de alcanzabilidad global
 * ni comprueba que constituyan un único componente conexo.
 *
 * Las condiciones adicionales de autorización y las transiciones
 * de negocio se comprueban mediante los procedimientos específicos.
 *
 * @see tf_incidencia_relaciones
 * @see tf_conecta_verificar_incidencias
 * @see tf_actor_verificar_incidencias
 * @see tf_competencia_verificar_cierres
 */
CREATE FUNCTION fn_verificar_incidencia(p_reporte INTEGER) RETURNS void
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_incidencia incidencia%ROWTYPE;
    v_hito BOOLEAN;
    v_tramos INTEGER;
    v_cuenta INTEGER;
    v_funcionario BOOLEAN;
    v_visitante_guia BOOLEAN;
    v_verificada BOOLEAN;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte = p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RETURN; END IF;

    -- RR-84: participación total y exclusiva del objetivo afectado.
    PERFORM 1 FROM afecta_hito WHERE numero_reporte = p_reporte;
    v_hito := FOUND;
    SELECT count(*) INTO v_tramos FROM afecta_tramo WHERE numero_reporte = p_reporte;
    IF v_hito = (v_tramos > 0) THEN
        RAISE EXCEPTION 'RR-84: la incidencia debe afectar un hito o tramos, no ambos' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-18: participación obligatoria de la cuenta generadora.
    IF NOT EXISTS (SELECT 1 FROM genera WHERE numero_reporte = p_reporte) THEN
        RAISE EXCEPTION 'RR-18: la incidencia requiere una cuenta generadora' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-85: coordina la comprobación con las modificaciones de conecta.
    -- Bajo READ COMMITTED, la lectura posterior al bloqueo puede observar
    -- las modificaciones de conexiones confirmadas durante la espera.
    IF v_tramos > 1 THEN
        PERFORM 1 FROM tramo t
        WHERE EXISTS (SELECT 1 FROM afecta_tramo a WHERE a.numero_reporte=p_reporte
            AND (a.nombre_estado,a.nombre_municipio,a.nombre_via,a.numero_tramo)
              =(t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo))
        ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo
        FOR NO KEY UPDATE OF t;
    END IF;
    IF v_tramos > 1 AND EXISTS (
        SELECT 1 FROM afecta_tramo a WHERE a.numero_reporte = p_reporte
        AND NOT EXISTS (
            SELECT 1 FROM afecta_tramo b JOIN conecta c ON (
                ((c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen) = (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
                 AND (c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino) = (b.nombre_estado, b.nombre_municipio, b.nombre_via, b.numero_tramo))
                OR
                ((c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino) = (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
                 AND (c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen) = (b.nombre_estado, b.nombre_municipio, b.nombre_via, b.numero_tramo))
            )
            WHERE b.numero_reporte = p_reporte
              AND (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo) <> (b.nombre_estado, b.nombre_municipio, b.nombre_via, b.numero_tramo)
        )
    ) THEN
        RAISE EXCEPTION 'RR-85: cada tramo afectado debe conectarse con otro afectado' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-87 y RR-88: correspondencia entre estado, verificación y cierre.
    IF v_incidencia.estado_operativo = 'preliminar' AND (
        EXISTS (SELECT 1 FROM verifica WHERE numero_reporte = p_reporte)
        OR EXISTS (SELECT 1 FROM cierra WHERE numero_reporte = p_reporte)
    ) THEN
        RAISE EXCEPTION 'RR-87: una preliminar no puede tener verificación ni cierre'
            USING ERRCODE = 'check_violation';
    END IF;
    IF v_incidencia.estado_operativo = 'descartada'
       AND NOT EXISTS (SELECT 1 FROM verifica WHERE numero_reporte = p_reporte) THEN
        RAISE EXCEPTION 'RR-88: una descartada requiere verificación'
            USING ERRCODE = 'check_violation';
    END IF;

    -- RR-89: equivalencia entre estado resuelto y existencia de cierre.
    IF (v_incidencia.estado_operativo = 'resuelta') <> EXISTS (SELECT 1 FROM cierra WHERE numero_reporte = p_reporte) THEN
        RAISE EXCEPTION 'RR-89: una incidencia resuelta requiere cierre y viceversa' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-92: coherencia temporal y operativa de las prórrogas.
    IF EXISTS (SELECT 1 FROM prorroga WHERE numero_reporte = p_reporte AND
        (nueva_fecha <= v_incidencia.fecha_estimada_resolucion OR v_incidencia.estado_operativo IN ('preliminar', 'descartada'))) THEN
        RAISE EXCEPTION 'RR-92: prórroga no válida' USING ERRCODE = 'check_violation';
    END IF;

    -- RR-86 a RR-88: deriva el tipo de actor de sus relaciones de identidad.
    SELECT id_cuenta INTO v_cuenta FROM genera WHERE numero_reporte=p_reporte;
    PERFORM 1 FROM cuenta_funcionario WHERE id_cuenta=v_cuenta;
    v_funcionario := FOUND;
    PERFORM 1 FROM cuenta_visitante WHERE id_cuenta=v_cuenta;
    v_visitante_guia := FOUND;
    IF NOT v_visitante_guia THEN
        PERFORM 1 FROM cuenta_guia WHERE id_cuenta=v_cuenta;
        v_visitante_guia := FOUND;
    END IF;
    PERFORM 1 FROM verifica WHERE numero_reporte=p_reporte;
    v_verificada := FOUND;
    IF NOT (v_funcionario OR v_visitante_guia) THEN
        RAISE EXCEPTION 'RR-86: la cuenta generadora debe ser de visitante, guía o funcionario' USING ERRCODE='check_violation';
    END IF;
    IF v_incidencia.estado_operativo='preliminar' AND NOT v_visitante_guia THEN
        RAISE EXCEPTION 'RR-87: una preliminar debe ser generada por visitante o guía' USING ERRCODE='check_violation';
    END IF;
    IF (v_visitante_guia AND v_incidencia.estado_operativo <> 'preliminar' AND NOT v_verificada)
        OR (v_funcionario AND v_verificada) THEN
        RAISE EXCEPTION 'RR-88: verificación incompatible con el actor generador' USING ERRCODE='check_violation';
    END IF;

    -- RR-90: competencia territorial del funcionario responsable del cierre.
    IF EXISTS (
        SELECT 1 FROM cierra ci
        WHERE ci.numero_reporte=p_reporte
          AND NOT EXISTS (
            SELECT 1 FROM pertenece_a pa JOIN competencia co USING (rif_institucional)
            WHERE pa.cedula_funcionario=ci.cedula_funcionario
              AND (EXISTS (SELECT 1 FROM afecta_hito ah WHERE ah.numero_reporte=p_reporte
                          AND (ah.nombre_estado,ah.nombre_municipio)=(co.nombre_estado,co.nombre_municipio))
                OR EXISTS (SELECT 1 FROM afecta_tramo at WHERE at.numero_reporte=p_reporte
                          AND (at.nombre_estado,at.nombre_municipio)=(co.nombre_estado,co.nombre_municipio)))
          )
    ) THEN
        RAISE EXCEPTION 'RR-90: el funcionario de cierre carece de competencia territorial' USING ERRCODE='check_violation';
    END IF;

END;
$$;

-- Qué hace: Revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92).
/**
 * @brief Revalida las restricciones relacionales de las incidencias
 * ante modificaciones de sus entidades y asociaciones.
 * @restriction RR-18, RR-84, RR-85, RR-86, RR-87, RR-88,
 * RR-89, RR-90, RR-92
 *
 * @details En UPDATE y DELETE comprueba la incidencia identificada
 * mediante OLD.numero_reporte.
 *
 * En INSERT y UPDATE comprueba la incidencia identificada mediante
 * NEW.numero_reporte.
 *
 * Durante UPDATE comprueba ambas versiones para contemplar los
 * cambios del número de reporte y de las asociaciones.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_incidencia
 */
CREATE FUNCTION tf_incidencia_relaciones() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        -- Revalida la incidencia anteriormente asociada.
        PERFORM fn_verificar_incidencia(OLD.numero_reporte);
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        -- Revalida la incidencia correspondiente al nuevo registro.
        PERFORM fn_verificar_incidencia(NEW.numero_reporte);
    END IF;
    RETURN NULL;
END;
$$;

-- Qué hace: Al insertar, modificar o borrar en incidencia: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Comprueba la integridad relacional al registrar,
 * modificar o eliminar una incidencia.
 * @restriction RR-18, RR-84, RR-85, RR-86, RR-87, RR-88,
 * RR-89, RR-90, RR-92
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Permite registrar la incidencia, su cuenta generadora
 * y sus objetivos mediante sentencias independientes de una misma
 * transacción.
 *
 * Las restricciones se comprueban al confirmar la transacción,
 * salvo evaluación anticipada mediante SET CONSTRAINTS.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_incidencia_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON incidencia
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Al insertar, modificar o borrar en genera: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar sus asociaciones
 * con las cuentas generadoras.
 * @restriction RR-18, RR-86, RR-87, RR-88
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las incidencias afectadas conserven
 * una cuenta generadora y que su tipo de actor sea compatible
 * con el estado operativo y la existencia de verificación.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_genera_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON genera
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Al insertar, modificar o borrar en afecta_hito: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar sus asociaciones
 * con hitos patrimoniales.
 * @restriction RR-84, RR-90
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la exclusividad del tipo de objetivo
 * y la competencia territorial del funcionario de cierre,
 * cuando existe dicha asociación.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_afecta_hito_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Al insertar, modificar o borrar en afecta_tramo: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar sus asociaciones
 * con tramos de la infraestructura de movilidad.
 * @restriction RR-84, RR-85, RR-90
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la exclusividad del tipo de objetivo,
 * la existencia de vecinos entre los tramos afectados y la
 * competencia territorial correspondiente al cierre.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_afecta_tramo_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON afecta_tramo
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Al insertar, modificar o borrar en cierra: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar sus asociaciones
 * de cierre.
 * @restriction RR-87, RR-89, RR-90
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la correspondencia entre el estado operativo
 * y la existencia de cierre, además de la competencia territorial
 * del funcionario responsable.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_cierra_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON cierra
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Al insertar, modificar o borrar en prorroga: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar sus prórrogas.
 * @restriction RR-92
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la compatibilidad de las prórrogas con
 * la fecha estimada de resolución y el estado operativo.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_prorroga_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON prorroga
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Al insertar, modificar o borrar en verifica: revisa las reglas de la incidencia cuando cambian ella o sus vínculos (RR-18, RR-84 a RR-92); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar sus asociaciones
 * de verificación.
 * @restriction RR-87, RR-88
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que la existencia de verificación sea
 * compatible con el estado operativo y el tipo de actor
 * que generó la incidencia.
 *
 * @see tf_incidencia_relaciones
 */
CREATE CONSTRAINT TRIGGER tg_verifica_incidencia
    AFTER INSERT OR UPDATE OR DELETE ON verifica
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_incidencia_relaciones();

-- Qué hace: Revisa las incidencias si se modifica o borra una conexión entre tramos (RR-85).
/**
 * @brief Revalida las incidencias afectadas por la modificación
 * o eliminación de una conexión entre tramos.
 * @restriction RR-85
 *
 * @details Obtiene las claves de los tramos de origen y destino
 * de la conexión anterior mediante OLD.
 *
 * Bloquea ambos tramos mediante FOR NO KEY UPDATE en un orden
 * determinista definido por sus claves naturales.
 *
 * Comparte este mecanismo de bloqueo con fn_verificar_incidencia()
 * para coordinar las modificaciones de conecta con las operaciones
 * concurrentes sobre incidencias que afectan dichos tramos.
 *
 * Después del bloqueo, consulta afecta_tramo para identificar
 * los números de reporte relacionados con alguno de los extremos
 * de la conexión anterior.
 *
 * Utiliza SELECT DISTINCT para evitar comprobaciones duplicadas
 * y recorre los reportes ordenados por numero_reporte.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si una incidencia afectada
 * deja de satisfacer las restricciones comprobadas.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note El bloqueo se adquiere incluso si todavía no se observan
 * incidencias asociadas a los tramos. Esto permite coordinar
 * comprobaciones con transacciones concurrentes.
 *
 * @see fn_verificar_incidencia
 * @see tg_conecta_incidencias
 */
CREATE FUNCTION tf_conecta_verificar_incidencias() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
BEGIN
    -- Comparte el bloqueo de los extremos con la validación de RR-85.
    PERFORM 1 FROM tramo t
    WHERE (t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo)
        IN ((OLD.estado_origen,OLD.municipio_origen,OLD.via_origen,OLD.tramo_origen),
            (OLD.estado_destino,OLD.municipio_destino,OLD.via_destino,OLD.tramo_destino))
    ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo
    FOR NO KEY UPDATE OF t;

    -- Revalida las incidencias relacionadas con los extremos anteriores.
    FOR v_reporte IN
        SELECT DISTINCT numero_reporte
        FROM afecta_tramo
        WHERE (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
              IN ((OLD.estado_origen, OLD.municipio_origen, OLD.via_origen, OLD.tramo_origen),
                  (OLD.estado_destino, OLD.municipio_destino, OLD.via_destino, OLD.tramo_destino))
        ORDER BY numero_reporte
    LOOP
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END;
$$;

-- Qué hace: Al modificar o borrar en conecta: revisa las incidencias si se modifica o borra una conexión entre tramos (RR-85); se comprueba al COMMIT.
/**
 * @brief Comprueba que modificar o eliminar una conexión no
 * invalide las incidencias que afectan sus tramos.
 * @restriction RR-85
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Una conexión retirada puede dejar a un tramo afectado
 * sin otro tramo afectado como vecino.
 *
 * La comprobación diferida permite evaluar el resultado final
 * de las modificaciones y cascadas de claves foráneas.
 *
 * @see tf_conecta_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_conecta_incidencias
    AFTER UPDATE OR DELETE ON conecta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION tf_conecta_verificar_incidencias();

-- Qué hace: Revisa las incidencias si cambia la identidad de la cuenta que las reportó (RR-86 a RR-88).
/**
 * @brief Revalida las incidencias generadas por cuentas cuyas
 * asociaciones de identidad fueron modificadas.
 * @restriction RR-86, RR-87, RR-88
 *
 * @details Recupera los identificadores lógicos de las cuentas
 * correspondientes a OLD y NEW según el evento recibido.
 *
 * Consulta genera para identificar las incidencias relacionadas
 * con las cuentas afectadas.
 *
 * Recorre los reportes en orden de numero_reporte y ejecuta
 * fn_verificar_incidencia() para comprobar la compatibilidad
 * entre la identidad generadora, el estado y la verificación.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @see fn_verificar_incidencia
 */
CREATE FUNCTION tf_actor_verificar_incidencias() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_anterior INTEGER;
    v_actual INTEGER;
    v_reporte INTEGER;
BEGIN
    IF TG_OP IN ('UPDATE','DELETE') THEN v_anterior:=OLD.id_cuenta; END IF;
    IF TG_OP IN ('INSERT','UPDATE') THEN v_actual:=NEW.id_cuenta; END IF;

    -- Revalida las incidencias generadas por las cuentas afectadas.
    FOR v_reporte IN SELECT numero_reporte FROM genera
        WHERE id_cuenta IN (v_anterior,v_actual) ORDER BY numero_reporte
    LOOP
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END $$;

-- Qué hace: Al insertar, modificar o borrar en cuenta_visitante: revisa las incidencias si cambia la identidad de la cuenta que las reportó (RR-86 a RR-88); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar las asociaciones
 * de identidad de visitantes.
 * @restriction RR-86, RR-87, RR-88
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que los reportes generados por las cuentas
 * afectadas continúen siendo compatibles con su identidad.
 *
 * @see tf_actor_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_visitante_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_visitante
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- Qué hace: Al insertar, modificar o borrar en cuenta_guia: revisa las incidencias si cambia la identidad de la cuenta que las reportó (RR-86 a RR-88); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar las asociaciones
 * de identidad de guías turísticos.
 * @restriction RR-86, RR-87, RR-88
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba la compatibilidad entre la identidad de
 * las cuentas afectadas y las incidencias que generaron.
 *
 * @see tf_actor_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_guia_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_guia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- Qué hace: Al insertar, modificar o borrar en cuenta_funcionario: revisa las incidencias si cambia la identidad de la cuenta que las reportó (RR-86 a RR-88); se comprueba al COMMIT.
/**
 * @brief Revalida las incidencias al modificar las asociaciones
 * de identidad de funcionarios.
 * @restriction RR-86, RR-87, RR-88
 *
 * @event INSERT OR UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las incidencias generadas por las
 * cuentas afectadas mantengan un estado y una verificación
 * compatibles con el tipo de actor.
 *
 * @see tf_actor_verificar_incidencias
 */
CREATE CONSTRAINT TRIGGER tg_cuenta_funcionario_incidencias
    AFTER INSERT OR UPDATE OR DELETE ON cuenta_funcionario
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_actor_verificar_incidencias();

-- Qué hace: Revisa los cierres si cambia la competencia del ente del funcionario (RR-90).
/**
 * @brief Revalida los cierres de incidencias ante modificaciones
 * de la adscripción o competencia territorial institucional.
 * @restriction RR-90
 *
 * @details Recorre todos los números de reporte registrados
 * en cierra, ordenándolos por numero_reporte.
 *
 * Ejecuta fn_verificar_incidencia() para comprobar que cada
 * funcionario responsable de un cierre conserve competencia
 * sobre al menos uno de los municipios afectados.
 *
 * @return NULL. El valor de retorno se ignora en los triggers AFTER.
 *
 * @exception check_violation (23514) Si alguna modificación
 * invalida las restricciones de una incidencia cerrada.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note La implementación revalida todos los cierres existentes,
 * no únicamente los correspondientes a la institución modificada.
 *
 * @see fn_verificar_incidencia
 * @see tg_pertenece_a_cierres
 * @see tg_competencia_cierres
 */
CREATE FUNCTION tf_competencia_verificar_cierres() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
BEGIN
    FOR v_reporte IN SELECT numero_reporte FROM cierra ORDER BY numero_reporte LOOP
        PERFORM fn_verificar_incidencia(v_reporte);
    END LOOP;
    RETURN NULL;
END $$;

-- Qué hace: Al modificar o borrar en pertenece_a: revisa los cierres si cambia la competencia del ente del funcionario (RR-90); se comprueba al COMMIT.
/**
 * @brief Revalida los cierres cuando se modifica o elimina
 * la adscripción institucional de un funcionario.
 * @restriction RR-90
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que el funcionario responsable de un cierre
 * conserve una adscripción que acredite competencia territorial.
 *
 * @see tf_competencia_verificar_cierres
 */
CREATE CONSTRAINT TRIGGER tg_pertenece_a_cierres
    AFTER UPDATE OR DELETE ON pertenece_a
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_competencia_verificar_cierres();

-- Qué hace: Al modificar o borrar en competencia: revisa los cierres si cambia la competencia del ente del funcionario (RR-90); se comprueba al COMMIT.
/**
 * @brief Revalida los cierres cuando se modifican o eliminan
 * las competencias territoriales de los entes públicos.
 * @restriction RR-90
 *
 * @event UPDATE OR DELETE
 * @timing AFTER, DEFERRABLE INITIALLY DEFERRED
 * @granularity FOR EACH ROW
 *
 * @details Comprueba que las modificaciones de competencias
 * no invaliden la autorización territorial de los cierres
 * previamente registrados.
 *
 * @see tf_competencia_verificar_cierres
 */
CREATE CONSTRAINT TRIGGER tg_competencia_cierres
    AFTER UPDATE OR DELETE ON competencia
    DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION tf_competencia_verificar_cierres();

-- Qué hace: Pasa a «vencida» las incidencias activas cuyo plazo terminó a una fecha dada (RR-91).
/**
 * @brief Sincroniza los estados operativos de las incidencias
 * activas y vencidas respecto de una fecha de evaluación.
 * @restriction RR-91
 *
 * @param p_fecha Fecha de referencia utilizada para determinar
 * el vencimiento de las incidencias (DATE).
 *
 * @return INTEGER. Cantidad de incidencias cuyo estado operativo
 * fue modificado durante la ejecución.
 *
 * @details Selecciona las incidencias almacenadas como activas
 * o vencidas, recorriéndolas en orden de numero_reporte.
 *
 * Para cada incidencia, bloquea su fila mediante FOR NO KEY UPDATE
 * y comprueba nuevamente que exista y conserve un estado susceptible
 * de sincronización.
 *
 * Calcula la fecha límite efectiva mediante el mayor valor entre
 * la fecha estimada de resolución y las fechas de las prórrogas
 * registradas.
 *
 * La fecha límite es inclusiva:
 *
 * - activa: La fecha límite es igual o posterior a p_fecha.
 * - vencida: La fecha límite es anterior a p_fecha.
 *
 * Actualiza únicamente las incidencias cuyo estado calculado
 * difiere del estado almacenado.
 *
 * @post Las incidencias procesadas reflejan el estado correspondiente
 * a la fecha de evaluación, sujeto a la confirmación de la transacción.
 *
 * @exception null_value_not_allowed (22004) Si p_fecha es NULL.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @note La fecha explícita permite realizar pruebas deterministas
 * sin depender del reloj del servidor.
 *
 * No modifica las incidencias preliminares, descartadas ni resueltas.
 * La función no ejecuta un COMMIT propio.
 *
 * @see fn_sincronizar_incidencias
 * @see fn_estado_incidencia_vigente
 */
CREATE FUNCTION fn_actualizar_vencimientos(p_fecha DATE) RETURNS INTEGER
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_reporte INTEGER;
    v_estado VARCHAR(30);
    v_limite DATE;
    v_nuevo VARCHAR(30);
    v_cambios INTEGER:=0;
BEGIN
    IF p_fecha IS NULL THEN
        RAISE EXCEPTION 'RR-91: fecha de evaluación obligatoria' USING ERRCODE='null_value_not_allowed';
    END IF;
    FOR v_reporte IN SELECT numero_reporte FROM incidencia
        WHERE estado_operativo IN ('activa','vencida') ORDER BY numero_reporte
    LOOP
        -- Bloquea y revalida el reporte antes de consultar sus prórrogas.
        SELECT estado_operativo,fecha_estimada_resolucion INTO v_estado,v_limite
        FROM incidencia WHERE numero_reporte=v_reporte FOR NO KEY UPDATE;
        IF NOT FOUND OR v_estado NOT IN ('activa','vencida') THEN CONTINUE; END IF;

        -- RR-91: determina la fecha límite efectiva y su estado.
        SELECT greatest(v_limite,max(nueva_fecha)) INTO v_limite
        FROM prorroga WHERE numero_reporte=v_reporte;
        v_nuevo:=CASE WHEN v_limite>=p_fecha THEN 'activa' ELSE 'vencida' END;

        -- Evita escrituras cuando el estado almacenado ya es correcto.
        IF v_estado<>v_nuevo THEN
            UPDATE incidencia SET estado_operativo=v_nuevo WHERE numero_reporte=v_reporte;
            v_cambios:=v_cambios+1;
        END IF;
    END LOOP;
    RETURN v_cambios;
END $$;

-- Qué hace: Ejecuta la actualización de vencimientos con la fecha de hoy en Venezuela (RR-91).
/**
 * @brief Ejecuta la sincronización de vencimientos utilizando
 * la fecha actual de Venezuela.
 * @restriction RR-91
 *
 * @return INTEGER. Cantidad de incidencias cuyo estado fue
 * modificado por fn_actualizar_vencimientos().
 *
 * @details Obtiene el instante de inicio de la sentencia mediante
 * statement_timestamp(), lo convierte a la zona horaria
 * America/Caracas y extrae la fecha correspondiente.
 *
 * Delega las comprobaciones y actualizaciones en
 * fn_actualizar_vencimientos().
 *
 * @security Utiliza los privilegios del invocador. Su ejecución
 * requiere los permisos necesarios para actualizar las incidencias.
 *
 * @note Constituye el punto de entrada de la tarea periódica
 * instalada mediante pg_cron. La programación se configura
 * por separado en database/jobs/incidencias-vencimientos.sql.
 *
 * @see fn_actualizar_vencimientos
 */
CREATE FUNCTION fn_sincronizar_incidencias() RETURNS INTEGER
LANGUAGE sql SET search_path = rutasvzla, pg_temp AS $$
    SELECT fn_actualizar_vencimientos((statement_timestamp() AT TIME ZONE 'America/Caracas')::date);
$$;

-- Qué hace: Devuelve el estado real de una incidencia según su fecha límite (RR-91).
/**
 * @brief Calcula el estado operativo efectivo de una incidencia
 * según su fecha límite de resolución.
 * @restriction RR-91
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 * @param p_estado Estado operativo recibido (VARCHAR).
 * @param p_limite Fecha estimada de resolución original (DATE).
 *
 * @return VARCHAR. Estado efectivo correspondiente a la fecha
 * actual de Venezuela.
 *
 * @details Para estados distintos de activa y vencida, devuelve
 * directamente el estado recibido.
 *
 * Para incidencias activas o vencidas, obtiene la mayor fecha
 * registrada en prorroga y calcula la fecha límite efectiva
 * mediante greatest().
 *
 * Devuelve activa cuando la fecha límite es igual o posterior
 * a la fecha local actual. En caso contrario, devuelve vencida.
 *
 * @note Se declara STABLE porque consulta datos del gestor
 * y utiliza el instante de inicio de la sentencia como referencia.
 *
 * Permite obtener el estado efectivo entre ejecuciones de la
 * tarea programada, sin modificar el estado almacenado.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @see fn_actualizar_vencimientos
 * @see fn_sincronizar_incidencias
 */
CREATE FUNCTION fn_estado_incidencia_vigente(p_reporte INTEGER,p_estado VARCHAR,p_limite DATE) RETURNS VARCHAR
LANGUAGE plpgsql STABLE SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_prorroga DATE;
BEGIN
    IF p_estado NOT IN ('activa','vencida') THEN
        RETURN p_estado;
    END IF;

    -- RR-91: calcula el estado efectivo mediante el mayor plazo registrado.
    SELECT max(nueva_fecha) INTO v_prorroga FROM prorroga WHERE numero_reporte=p_reporte;
    IF greatest(p_limite,v_prorroga) >= (statement_timestamp() AT TIME ZONE 'America/Caracas')::date THEN
        RETURN 'activa';
    END IF;
    RETURN 'vencida';
END;
$$;

-- Qué hace: Devuelve los municipios que toca una incidencia.
/**
 * @brief Recupera los municipios afectados por una incidencia.
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - nombre_estado: Estado al que pertenece el municipio afectado.
 * - nombre_municipio: Municipio afectado por la incidencia.
 *
 * @details Recupera el territorio correspondiente al hito afectado
 * o a los tramos afectados.
 *
 * Utiliza UNION para consolidar los resultados y eliminar los
 * municipios duplicados cuando varios tramos pertenecen al mismo
 * territorio.
 *
 * @note Se declara STABLE porque consulta relaciones existentes
 * sin modificar sus datos.
 *
 * La función determina el territorio afectado, pero no comprueba
 * por sí sola la autorización de un actor institucional.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * @see fn_funcionario_competente
 * @see fn_consultar_incidencias
 */
CREATE FUNCTION fn_territorio_incidencia(p_reporte INTEGER)
RETURNS TABLE(nombre_estado VARCHAR,nombre_municipio VARCHAR)
LANGUAGE sql STABLE SET search_path = rutasvzla, pg_temp AS $$
    SELECT h.nombre_estado,h.nombre_municipio FROM afecta_hito h WHERE h.numero_reporte=p_reporte
    UNION
    SELECT t.nombre_estado,t.nombre_municipio FROM afecta_tramo t WHERE t.numero_reporte=p_reporte;
$$;

-- Qué hace: Revisa que el funcionario de la sesión tenga competencia sobre la incidencia (RR-90).
/**
 * @brief Comprueba la competencia territorial del funcionario
 * actual sobre una incidencia.
 * @restriction RR-90
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 *
 * @return VARCHAR. Cédula del funcionario actual cuando su
 * institución tiene competencia sobre el territorio afectado.
 *
 * @pre La cuenta actual debe corresponder a un funcionario.
 *
 * @details Recupera la identidad del funcionario mediante
 * fn_funcionario_actual().
 *
 * Consulta su adscripción institucional en pertenece_a y las
 * competencias territoriales de dicha institución en competencia.
 *
 * Utiliza fn_territorio_incidencia() para comprobar la existencia
 * de al menos un municipio afectado sobre el que la institución
 * tenga competencia.
 *
 * Bloquea mediante FOR SHARE las filas de pertenece_a y competencia
 * que acreditan la autorización territorial, protegiéndolas durante
 * las operaciones de escritura.
 *
 * @exception insufficient_privilege (42501) Si la cuenta no
 * corresponde a un funcionario válido o su institución carece
 * de competencia sobre los municipios afectados.
 *
 * @security Utiliza los privilegios del invocador y fija search_path
 * a rutasvzla, pg_temp.
 *
 * La identidad del funcionario se obtiene del contexto transaccional,
 * no mediante parámetros proporcionados por el cliente.
 *
 * @note RR-90 exige competencia sobre al menos uno de los
 * municipios afectados para el cierre. El mismo criterio se
 * aplica provisionalmente a las operaciones de verificación
 * y prórroga correspondientes a HU-20 y HU-36.
 *
 * @see fn_funcionario_actual
 * @see fn_territorio_incidencia
 * @see sp_reportar_incidencia
 * @see sp_verificar_incidencia
 * @see sp_prorrogar_incidencia
 * @see sp_cerrar_incidencia
 */
CREATE FUNCTION fn_funcionario_competente(p_reporte INTEGER) RETURNS VARCHAR
LANGUAGE plpgsql SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_funcionario VARCHAR := fn_funcionario_actual();
BEGIN
    PERFORM 1 FROM pertenece_a pa JOIN competencia co USING(rif_institucional)
        JOIN fn_territorio_incidencia(p_reporte) t USING(nombre_estado,nombre_municipio)
    WHERE pa.cedula_funcionario=v_funcionario FOR SHARE OF pa,co;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Funcionario sin competencia territorial' USING ERRCODE='insufficient_privilege';
    END IF;
    RETURN v_funcionario;
END;
$$;

-- Qué hace: Registra una incidencia sobre un hito o tramos; la de visitante nace preliminar (RR-18, RR-84 a RR-88).
/**
 * @brief Registra una incidencia junto con su cuenta generadora
 * y los objetivos afectados.
 * @restriction RR-18, RR-84, RR-85, RR-86, RR-87, RR-88, RR-91
 *
 * @param p_deteccion Fecha y hora de detección del evento (TIMESTAMP).
 * @param p_estimada Fecha estimada de resolución (DATE).
 * @param p_severidad Nivel de severidad de la incidencia (VARCHAR).
 * @param p_narrativa Descripción textual del evento (TEXT).
 *
 * @param p_hito Objeto JSONB que representa la clave territorial
 * de un hito patrimonial mediante las propiedades nombre_estado,
 * nombre_municipio, nombre_parroquia y nombre_hito.
 *
 * NULL indica que no se proporciona un hito como objetivo.
 *
 * @param p_tramos Arreglo JSONB de objetos que representan las
 * claves de los tramos afectados mediante nombre_estado,
 * nombre_municipio, nombre_via y numero_tramo.
 *
 * Debe proporcionarse un arreglo vacío cuando el objetivo
 * de la incidencia es un hito patrimonial.
 *
 * @param[out] p_reporte Número de reporte generado por el gestor
 * para la nueva incidencia (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un visitante,
 * guía turístico o funcionario.
 *
 * @details Determina el tipo de actor mediante el rol activo
 * y comprueba la identidad correspondiente.
 *
 * Las incidencias generadas por visitantes y guías se registran
 * inicialmente con estado preliminar. Las incidencias generadas
 * por funcionarios se registran inicialmente como activas.
 *
 * Comprueba la estructura básica de los parámetros JSONB
 * y registra la incidencia en el gestor.
 *
 * Establece la asociación de la cuenta generadora en genera
 * y registra los objetivos en afecta_hito o afecta_tramo.
 *
 * Comprueba explícitamente las restricciones relacionales mediante
 * fn_verificar_incidencia().
 *
 * Si el generador es un funcionario, comprueba su competencia
 * territorial y ajusta el estado operativo según la fecha
 * límite efectiva de resolución.
 *
 * @post Si la operación y las restricciones de la transacción
 * se satisfacen, la incidencia queda registrada con su cuenta
 * generadora y su objetivo correspondiente.
 *
 * @exception insufficient_privilege (42501) Si el rol o
 * la identidad no están autorizados, o si el funcionario carece
 * de competencia territorial.
 *
 * @exception invalid_parameter_value (22023) Si los parámetros
 * JSONB no presentan la estructura requerida.
 *
 * @exception check_violation (23514) Si se incumplen las
 * restricciones relacionales o declarativas de la incidencia.
 *
 * @exception foreign_key_violation (23503) Si algún objetivo
 * indicado no corresponde a un registro existente.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * El número de reporte es generado por el gestor y la identidad
 * de la cuenta generadora se obtiene del contexto transaccional.
 *
 * @note Implementa HU-19. El estado inicial y la cuenta generadora
 * no son parámetros controlados por el cliente.
 *
 * @see fn_cuenta_actual
 * @see fn_visitante_actual
 * @see fn_guia_actual
 * @see fn_funcionario_actual
 * @see fn_verificar_incidencia
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 */
CREATE PROCEDURE sp_reportar_incidencia(p_deteccion TIMESTAMP,p_estimada DATE,p_severidad VARCHAR,
    p_narrativa TEXT,p_hito JSONB,p_tramos JSONB,OUT p_reporte INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta INTEGER := fn_cuenta_actual();
    v_estado VARCHAR;
BEGIN
    -- RR-86 y RR-87: determina el actor y el estado inicial.
    CASE current_setting('role',true)
        WHEN 'rol_visitante' THEN PERFORM fn_visitante_actual(); v_estado:='preliminar';
        WHEN 'rol_guia' THEN PERFORM 1 FROM fn_guia_actual(); v_estado:='preliminar';
        WHEN 'rol_funcionario' THEN PERFORM fn_funcionario_actual(); v_estado:='activa';
        ELSE RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE='insufficient_privilege';
    END CASE;
    IF p_tramos IS NULL OR jsonb_typeof(p_tramos)<>'array'
       OR (p_hito IS NOT NULL AND jsonb_typeof(p_hito)<>'object') THEN
        RAISE EXCEPTION 'Formato del objetivo inválido' USING ERRCODE='invalid_parameter_value';
    END IF;

    INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
        VALUES(p_deteccion,p_severidad,p_narrativa,v_estado,p_estimada) RETURNING numero_reporte INTO p_reporte;

    -- RR-18: establece la cuenta generadora de la incidencia.
    INSERT INTO genera VALUES(p_reporte,v_cuenta);

    -- RR-84: registra los objetivos afectados.
    IF p_hito IS NOT NULL THEN
        INSERT INTO afecta_hito VALUES(p_reporte,p_hito->>'nombre_estado',p_hito->>'nombre_municipio',
            p_hito->>'nombre_parroquia',p_hito->>'nombre_hito');
    END IF;
    INSERT INTO afecta_tramo
        SELECT p_reporte,t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo
        FROM jsonb_to_recordset(p_tramos) t(nombre_estado VARCHAR,nombre_municipio VARCHAR,nombre_via VARCHAR,numero_tramo INTEGER);

    PERFORM fn_verificar_incidencia(p_reporte);

    -- Comprueba la competencia del funcionario y el estado efectivo.
    IF v_estado='activa' THEN
        PERFORM fn_funcionario_competente(p_reporte);
        UPDATE incidencia SET estado_operativo=fn_estado_incidencia_vigente(p_reporte,v_estado,p_estimada)
        WHERE numero_reporte=p_reporte;
    END IF;
END;
$$;

-- Qué hace: Lista las incidencias del territorio del funcionario de la sesión.
/**
 * @brief Consulta las incidencias correspondientes al territorio
 * de competencia del funcionario actual.
 *
 * @return SETOF incidencia. Conjunto de registros que contiene
 * el número de reporte, fecha de detección, severidad, narrativa,
 * estado operativo efectivo, fecha estimada de resolución y
 * fecha de cierre.
 *
 * Los resultados se ordenan por numero_reporte.
 *
 * @pre La cuenta actual debe corresponder a un funcionario.
 *
 * @details Recupera la identidad del funcionario mediante
 * fn_funcionario_actual().
 *
 * Selecciona las incidencias cuyo territorio afectado coincide
 * con al menos un municipio de competencia de la institución
 * a la que pertenece el funcionario.
 *
 * Utiliza fn_estado_incidencia_vigente() para presentar el estado
 * efectivo de cada reporte, independientemente del estado
 * almacenado por la última sincronización de vencimientos.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un funcionario válido.
 *
 * @security Se declara SECURITY DEFINER y fija search_path
 * a rutasvzla, pg_temp.
 *
 * La fase 04 transfiere su propiedad a rv_reader, rol interno
 * sin LOGIN ni BYPASSRLS. Por tanto, las lecturas de incidencia
 * y competencia quedan sujetas a las políticas RLS correspondientes.
 *
 * La consulta conserva además su comprobación explícita
 * de competencia territorial.
 *
 * No devuelve la identidad de la cuenta generadora.
 *
 * @note Contrato de consulta utilizado por HU-20, HU-36 y HU-37.
 * La autorización de las escrituras se comprueba por separado
 * mediante los procedimientos de negocio.
 *
 * @see fn_funcionario_actual
 * @see fn_territorio_incidencia
 * @see fn_estado_incidencia_vigente
 * @see fn_detalle_incidencias_gestion
 */
CREATE FUNCTION fn_consultar_incidencias() RETURNS SETOF incidencia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_funcionario VARCHAR := fn_funcionario_actual();
BEGIN
    RETURN QUERY SELECT i.numero_reporte,i.fecha_hora_deteccion,i.nivel_severidad,i.narrativa_evento,
        fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)::varchar(30),
        i.fecha_estimada_resolucion,i.fecha_cierre
    FROM incidencia i
    WHERE EXISTS (SELECT 1 FROM pertenece_a pa JOIN competencia co USING(rif_institucional)
        JOIN fn_territorio_incidencia(i.numero_reporte) t USING(nombre_estado,nombre_municipio)
        WHERE pa.cedula_funcionario=v_funcionario)
    ORDER BY i.numero_reporte;
END;
$$;

-- Qué hace: El funcionario confirma (activa) o descarta una incidencia preliminar (RR-87, RR-88).
/**
 * @brief Verifica una incidencia preliminar y determina si
 * debe confirmarse o descartarse.
 * @restriction RR-87, RR-88, RR-91
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 *
 * @param p_confirmar Decisión de verificación (BOOLEAN).
 * TRUE confirma la incidencia y FALSE la descarta.
 *
 * @param p_severidad Nuevo nivel de severidad (VARCHAR).
 * Durante una confirmación, NULL conserva la severidad existente.
 * Durante un descarte, este parámetro no modifica la severidad.
 *
 * @pre La cuenta actual debe corresponder a un funcionario
 * con competencia territorial sobre la incidencia.
 *
 * @pre La incidencia debe encontrarse en estado preliminar.
 *
 * @details Recupera y bloquea la incidencia mediante
 * FOR NO KEY UPDATE para coordinar intentos concurrentes
 * de verificación.
 *
 * Comprueba la competencia territorial del funcionario y
 * verifica que la incidencia continúe siendo preliminar.
 *
 * Registra la asociación de verificación en verifica.
 *
 * Si la decisión es confirmar, actualiza opcionalmente la
 * severidad y determina el estado activo o vencido mediante
 * fn_estado_incidencia_vigente().
 *
 * Si la decisión es descartar, establece el estado descartada
 * y conserva la severidad anterior.
 *
 * Ejecuta fn_verificar_incidencia() para comprobar la
 * integridad del resultado.
 *
 * @post Si la operación se confirma, la incidencia abandona
 * el estado preliminar y conserva el registro de su verificación.
 *
 * @exception no_data_found (P0002) Si la incidencia no existe.
 *
 * @exception insufficient_privilege (42501) Si la identidad
 * del funcionario no es válida o carece de competencia territorial.
 *
 * @exception check_violation (23514) Si la incidencia no es
 * preliminar, la decisión es nula o se incumplen otras
 * restricciones de integridad.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad del funcionario responsable se obtiene mediante
 * fn_funcionario_competente().
 *
 * @note Implementa HU-20. Una incidencia que ya abandonó el
 * estado preliminar no puede verificarse nuevamente mediante
 * este procedimiento.
 *
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 * @see fn_verificar_incidencia
 */
CREATE PROCEDURE sp_verificar_incidencia(p_reporte INTEGER,p_confirmar BOOLEAN,p_severidad VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_incidencia incidencia%ROWTYPE; v_funcionario VARCHAR;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte=p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Incidencia inexistente' USING ERRCODE='no_data_found'; END IF;
    v_funcionario:=fn_funcionario_competente(p_reporte);

    -- RR-87 y RR-88: restringe la verificación al estado preliminar.
    IF v_incidencia.estado_operativo<>'preliminar' OR p_confirmar IS NULL THEN
        RAISE EXCEPTION 'Solo se verifica una preliminar' USING ERRCODE='check_violation';
    END IF;

    INSERT INTO verifica VALUES(p_reporte,v_funcionario);

    -- RR-91: calcula el estado efectivo cuando se confirma la incidencia.
    UPDATE incidencia SET nivel_severidad=CASE WHEN p_confirmar THEN coalesce(p_severidad,nivel_severidad) ELSE nivel_severidad END,
        estado_operativo=CASE WHEN p_confirmar THEN fn_estado_incidencia_vigente(p_reporte,'activa',fecha_estimada_resolucion) ELSE 'descartada' END
    WHERE numero_reporte=p_reporte;

    PERFORM fn_verificar_incidencia(p_reporte);
END;
$$;

-- Qué hace: Amplía la fecha límite de una incidencia con una justificación (RR-92).
/**
 * @brief Registra una prórroga para ampliar la fecha límite
 * de resolución de una incidencia.
 * @restriction RR-91, RR-92
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 * @param p_fecha Nueva fecha límite de resolución (DATE).
 *
 * @param p_justificacion Justificación textual de la ampliación
 * del plazo (TEXT). No puede ser nula ni estar vacía.
 *
 * @pre La cuenta actual debe corresponder a un funcionario
 * con competencia territorial sobre la incidencia.
 *
 * @pre La incidencia debe encontrarse almacenada como activa
 * o vencida.
 *
 * @details Recupera y bloquea la incidencia mediante
 * FOR NO KEY UPDATE antes de consultar las prórrogas existentes.
 *
 * Comprueba la competencia territorial del funcionario y
 * obtiene la fecha límite efectiva mediante el mayor valor
 * entre la fecha estimada original y las prórrogas registradas.
 *
 * Exige que la nueva fecha sea estrictamente posterior a
 * dicho límite y que exista una justificación no vacía.
 *
 * Registra una nueva asociación en prorroga, conservando
 * la fecha estimada de resolución original.
 *
 * Recalcula el estado operativo de la incidencia y comprueba
 * nuevamente sus restricciones relacionales.
 *
 * @post Si la operación se confirma, se incorpora la nueva
 * prórroga y se actualiza el estado operativo efectivo.
 *
 * @exception no_data_found (P0002) Si la incidencia no existe.
 *
 * @exception insufficient_privilege (42501) Si la identidad
 * del funcionario no es válida o carece de competencia territorial.
 *
 * @exception check_violation (23514) Si el estado no permite
 * una prórroga, la nueva fecha no supera el plazo efectivo,
 * la justificación es inválida o se incumplen otras restricciones.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * @note Implementa HU-36. Una prórroga puede devolver una
 * incidencia vencida al estado activo si el nuevo plazo
 * alcanza o supera la fecha actual de Venezuela.
 *
 * La ampliación no elimina las prórrogas anteriores.
 *
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 * @see fn_verificar_incidencia
 */
CREATE PROCEDURE sp_prorrogar_incidencia(p_reporte INTEGER,p_fecha DATE,p_justificacion TEXT)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_incidencia incidencia%ROWTYPE; v_limite DATE;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte=p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Incidencia inexistente' USING ERRCODE='no_data_found'; END IF;
    PERFORM fn_funcionario_competente(p_reporte);

    -- RR-92: la nueva fecha debe superar el mayor plazo registrado.
    SELECT greatest(v_incidencia.fecha_estimada_resolucion,max(nueva_fecha)) INTO v_limite FROM prorroga WHERE numero_reporte=p_reporte;
    IF v_incidencia.estado_operativo NOT IN ('activa','vencida') OR p_fecha IS NULL OR p_fecha<=v_limite
       OR p_justificacion IS NULL OR btrim(p_justificacion)='' THEN
        RAISE EXCEPTION 'RR-92: prórroga no válida' USING ERRCODE='check_violation';
    END IF;

    INSERT INTO prorroga VALUES(p_reporte,p_fecha,p_justificacion);

    -- RR-91: recalcula el estado operativo con la nueva fecha límite.
    UPDATE incidencia SET estado_operativo=fn_estado_incidencia_vigente(p_reporte,estado_operativo,fecha_estimada_resolucion)
    WHERE numero_reporte=p_reporte;

    PERFORM fn_verificar_incidencia(p_reporte);
END;
$$;

-- Qué hace: Cierra (resuelve) una incidencia activa; solo un funcionario competente (RR-89, RR-90).
/**
 * @brief Registra el cierre de una incidencia cuyo estado
 * operativo efectivo sea activo.
 * @restriction RR-89, RR-90, RR-91
 *
 * @param p_reporte Número identificador de la incidencia (INTEGER).
 *
 * @pre La cuenta actual debe corresponder a un funcionario
 * con competencia territorial sobre la incidencia.
 *
 * @pre La incidencia debe encontrarse efectivamente activa.
 *
 * @details Recupera y bloquea la incidencia mediante
 * FOR NO KEY UPDATE.
 *
 * Comprueba la competencia territorial del funcionario y
 * calcula el estado efectivo de la incidencia para evitar
 * utilizar un estado almacenado que todavía no ha sido
 * actualizado por la tarea de vencimientos.
 *
 * Si la incidencia continúa activa, registra la asociación
 * de cierre en cierra y establece el estado resuelta.
 *
 * La fecha de cierre se obtiene mediante statement_timestamp()
 * convertido a la fecha local de Venezuela.
 *
 * Finalmente comprueba las restricciones relacionales
 * correspondientes al cierre.
 *
 * @post Si la operación se confirma, la incidencia queda
 * resuelta con su fecha de cierre y funcionario responsable.
 *
 * @exception no_data_found (P0002) Si la incidencia no existe.
 *
 * @exception insufficient_privilege (42501) Si la identidad
 * del funcionario no es válida o carece de competencia territorial.
 *
 * @exception check_violation (23514) Si el estado efectivo
 * no es activo o se incumplen otras restricciones de integridad.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad del funcionario y la fecha de cierre son
 * determinadas por el gestor y no se reciben como parámetros.
 *
 * @note Implementa HU-37. Una incidencia efectivamente vencida
 * no puede cerrarse mediante este procedimiento mientras
 * permanezca en dicho estado.
 *
 * @see fn_funcionario_competente
 * @see fn_estado_incidencia_vigente
 * @see fn_verificar_incidencia
 */
CREATE PROCEDURE sp_cerrar_incidencia(p_reporte INTEGER)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE v_incidencia incidencia%ROWTYPE; v_funcionario VARCHAR;
BEGIN
    SELECT * INTO v_incidencia FROM incidencia WHERE numero_reporte=p_reporte FOR NO KEY UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Incidencia inexistente' USING ERRCODE='no_data_found'; END IF;

    -- RR-90: comprueba la competencia territorial del funcionario.
    v_funcionario:=fn_funcionario_competente(p_reporte);

    -- RR-91: exige que la incidencia continúe efectivamente activa.
    IF fn_estado_incidencia_vigente(p_reporte,v_incidencia.estado_operativo,v_incidencia.fecha_estimada_resolucion)<>'activa' THEN
        RAISE EXCEPTION 'Solo se cierra una incidencia activa' USING ERRCODE='check_violation';
    END IF;

    -- RR-89: registra el cierre y establece el estado resuelto.
    INSERT INTO cierra VALUES(p_reporte,v_funcionario);
    UPDATE incidencia SET estado_operativo='resuelta',fecha_cierre=(statement_timestamp() AT TIME ZONE 'America/Caracas')::date WHERE numero_reporte=p_reporte;

    PERFORM fn_verificar_incidencia(p_reporte);
END;
$$;

-- Qué hace: Lista los hitos y tramos que se pueden elegir al reportar una incidencia.
/**
 * @brief Recupera las opciones de hitos y tramos que pueden
 * seleccionarse al reportar una incidencia.
 *
 * @return JSONB con las siguientes propiedades:
 *
 * - hitos: Arreglo de objetos que contienen nombre_estado,
 *   nombre_municipio, nombre_parroquia y nombre_hito.
 *
 * - tramos: Arreglo de objetos que contienen nombre_estado,
 *   nombre_municipio, nombre_via y numero_tramo.
 *
 * Cada colección se representa mediante un arreglo vacío
 * cuando no existen registros.
 *
 * @pre La cuenta actual debe corresponder a un visitante,
 * guía turístico o funcionario.
 *
 * @details Comprueba el rol activo y valida la identidad
 * correspondiente mediante las funciones de resolución de actor.
 *
 * Recupera las claves naturales de los hitos patrimoniales
 * y de los tramos de movilidad registrados.
 *
 * Construye ambas colecciones mediante agregaciones JSONB
 * independientes, ordenadas por los componentes de sus claves.
 *
 * @exception insufficient_privilege (42501) Si el rol activo
 * o la identidad del actor no están autorizados.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La consulta presenta el catálogo general de objetivos y
 * no aplica un filtro de competencia territorial por municipio.
 *
 * @note Contrato de lectura utilizado por la capa de presentación.
 * La selección de un objetivo no constituye una autorización
 * definitiva para registrar una incidencia.
 *
 * Las restricciones relacionales y la competencia del funcionario
 * se comprueban durante sp_reportar_incidencia().
 *
 * @see fn_visitante_actual
 * @see fn_guia_actual
 * @see fn_funcionario_actual
 * @see sp_reportar_incidencia
 */
CREATE FUNCTION fn_consultar_objetivos_incidencia() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_hitos JSONB;
    v_tramos JSONB;
BEGIN
    CASE current_setting('role',true)
        WHEN 'rol_visitante' THEN PERFORM fn_visitante_actual();
        WHEN 'rol_guia' THEN PERFORM 1 FROM fn_guia_actual();
        WHEN 'rol_funcionario' THEN PERFORM fn_funcionario_actual();
        ELSE RAISE EXCEPTION 'Rol no autorizado' USING ERRCODE='42501';
    END CASE;

    -- Construye el catálogo de claves territoriales de hitos.
    SELECT coalesce(jsonb_agg(jsonb_build_object(
        'nombre_estado',h.nombre_estado,'nombre_municipio',h.nombre_municipio,
        'nombre_parroquia',h.nombre_parroquia,'nombre_hito',h.nombre_hito)
        ORDER BY h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito),'[]'::jsonb)
    INTO v_hitos FROM hito h;

    -- Construye el catálogo de claves naturales de tramos.
    SELECT coalesce(jsonb_agg(jsonb_build_object(
        'nombre_estado',t.nombre_estado,'nombre_municipio',t.nombre_municipio,
        'nombre_via',t.nombre_via,'numero_tramo',t.numero_tramo)
        ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo),'[]'::jsonb)
    INTO v_tramos FROM tramo t;

    RETURN jsonb_build_object('hitos',v_hitos,'tramos',v_tramos);
END;
$$;

-- Qué hace: Devuelve el detalle de las incidencias del territorio del funcionario con su plazo real.
/**
 * @brief Consulta el detalle de las incidencias correspondientes
 * al territorio de competencia del funcionario actual.
 * @restriction RR-91
 *
 * @return JSONB. Arreglo de incidencias autorizadas, ordenadas
 * por numero_reporte.
 *
 * Cada objeto contiene los atributos recuperados mediante
 * fn_consultar_incidencias() y las siguientes propiedades
 * adicionales:
 *
 * - fecha_limite: Mayor fecha entre la estimada originalmente
 *   y las prórrogas registradas.
 *
 * - hito: Objeto que representa el hito afectado o NULL
 *   cuando la incidencia no afecta un hito.
 *
 * - tramos: Arreglo de tramos afectados, ordenados por estado,
 *   municipio, vía y número de tramo.
 *
 * Si no existen incidencias autorizadas, devuelve un arreglo
 * vacío.
 *
 * @pre La cuenta actual debe corresponder a un funcionario.
 *
 * @details Recupera las incidencias autorizadas mediante
 * fn_consultar_incidencias().
 *
 * Recorre los registros mediante un ciclo FOR y consulta
 * individualmente las prórrogas, el hito afectado y los
 * tramos asociados a cada número de reporte.
 *
 * Utiliza to_jsonb() para convertir los registros relacionales
 * y elimina numero_reporte de los objetos que representan
 * los objetivos afectados, evitando repetir el identificador
 * de la incidencia dentro de sus asociaciones.
 *
 * Calcula la fecha límite efectiva mediante greatest() y
 * construye progresivamente el arreglo de resultados.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un funcionario válido.
 *
 * @security Se declara SECURITY DEFINER y fija search_path
 * a rutasvzla, pg_temp.
 *
 * La fase 04 transfiere su propiedad a rv_reader, rol interno
 * sin LOGIN ni BYPASSRLS. La consulta inicial de incidencias
 * queda sujeta a las políticas RLS y a las comprobaciones
 * explícitas de competencia territorial.
 *
 * Los detalles se recuperan únicamente para los números
 * de reporte devueltos por dicha consulta.
 *
 * @note La implementación utiliza procesamiento iterativo
 * y consultas independientes para construir los detalles,
 * conforme a las restricciones académicas sobre subconsultas
 * en SELECT y FROM.
 *
 * No ejecuta operaciones de escritura. El estado operativo
 * presentado corresponde al estado efectivo calculado durante
 * la consulta inicial.
 *
 * @see fn_consultar_incidencias
 * @see fn_estado_incidencia_vigente
 */
CREATE FUNCTION fn_detalle_incidencias_gestion() RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_detalle JSONB := '[]'::jsonb;
    v_prorroga DATE;
    v_hito JSONB;
    v_tramos JSONB;
    i RECORD;
BEGIN
    FOR i IN SELECT * FROM fn_consultar_incidencias() c ORDER BY c.numero_reporte LOOP

        -- Recupera el mayor plazo adicional y los objetivos afectados.
        SELECT max(p.nueva_fecha) INTO v_prorroga FROM prorroga p WHERE p.numero_reporte=i.numero_reporte;
        SELECT to_jsonb(h)-'numero_reporte' INTO v_hito FROM afecta_hito h WHERE h.numero_reporte=i.numero_reporte;
        SELECT coalesce(jsonb_agg(to_jsonb(t)-'numero_reporte'
            ORDER BY t.nombre_estado,t.nombre_municipio,t.nombre_via,t.numero_tramo),'[]'::jsonb)
        INTO v_tramos FROM afecta_tramo t WHERE t.numero_reporte=i.numero_reporte;

        -- Incorpora el detalle del reporte autorizado al arreglo final.
        v_detalle := v_detalle || jsonb_build_array(to_jsonb(i) || jsonb_build_object(
            'fecha_limite',greatest(i.fecha_estimada_resolucion,v_prorroga),
            'hito',v_hito,
            'tramos',v_tramos));
    END LOOP;
    RETURN v_detalle;
END;
$$;