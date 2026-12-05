-- ============================================================
/**
 * @file database/03_reglas/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de territorio catalogo.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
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

CREATE PROCEDURE sp_registrar_estado(p_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO estado (nombre_estado) VALUES (p_nombre_estado);
END $$;


CREATE PROCEDURE sp_modificar_estado(p_anterior_nombre_estado VARCHAR, p_nuevo_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE estado SET nombre_estado=p_nuevo_nombre_estado WHERE nombre_estado=p_anterior_nombre_estado;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


CREATE PROCEDURE sp_eliminar_estado(p_nombre_estado VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM estado WHERE nombre_estado=p_nombre_estado;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

CREATE FUNCTION fn_consultar_estados() RETURNS SETOF estado
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM estado t ORDER BY t.nombre_estado;
END $$;


CREATE PROCEDURE sp_registrar_municipio(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO municipio (nombre_estado,nombre_municipio) VALUES (p_nombre_estado,p_nombre_municipio);
END $$;


CREATE PROCEDURE sp_modificar_municipio(p_anterior_nombre_estado VARCHAR, p_anterior_nombre_municipio VARCHAR, p_nuevo_nombre_estado VARCHAR, p_nuevo_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE municipio SET nombre_estado=p_nuevo_nombre_estado, nombre_municipio=p_nuevo_nombre_municipio WHERE nombre_estado=p_anterior_nombre_estado AND nombre_municipio=p_anterior_nombre_municipio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


CREATE PROCEDURE sp_eliminar_municipio(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM municipio WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

CREATE FUNCTION fn_consultar_municipios(p_nombre_estado VARCHAR) RETURNS SETOF municipio
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM municipio t WHERE t.nombre_estado=p_nombre_estado ORDER BY t.nombre_estado, t.nombre_municipio;
END $$;


CREATE PROCEDURE sp_registrar_parroquia(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO parroquia (nombre_estado,nombre_municipio,nombre_parroquia) VALUES (p_nombre_estado,p_nombre_municipio,p_nombre_parroquia);
END $$;


CREATE PROCEDURE sp_modificar_parroquia(p_anterior_nombre_estado VARCHAR, p_anterior_nombre_municipio VARCHAR, p_anterior_nombre_parroquia VARCHAR, p_nuevo_nombre_estado VARCHAR, p_nuevo_nombre_municipio VARCHAR, p_nuevo_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE parroquia SET nombre_estado=p_nuevo_nombre_estado, nombre_municipio=p_nuevo_nombre_municipio, nombre_parroquia=p_nuevo_nombre_parroquia WHERE nombre_estado=p_anterior_nombre_estado AND nombre_municipio=p_anterior_nombre_municipio AND nombre_parroquia=p_anterior_nombre_parroquia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


CREATE PROCEDURE sp_eliminar_parroquia(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM parroquia WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

CREATE FUNCTION fn_consultar_parroquias(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR) RETURNS SETOF parroquia
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM parroquia t WHERE t.nombre_estado=p_nombre_estado AND t.nombre_municipio=p_nombre_municipio ORDER BY t.nombre_estado, t.nombre_municipio, t.nombre_parroquia;
END $$;
