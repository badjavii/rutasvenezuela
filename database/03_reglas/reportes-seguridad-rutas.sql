-- ============================================================
/**
 * @file database/03_reglas/reportes-seguridad-rutas.sql
 * @author Javier Otero
 * @brief Calcula el semáforo de seguridad de rutas y el detalle de
 * incidencias activas vigentes.
 * @spec SDD-TP-09
 *
 * @functions
 * 1. fn_seguridad_ruta
 *
 * @pre Las relaciones y restricciones de las fases 01 y 02 deben existir. Las
 * rutinas auxiliares de otras capacidades deben estar disponibles cuando se
 * invoquen.
 *
 * @note Implementa VA-4. La propuesta de clasificación sin valoraciones está
 * pendiente de ratificación según la documentación original. No realiza
 * escrituras.
 *
 * @security La rutina resuelve la identidad del visitante y comprueba la
 * visibilidad mediante la sobrecarga booleana de fn_ruta_visible de cuatro
 * argumentos, definida en patrimonio-hitos.sql.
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
SET search_path TO rutasvzla, pg_catalog;

-- Qué hace: Calcula el semáforo de seguridad de una ruta con sus incidencias vigentes (VA-4).
/**
 * @brief Calcula el semáforo de seguridad y las incidencias vigentes de una
 * ruta.
 *
 * @param p_estado Estado de la ruta solicitada (VARCHAR).
 *
 * @param p_municipio Municipio de la ruta solicitada (VARCHAR).
 *
 * @param p_ruta Nombre de la ruta turística (VARCHAR).
 *
 * @return JSONB con nivel, promedio_seguridad, cantidad_valoraciones,
 * sin_valoraciones e incidencias_activas. Cada incidencia incluye
 * numero_reporte, nivel_severidad, narrativa_evento y fecha_hora_deteccion.
 * Sin valoraciones la media es NULL; sin incidencias el arreglo es [].
 *
 * @details Resuelve al visitante y ejecuta la comprobación de visibilidad
 * presente en el cuerpo. A continuación calcula avg(indice_seguridad) y
 * count(*) de las evaluaciones de la ruta mediante evalua_ruta.
 *
 * Selecciona incidencias cuyo estado efectivo, obtenido mediante
 * fn_estado_incidencia_vigente(), sea activa. Tres predicados EXISTS
 * comprueban si afectan un hito, el tramo de un hito o el tramo de una parada
 * de la ruta. Al partir de incidencia y combinar los predicados con OR, una
 * incidencia coincidente por varias vías se contabiliza una sola vez. Cuenta
 * las activas y las críticas y agrega su detalle en JSONB ordenado por
 * numero_reporte.
 *
 * Clasifica el nivel como rojo si el promedio es inferior a 3 o existe una
 * crítica; como verde si el promedio es al menos 4 o no hay valoraciones, y
 * además no existen activas; en cualquier otro caso devuelve amarillo.
 *
 * @security Ejecuta con los privilegios del propietario mediante SECURITY
 * DEFINER y fija search_path a rutasvzla, pg_temp. La autorización funcional
 * depende de la comprobación de identidad y alcance descrita anteriormente y
 * de los permisos de fase 04.
 *
 * @note Implementa VA-4. El criterio para rutas sin valoraciones es una
 * propuesta pendiente de ratificación según la documentación original.
 *
 * @exception no_data_found (P0002) Si se alcanza el rechazo de ruta no
 * disponible.
 *
 * @note Se invoca la sobrecarga de cuatro argumentos de fn_ruta_visible,
 * definida en patrimonio-hitos.sql y con retorno BOOLEAN. Es distinta de
 * la sobrecarga de seis argumentos de rutas-gestion.sql, que retorna VARCHAR.
 *
 * @see fn_visitante_actual
 * @see fn_ruta_visible
 * @see fn_estado_incidencia_vigente
 */
CREATE FUNCTION fn_seguridad_ruta(p_estado VARCHAR,p_municipio VARCHAR,p_ruta VARCHAR) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_visitante VARCHAR:=fn_visitante_actual();
    v_promedio NUMERIC;
    v_cantidad BIGINT;
    v_activas BIGINT;
    v_criticas BIGINT;
    v_detalle JSONB;
BEGIN
    IF NOT fn_ruta_visible(p_estado,p_municipio,p_ruta,v_visitante) THEN
        RAISE EXCEPTION 'Ruta no disponible' USING ERRCODE='no_data_found';
    END IF;
    -- Valoraciones de la ruta: promedio del índice de seguridad y cantidad.
    SELECT avg(e.indice_seguridad),count(*) INTO v_promedio,v_cantidad
    FROM evaluacion_experiencia e JOIN evalua_ruta r USING(codigo_resena)
    WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_ruta)=(p_estado,p_municipio,p_ruta);
    -- Incidencias vigentes activas que afectan un hito de la ruta, el tramo de uno de
    -- sus hitos (se_ubica_en) o el tramo de una de sus paradas (esta_en).
    SELECT count(*),count(*) FILTER(WHERE i.nivel_severidad='crítico'),
        coalesce(jsonb_agg(jsonb_build_object('numero_reporte',i.numero_reporte,'nivel_severidad',i.nivel_severidad,
            'narrativa_evento',i.narrativa_evento,'fecha_hora_deteccion',i.fecha_hora_deteccion)
            ORDER BY i.numero_reporte),'[]'::jsonb)
    INTO v_activas,v_criticas,v_detalle
    FROM incidencia i
    WHERE fn_estado_incidencia_vigente(i.numero_reporte,i.estado_operativo,i.fecha_estimada_resolucion)='activa'
    AND (EXISTS (SELECT 1 FROM afecta_hito a JOIN conforma c
            ON (a.nombre_estado,a.nombre_municipio,a.nombre_parroquia,a.nombre_hito)=(c.estado_hito,c.municipio_hito,c.parroquia_hito,c.nombre_hito)
            WHERE a.numero_reporte=i.numero_reporte
              AND (c.estado_ruta,c.municipio_ruta,c.nombre_ruta)=(p_estado,p_municipio,p_ruta))
      OR EXISTS (SELECT 1 FROM afecta_tramo a
            JOIN se_ubica_en s ON (s.estado_tramo,s.municipio_tramo,s.nombre_via,s.numero_tramo)
                                 =(a.nombre_estado,a.nombre_municipio,a.nombre_via,a.numero_tramo)
            JOIN conforma c USING(estado_hito,municipio_hito,parroquia_hito,nombre_hito)
            WHERE a.numero_reporte=i.numero_reporte
              AND (c.estado_ruta,c.municipio_ruta,c.nombre_ruta)=(p_estado,p_municipio,p_ruta))
      OR EXISTS (SELECT 1 FROM afecta_tramo a
            JOIN esta_en e USING(nombre_estado,nombre_municipio,nombre_via,numero_tramo)
            JOIN usa u USING(codigo_terminal)
            WHERE a.numero_reporte=i.numero_reporte
              AND (u.nombre_estado,u.nombre_municipio,u.nombre_ruta)=(p_estado,p_municipio,p_ruta)));
    RETURN jsonb_build_object('nivel',CASE WHEN v_promedio<3 OR v_criticas>0 THEN 'rojo'
        WHEN (v_promedio>=4 OR v_cantidad=0) AND v_activas=0 THEN 'verde' ELSE 'amarillo' END,
        'promedio_seguridad',v_promedio,'cantidad_valoraciones',v_cantidad,'sin_valoraciones',v_cantidad=0,
        'incidencias_activas',v_detalle);
END;
$$;