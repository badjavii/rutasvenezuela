-- ============================================================
/**
 * @file database/03_reglas/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Gestión administrativa de los eventos asociados a hitos
 * patrimoniales.
 * @spec SDD-TP-05
 *
 * @see specs/territory-heritage/patrimonio-eventos/spec.md
 *
 * @functions
 * 1. fn_consultar_eventos
 *
 * @procedures
 * 1. sp_registrar_evento
 * 2. sp_modificar_evento
 * 3. sp_eliminar_evento
 *
 * @pre Las relaciones evento e hito deben existir. La función
 * fn_administrador_actual() debe estar disponible al ejecutar las
 * rutinas.
 *
 * @note Implementa HU-24.1 a HU-24.4 para registrar, consultar,
 * modificar y eliminar eventos culturales asociados a hitos
 * patrimoniales.
 *
 * La clave natural de evento comprende la clave del hito, el nombre
 * del evento y su fecha de inicio. El modelo no contiene fecha de
 * fin ni horario. Esta capacidad no tiene RR propias según su
 * especificación.
 *
 * @security Todas las rutinas comprueban la identidad
 * administrativa antes de operar sobre evento. Los privilegios de
 * ejecución se establecen en la fase 04.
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

-- Qué hace: Registra un evento en un hito.
/**
 * @brief Registra un evento asociado a un hito patrimonial.
 *
 * @param p_nombre_estado Nombre del estado del hito (VARCHAR).
 * @param p_nombre_municipio Nombre del municipio del hito
 * (VARCHAR).
 * @param p_nombre_parroquia Nombre de la parroquia del hito
 * (VARCHAR).
 * @param p_nombre_hito Nombre del hito asociado al evento
 * (VARCHAR).
 * @param p_nombre_evento Nombre del evento que se registra
 * (VARCHAR).
 * @param p_fecha_inicio Fecha de inicio del evento (DATE).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Comprueba la identidad administrativa antes de escribir
 * en evento. Registra los cuatro componentes de la clave natural
 * del hito junto con el nombre y la fecha de inicio del evento.
 *
 * La clave primaria impide registrar el mismo nombre y fecha de
 * inicio para el mismo hito. Permite reutilizar el nombre en otra
 * fecha o en otro hito. La clave foránea exige que el hito exista.
 *
 * No registra fecha de finalización ni horario, de acuerdo con el
 * contrato de HU-24.1.
 *
 * @exception unique_violation (23505) Si la clave del evento ya
 * existe.
 *
 * @exception foreign_key_violation (23503) Si no existe el hito
 * referenciado.
 *
 * @security Valida la identidad mediante fn_administrador_actual;
 * SECURITY DEFINER con search_path fijo en rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-24.1
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_registrar_evento(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_nombre_evento VARCHAR, p_fecha_inicio DATE)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de registrar el evento.
    PERFORM fn_administrador_actual();

    -- Vincular el evento con el hito mediante su clave completa.
    INSERT INTO evento (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,nombre_evento,fecha_inicio) VALUES (p_nombre_estado,p_nombre_municipio,p_nombre_parroquia,p_nombre_hito,p_nombre_evento,p_fecha_inicio);
END $$;

-- Qué hace: Edita el nombre y la fecha de un evento.
/**
 * @brief Modifica el nombre y la fecha de inicio de un evento
 * existente.
 *
 * @param p_nombre_estado Nombre del estado del hito (VARCHAR).
 * @param p_nombre_municipio Nombre del municipio del hito
 * (VARCHAR).
 * @param p_nombre_parroquia Nombre de la parroquia del hito
 * (VARCHAR).
 * @param p_nombre_hito Nombre del hito asociado al evento
 * (VARCHAR).
 * @param p_nombre_evento Nombre actual del evento (VARCHAR).
 * @param p_fecha_inicio Fecha de inicio actual del evento (DATE).
 * @param p_nuevo_nombre_evento Nuevo nombre del evento (VARCHAR).
 * @param p_nueva_fecha_inicio Nueva fecha de inicio del evento
 * (DATE).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Identifica el evento mediante los cuatro componentes de
 * la clave del hito, su nombre anterior y su fecha de inicio
 * anterior.
 *
 * Actualiza únicamente nombre_evento y fecha_inicio. El evento
 * conserva el hito al que pertenece y no incorpora atributos de
 * finalización ni horario.
 *
 * La clave primaria impide que la modificación genere un evento
 * duplicado en el mismo hito. Si no encuentra el registro original,
 * comprueba FOUND y genera la excepción correspondiente.
 *
 * @exception P0002 (no_data_found): el evento no existe.
 *
 * @exception unique_violation (23505) Si la clave resultante
 * coincide con otro evento.
 *
 * @security Valida la identidad mediante fn_administrador_actual;
 * SECURITY DEFINER con search_path fijo en rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-24.3
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_evento(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_nombre_evento VARCHAR, p_fecha_inicio DATE, p_nuevo_nombre_evento VARCHAR, p_nueva_fecha_inicio DATE)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa.
    PERFORM fn_administrador_actual();

    -- Actualizar el evento localizado por su clave original.
    UPDATE evento SET nombre_evento=p_nuevo_nombre_evento, fecha_inicio=p_nueva_fecha_inicio WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia AND nombre_hito=p_nombre_hito AND nombre_evento=p_nombre_evento AND fecha_inicio=p_fecha_inicio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Borra un evento de un hito.
/**
 * @brief Elimina un evento asociado a un hito patrimonial.
 *
 * @param p_nombre_estado Nombre del estado del hito (VARCHAR).
 * @param p_nombre_municipio Nombre del municipio del hito
 * (VARCHAR).
 * @param p_nombre_parroquia Nombre de la parroquia del hito
 * (VARCHAR).
 * @param p_nombre_hito Nombre del hito asociado al evento
 * (VARCHAR).
 * @param p_nombre_evento Nombre del evento que se elimina
 * (VARCHAR).
 * @param p_fecha_inicio Fecha de inicio del evento que se elimina
 * (DATE).
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Localiza y elimina la fila de evento mediante su clave
 * natural completa. No elimina el hito patrimonial ni modifica los
 * demás eventos asociados.
 *
 * Comprueba FOUND después del DELETE. Si la clave no identifica
 * ningún evento, genera una excepción en lugar de informar una
 * eliminación exitosa.
 *
 * @exception P0002 (no_data_found): el evento no existe.
 *
 * @security Valida la identidad mediante fn_administrador_actual;
 * SECURITY DEFINER con search_path fijo en rutasvzla, pg_temp.
 *
 * @transaction Participa en la transacción del invocador.
 *
 * @hu HU-24.4
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_evento(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_nombre_evento VARCHAR, p_fecha_inicio DATE)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa.
    PERFORM fn_administrador_actual();

    -- Eliminar el evento sin eliminar el hito al que pertenece.
    DELETE FROM evento WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia AND nombre_hito=p_nombre_hito AND nombre_evento=p_nombre_evento AND fecha_inicio=p_fecha_inicio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Lista los eventos de un hito.
/**
 * @brief Consulta los eventos asociados a un hito patrimonial.
 *
 * @param p_nombre_estado Nombre del estado del hito (VARCHAR).
 * @param p_nombre_municipio Nombre del municipio del hito
 * (VARCHAR).
 * @param p_nombre_parroquia Nombre de la parroquia del hito
 * (VARCHAR).
 * @param p_nombre_hito Nombre del hito que se consulta (VARCHAR).
 *
 * @return SETOF evento; eventos ordenados por fecha de inicio y
 * nombre, o un conjunto vacío si no hay coincidencias.
 *
 * @pre La cuenta actual debe corresponder a un administrador
 * válido.
 *
 * @details Recupera la identidad administrativa y consulta evento
 * mediante los cuatro componentes de la clave natural del hito.
 *
 * Devuelve las filas completas de evento y las ordena por
 * fecha_inicio y nombre_evento. De esta forma, el resultado
 * representa el cronograma de eventos registrados para el hito.
 *
 * No filtra por la fecha actual ni distingue eventos pasados y
 * futuros. Si no hay coincidencias, devuelve un conjunto vacío sin
 * realizar una comprobación independiente de existencia del hito.
 *
 * @security Valida la identidad mediante fn_administrador_actual;
 * SECURITY DEFINER con search_path fijo en rutasvzla, pg_temp.
 *
 * @hu HU-24.2
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_eventos(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR) RETURNS SETOF evento
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Verificar la identidad administrativa antes de consultar.
    PERFORM fn_administrador_actual();

    -- Recuperar los eventos del hito en orden cronológico y por nombre.
    RETURN QUERY SELECT t.* FROM evento t WHERE t.nombre_estado=p_nombre_estado AND t.nombre_municipio=p_nombre_municipio AND t.nombre_parroquia=p_nombre_parroquia AND t.nombre_hito=p_nombre_hito ORDER BY t.fecha_inicio, t.nombre_evento;
END $$;