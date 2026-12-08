-- ============================================================
/**
 * @file database/03_reglas/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Gestiona el catálogo jerárquico de estados, municipios y parroquias.
 * @spec SDD-TP-07
 *
 * @functions
 * 1. fn_consultar_estados
 * 2. fn_consultar_municipios
 * 3. fn_consultar_parroquias
 *
 * @procedures
 * 1. sp_registrar_estado
 * 2. sp_modificar_estado
 * 3. sp_eliminar_estado
 * 4. sp_registrar_municipio
 * 5. sp_modificar_municipio
 * 6. sp_eliminar_municipio
 * 7. sp_registrar_parroquia
 * 8. sp_modificar_parroquia
 * 9. sp_eliminar_parroquia
 *
 * @pre Las relaciones y restricciones de las fases 01 y 02 deben existir. Las
 * rutinas auxiliares de otras capacidades deben estar disponibles cuando se
 * invoquen.
 *
 * @note Las operaciones conservan la clave natural de cada nivel territorial
 * y delegan integridad y acciones referenciales a las restricciones de las
 * fases 01 y 02.
 *
 * @security Todas las rutinas resuelven la identidad del administrador antes
 * de consultar o modificar el catálogo.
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

-- Qué hace: Registra un estado.
/**
 * @brief Registra un estado en el catálogo territorial.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @details Valida al administrador e inserta la clave nominal del estado en
 * estado. Las restricciones declarativas del gestor controlan duplicidad y
 * validez de los valores.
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
 */
