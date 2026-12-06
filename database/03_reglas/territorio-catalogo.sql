-- ============================================================
/**
 * @file database/03_reglas/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de territorio catalogo.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 * @spec SDD-TP-07
 */
-- ============================================================

-- ==========================================
-- 03_reglas/territorio-catalogo.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/territorio-catalogo/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Registrar estado.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @details Escrituras declaradas: INSERT INTO estado. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_registrar_estado(p_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO estado (nombre_estado) VALUES (p_nombre_estado);
END $$;


/**
 * @brief Modifica el nombre de un estado registrado.
 * @spec SDD-TP-07
 * @param p_anterior_nombre_estado Nombre actual del estado (VARCHAR).
 * @param p_nuevo_nombre_estado Nuevo nombre del estado (VARCHAR).
 * @details Escrituras declaradas: UPDATE estado. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @post Si tiene éxito, las FK ON UPDATE CASCADE propagan la modificación.
 * @exception unique_violation La nueva clave ya está registrada.
 * @exception no_data_found Registro inexistente.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_estado(p_anterior_nombre_estado VARCHAR, p_nuevo_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE estado SET nombre_estado=p_nuevo_nombre_estado WHERE nombre_estado=p_anterior_nombre_estado;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


/**
 * @brief Eliminar estado.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @details Orígenes consultados: estado. Escrituras declaradas: DELETE FROM estado. Delega
 * comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Registro inexistente.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_estado(p_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM estado WHERE nombre_estado=p_nombre_estado;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

/**
 * @brief Consultar estados.
 * @spec SDD-TP-07
 * @return SETOF estado. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: estado. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_estados() RETURNS SETOF estado
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM estado t ORDER BY t.nombre_estado;
END $$;


/**
 * @brief Registrar municipio.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @details Escrituras declaradas: INSERT INTO municipio. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_registrar_municipio(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO municipio (nombre_estado,nombre_municipio) VALUES (p_nombre_estado,p_nombre_municipio);
END $$;


/**
 * @brief Modificar municipio.
 * @spec SDD-TP-07
 * @param p_anterior_nombre_estado Nombre actual del estado (VARCHAR).
 * @param p_anterior_nombre_municipio anterior nombre municipio (VARCHAR).
 * @param p_nuevo_nombre_estado Nuevo nombre del estado (VARCHAR).
 * @param p_nuevo_nombre_municipio nuevo nombre municipio (VARCHAR).
 * @details Escrituras declaradas: UPDATE municipio. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Registro inexistente.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_municipio(p_anterior_nombre_estado VARCHAR, p_anterior_nombre_municipio VARCHAR, p_nuevo_nombre_estado VARCHAR, p_nuevo_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE municipio SET nombre_estado=p_nuevo_nombre_estado, nombre_municipio=p_nuevo_nombre_municipio WHERE nombre_estado=p_anterior_nombre_estado AND nombre_municipio=p_anterior_nombre_municipio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


/**
 * @brief Eliminar municipio.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @details Orígenes consultados: municipio. Escrituras declaradas: DELETE FROM municipio.
 * Delega comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Registro inexistente.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_municipio(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM municipio WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

/**
 * @brief Consultar municipios.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @return SETOF municipio. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: municipio. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_municipios(p_nombre_estado VARCHAR) RETURNS SETOF municipio
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM municipio t WHERE t.nombre_estado=p_nombre_estado ORDER BY t.nombre_estado, t.nombre_municipio;
END $$;


/**
 * @brief Registrar parroquia.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_parroquia nombre parroquia (VARCHAR).
 * @details Escrituras declaradas: INSERT INTO parroquia. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_registrar_parroquia(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO parroquia (nombre_estado,nombre_municipio,nombre_parroquia) VALUES (p_nombre_estado,p_nombre_municipio,p_nombre_parroquia);
END $$;


/**
 * @brief Modificar parroquia.
 * @spec SDD-TP-07
 * @param p_anterior_nombre_estado Nombre actual del estado (VARCHAR).
 * @param p_anterior_nombre_municipio anterior nombre municipio (VARCHAR).
 * @param p_anterior_nombre_parroquia anterior nombre parroquia (VARCHAR).
 * @param p_nuevo_nombre_estado Nuevo nombre del estado (VARCHAR).
 * @param p_nuevo_nombre_municipio nuevo nombre municipio (VARCHAR).
 * @param p_nuevo_nombre_parroquia nuevo nombre parroquia (VARCHAR).
 * @details Escrituras declaradas: UPDATE parroquia. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Registro inexistente.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_modificar_parroquia(p_anterior_nombre_estado VARCHAR, p_anterior_nombre_municipio VARCHAR, p_anterior_nombre_parroquia VARCHAR, p_nuevo_nombre_estado VARCHAR, p_nuevo_nombre_municipio VARCHAR, p_nuevo_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE parroquia SET nombre_estado=p_nuevo_nombre_estado, nombre_municipio=p_nuevo_nombre_municipio, nombre_parroquia=p_nuevo_nombre_parroquia WHERE nombre_estado=p_anterior_nombre_estado AND nombre_municipio=p_anterior_nombre_municipio AND nombre_parroquia=p_anterior_nombre_parroquia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


/**
 * @brief Eliminar parroquia.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @param p_nombre_parroquia nombre parroquia (VARCHAR).
 * @details Orígenes consultados: parroquia. Escrituras declaradas: DELETE FROM parroquia.
 * Delega comprobaciones o cálculos en fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @exception no_data_found Registro inexistente.
 * @see fn_administrador_actual
 */
CREATE PROCEDURE sp_eliminar_parroquia(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM parroquia WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

/**
 * @brief Consultar parroquias.
 * @spec SDD-TP-07
 * @param p_nombre_estado nombre estado (VARCHAR).
 * @param p_nombre_municipio nombre municipio (VARCHAR).
 * @return SETOF parroquia. Resultado según los parámetros de la rutina.
 * @details Orígenes consultados: parroquia. Delega comprobaciones o cálculos en
 * fn_administrador_actual.
 * @security Ejecuta con privilegios del propietario. Comprueba o resuelve identidad mediante
 * fn_administrador_actual. Fija search_path a rutasvzla, pg_temp.
 * @see fn_administrador_actual
 */
CREATE FUNCTION fn_consultar_parroquias(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR) RETURNS SETOF parroquia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM parroquia t WHERE t.nombre_estado=p_nombre_estado AND t.nombre_municipio=p_nombre_municipio ORDER BY t.nombre_estado, t.nombre_municipio, t.nombre_parroquia;
END $$;
