-- ============================================================
/**
 * @file database/03_reglas/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Reglas y operaciones de patrimonio eventos.
 * @note Las restricciones del gestor conservan la autoridad sobre el resultado.
 */
-- ============================================================

-- ==========================================
-- 03_reglas/patrimonio-eventos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Spec: specs/territory-heritage/patrimonio-eventos/spec.md
-- Triggers, funciones y procedimientos en PL/pgSQL de esta capacidad.
-- Cada objeto que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

CREATE PROCEDURE sp_registrar_evento(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_nombre_evento VARCHAR, p_fecha_inicio DATE)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    INSERT INTO evento (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,nombre_evento,fecha_inicio) VALUES (p_nombre_estado,p_nombre_municipio,p_nombre_parroquia,p_nombre_hito,p_nombre_evento,p_fecha_inicio);
END $$;


CREATE PROCEDURE sp_modificar_evento(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_nombre_evento VARCHAR, p_fecha_inicio DATE, p_nuevo_nombre_evento VARCHAR, p_nueva_fecha_inicio DATE)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    UPDATE evento SET nombre_evento=p_nuevo_nombre_evento, fecha_inicio=p_nueva_fecha_inicio WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia AND nombre_hito=p_nombre_hito AND nombre_evento=p_nombre_evento AND fecha_inicio=p_fecha_inicio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;


CREATE PROCEDURE sp_eliminar_evento(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR, p_nombre_evento VARCHAR, p_fecha_inicio DATE)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    DELETE FROM evento WHERE nombre_estado=p_nombre_estado AND nombre_municipio=p_nombre_municipio AND nombre_parroquia=p_nombre_parroquia AND nombre_hito=p_nombre_hito AND nombre_evento=p_nombre_evento AND fecha_inicio=p_fecha_inicio;
    IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='no_data_found'; END IF;
END $$;

CREATE FUNCTION fn_consultar_eventos(p_nombre_estado VARCHAR, p_nombre_municipio VARCHAR, p_nombre_parroquia VARCHAR, p_nombre_hito VARCHAR) RETURNS SETOF evento
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    PERFORM fn_administrador_actual();
    RETURN QUERY SELECT t.* FROM evento t WHERE t.nombre_estado=p_nombre_estado AND t.nombre_municipio=p_nombre_municipio AND t.nombre_parroquia=p_nombre_parroquia AND t.nombre_hito=p_nombre_hito ORDER BY t.fecha_inicio, t.nombre_evento;
END $$;