CREATE PROCEDURE sp_registrar_estado(p_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO estado (nombre_estado) VALUES (p_nombre_estado);
END $$;

-- Qué hace: Cambia el nombre de un estado; ON UPDATE CASCADE lo propaga.
/**
 * @brief Modifica la clave natural de un estado.
 *
 * @param p_anterior_nombre_estado Nombre anterior del estado (VARCHAR).
 *
 * @param p_nuevo_nombre_estado Nuevo nombre del estado (VARCHAR).
 *
 * @details Valida al administrador y localiza la fila mediante la clave
 * anterior (estado). Actualiza todos los componentes con los valores nuevos;
 * las referencias que declaran ON UPDATE CASCADE propagan el cambio a las
 * relaciones dependientes. Si UPDATE no afecta filas, informa inexistencia.
 * Las PK y FK controlan colisiones de clave y referencias de destino.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found (P0002) Si no existe la clave anterior.
 *
 * @exception unique_violation (23505) Si la nueva clave entra en conflicto
 * con una clave existente.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_estado(p_anterior_nombre_estado VARCHAR, p_nuevo_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE estado SET nombre_estado=p_nuevo_nombre_estado WHERE nombre_estado=p_anterior_nombre_estado;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Borra un estado si no tiene municipios.
/**
 * @brief Elimina un estado identificado por su clave natural.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @details Valida al administrador y ejecuta DELETE sobre estado usando
 * estado. Si no se elimina ninguna fila, informa inexistencia. Las acciones
 * referenciales de las FK determinan si la eliminación es permitida,
 * rechazada o propagada; la rutina no elimina manualmente otras entidades.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found (P0002) Si no existe la fila solicitada.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_estado(p_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM estado WHERE nombre_estado=p_nombre_estado;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Lista los estados.
/**
 * @brief Consulta el catálogo de estados.
 *
 * @return SETOF estado. Filas del catálogo territorial que satisfacen el
 * filtro.
 *
 * @details Valida al administrador y proyecta las filas completas de estado.
 * Ordena mediante los atributos de su clave natural. Si no hay coincidencias,
 * devuelve un conjunto vacío.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_estados() RETURNS SETOF estado
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM estado t ORDER BY t.nombre_estado;
END $$;

-- Qué hace: Registra un municipio en un estado.
/**
 * @brief Registra un municipio en el catálogo territorial.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @param p_nombre_municipio Nombre del municipio (VARCHAR).
 *
 * @details Valida al administrador e inserta la clave compuesta por estado y
 * municipio en municipio. La relación padre se valida mediante la clave
 * foránea de la fase 02. Las restricciones declarativas del gestor controlan
 * duplicidad y validez de los valores.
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
 */
CREATE PROCEDURE sp_registrar_municipio(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO municipio (nombre_estado,nombre_municipio) VALUES (p_nombre_estado,p_nombre_municipio);
END $$;

-- Qué hace: Cambia el nombre de un municipio; ON UPDATE CASCADE lo propaga.
/**
 * @brief Modifica la clave natural de un municipio.
 *
 * @param p_anterior_nombre_estado Nombre anterior del estado (VARCHAR).
 *
 * @param p_anterior_nombre_municipio Nombre anterior del municipio (VARCHAR).
 *
 * @param p_nuevo_nombre_estado Nuevo nombre del estado (VARCHAR).
 *
 * @param p_nuevo_nombre_municipio Nuevo nombre del municipio (VARCHAR).
 *
 * @details Valida al administrador y localiza la fila mediante la clave
 * anterior (estado y municipio). Actualiza todos los componentes con los
 * valores nuevos; las referencias que declaran ON UPDATE CASCADE propagan el
 * cambio a las relaciones dependientes. Si UPDATE no afecta filas, informa
 * inexistencia. Las PK y FK controlan colisiones de clave y referencias de
 * destino.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found (P0002) Si no existe la clave anterior.
 *
 * @exception unique_violation (23505) Si la nueva clave entra en conflicto
 * con una clave existente.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_municipio(p_anterior_nombre_estado VARCHAR, p_anterior_nombre_municipio VARCHAR, p_nuevo_nombre_estado VARCHAR, p_nuevo_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE municipio SET nombre_estado=p_nuevo_nombre_estado, nombre_municipio=p_nuevo_nombre_municipio WHERE nombre_estado=p_anterior_nombre_estado AND nombre_municipio=p_anterior_nombre_municipio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Borra un municipio si nada depende de él.
/**
 * @brief Elimina un municipio identificado por su clave natural.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @param p_nombre_municipio Nombre del municipio (VARCHAR).
 *
 * @details Valida al administrador y ejecuta DELETE sobre municipio usando
 * estado y municipio. Si no se elimina ninguna fila, informa inexistencia.
 * Las acciones referenciales de las FK determinan si la eliminación es
 * permitida, rechazada o propagada; la rutina no elimina manualmente otras
 * entidades.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found (P0002) Si no existe la fila solicitada.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_municipio(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM municipio WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Lista los municipios de un estado.
/**
 * @brief Consulta el catálogo de municipios del territorio indicado.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @return SETOF municipio. Filas del catálogo territorial que satisfacen el
 * filtro.
 *
 * @details Valida al administrador y proyecta las filas completas de
 * municipio filtradas por estado. Ordena mediante los atributos de su clave
 * natural. Si no hay coincidencias, devuelve un conjunto vacío.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_municipios(p_nombre_estado VARCHAR) RETURNS SETOF municipio
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM municipio t WHERE t.nombre_estado=p_nombre_estado ORDER BY t.nombre_estado, t.nombre_municipio;
END $$;

-- Qué hace: Registra una parroquia en un municipio.
/**
 * @brief Registra una parroquia en el catálogo territorial.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @param p_nombre_municipio Nombre del municipio (VARCHAR).
 *
 * @param p_nombre_parroquia Nombre de la parroquia (VARCHAR).
 *
 * @details Valida al administrador e inserta la clave compuesta por estado y
 * municipio y parroquia en parroquia. La relación padre se valida mediante la
 * clave foránea de la fase 02. Las restricciones declarativas del gestor
 * controlan duplicidad y validez de los valores.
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
 */
CREATE PROCEDURE sp_registrar_parroquia(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO parroquia (nombre_estado,nombre_municipio,nombre_parroquia) VALUES (p_nombre_estado,p_nombre_municipio,p_nombre_parroquia);
END $$;

-- Qué hace: Cambia el nombre de una parroquia; ON UPDATE CASCADE lo propaga.
/**
 * @brief Modifica la clave natural de una parroquia.
 *
 * @param p_anterior_nombre_estado Nombre anterior del estado (VARCHAR).
 *
 * @param p_anterior_nombre_municipio Nombre anterior del municipio (VARCHAR).
 *
 * @param p_anterior_nombre_parroquia Nombre anterior de la parroquia
 * (VARCHAR).
 *
 * @param p_nuevo_nombre_estado Nuevo nombre del estado (VARCHAR).
 *
 * @param p_nuevo_nombre_municipio Nuevo nombre del municipio (VARCHAR).
 *
 * @param p_nuevo_nombre_parroquia Nuevo nombre de la parroquia (VARCHAR).
 *
 * @details Valida al administrador y localiza la fila mediante la clave
 * anterior (estado y municipio y parroquia). Actualiza todos los componentes
 * con los valores nuevos; las referencias que declaran ON UPDATE CASCADE
 * propagan el cambio a las relaciones dependientes. Si UPDATE no afecta
 * filas, informa inexistencia. Las PK y FK controlan colisiones de clave y
 * referencias de destino.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found (P0002) Si no existe la clave anterior.
 *
 * @exception unique_violation (23505) Si la nueva clave entra en conflicto
 * con una clave existente.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_parroquia(p_anterior_nombre_estado VARCHAR, p_anterior_nombre_municipio VARCHAR, p_anterior_nombre_parroquia VARCHAR, p_nuevo_nombre_estado VARCHAR, p_nuevo_nombre_municipio VARCHAR, p_nuevo_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE parroquia SET nombre_estado=p_nuevo_nombre_estado, nombre_municipio=p_nuevo_nombre_municipio, nombre_parroquia=p_nuevo_nombre_parroquia WHERE nombre_estado=p_anterior_nombre_estado AND nombre_municipio=p_anterior_nombre_municipio AND nombre_parroquia=p_anterior_nombre_parroquia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Borra una parroquia si no tiene hitos.
/**
 * @brief Elimina una parroquia identificado por su clave natural.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @param p_nombre_municipio Nombre del municipio (VARCHAR).
 *
 * @param p_nombre_parroquia Nombre de la parroquia (VARCHAR).
 *
 * @details Valida al administrador y ejecuta DELETE sobre parroquia usando
 * estado y municipio y parroquia. Si no se elimina ninguna fila, informa
 * inexistencia. Las acciones referenciales de las FK determinan si la
 * eliminación es permitida, rechazada o propagada; la rutina no elimina
 * manualmente otras entidades.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @transaction Participa en la transacción del invocador; no realiza COMMIT
 * ni ROLLBACK propios.
 *
 * @exception no_data_found (P0002) Si no existe la fila solicitada.
 *
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_parroquia(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM parroquia WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

-- Qué hace: Lista las parroquias de un municipio.
/**
 * @brief Consulta el catálogo de parroquias del territorio indicado.
 *
 * @param p_nombre_estado Nombre del estado (VARCHAR).
 *
 * @param p_nombre_municipio Nombre del municipio (VARCHAR).
 *
 * @return SETOF parroquia. Filas del catálogo territorial que satisfacen el
 * filtro.
 *
 * @details Valida al administrador y proyecta las filas completas de
 * parroquia filtradas por estado y municipio. Ordena mediante los atributos
 * de su clave natural. Si no hay coincidencias, devuelve un conjunto vacío.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_parroquias(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR) RETURNS SETOF parroquia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM parroquia t WHERE t.nombre_estado=p_nombre_estado AND t.nombre_municipio=p_nombre_municipio ORDER BY t.nombre_estado, t.nombre_municipio, t.nombre_parroquia;
END $$;