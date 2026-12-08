-- ============================================================
/**
 * @file database/03_reglas/evaluaciones-consulta.sql
 * @brief Implementa la consulta de las valoraciones publicadas sobre
 * rutas turísticas visibles para el visitante.
 * @spec SDD-AC-05
 *
 * @functions
 * 1. fn_valoraciones_ruta
 *
 * @pre Las relaciones de evaluaciones, recorridos, visitantes y rutas
 * turísticas deben existir, junto con las funciones de identidad
 * y visibilidad de rutas.
 *
 * @note Implementa HU-06. Utiliza el mismo criterio de visibilidad
 * de rutas empleado por las consultas de V04.
 *
 * @security La identidad del visitante se obtiene del contexto
 * transaccional. Los privilegios de ejecución se establecen en
 * la fase 04.
 */
-- ============================================================

-- Qué hace: Devuelve las evaluaciones publicadas de una ruta que el visitante puede ver.
/**
 * @brief Consulta las evaluaciones publicadas sobre una ruta turística
 * que el visitante actual está autorizado a visualizar.
 *
 * @param p_estado Estado al que pertenece el municipio de origen
 * de la ruta (varchar).
 * @param p_municipio Municipio de origen de la ruta (varchar).
 * @param p_ruta Nombre de la ruta turística (varchar).
 *
 * @return TABLE con los siguientes atributos:
 *
 * - codigo_resena: Identificador de la evaluación publicada.
 * - autor: Nombre completo del visitante que realizó la evaluación.
 * - calificacion: Puntuación asignada a la experiencia turística.
 * - indice_seguridad: Puntuación de seguridad percibida.
 * - fecha_emision: Fecha de publicación de la evaluación.
 * - opinion_textual: Opinión registrada por el visitante.
 * - recorrido_verificado: Indica si el recorrido de respaldo fue
 *   completado.
 *
 * Si la ruta es visible y no posee evaluaciones, devuelve un
 * conjunto vacío.
 *
 * @pre La cuenta actual debe corresponder a un visitante válido.
 * @pre La ruta debe ser fija, dinámica pública o pertenecer al
 * visitante actual.
 *
 * @details Comprueba la identidad del visitante y la visibilidad
 * de la ruta antes de consultar sus evaluaciones.
 *
 * Recupera las reseñas mediante evalua_ruta y evaluacion_experiencia.
 * Posteriormente utiliza respaldada_por y realiza para identificar
 * al visitante que efectuó el recorrido de respaldo.
 *
 * Construye el nombre del autor mediante concat_ws(), concatenando
 * sus nombres y apellidos.
 *
 * La comprobación de visibilidad se ejecuta incluso cuando la ruta
 * no posee evaluaciones, evitando que la ausencia de reseñas
 * sustituya la validación de acceso.
 *
 * @exception insufficient_privilege (42501) Si la cuenta actual
 * no corresponde a un visitante válido.
 *
 * @exception no_data_found (P0002) Si la ruta indicada no existe
 * o no es visible para el visitante actual.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La autorización se comprueba mediante fn_ruta_visible() y
 * fn_visitante_actual(). No se devuelven los documentos de identidad,
 * cuentas lógicas ni datos de autenticación de los autores.
 *
 * @see fn_ruta_visible
 * @see fn_visitante_actual
 */
CREATE FUNCTION rutasvzla.fn_valoraciones_ruta(p_estado varchar,p_municipio varchar,p_ruta varchar)
RETURNS TABLE (codigo_resena varchar,autor text,calificacion integer,indice_seguridad integer,
    fecha_emision date,opinion_textual text,recorrido_verificado boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    -- Comprueba la visibilidad antes de recuperar las evaluaciones.
    PERFORM fn_ruta_visible(p_estado,p_municipio,p_ruta,fn_visitante_actual(),NULL,NULL);
    RETURN QUERY
        SELECT e.codigo_resena,concat_ws(' ',v.nombres,v.apellidos),e.calificacion,e.indice_seguridad,
            e.fecha_emision,e.opinion_textual,e.recorrido_verificado
        FROM evalua_ruta objetivo
        JOIN evaluacion_experiencia e ON e.codigo_resena=objetivo.codigo_resena
        JOIN respaldada_por b ON b.codigo_resena=e.codigo_resena
        JOIN realiza a ON a.id_recorrido=b.id_recorrido
        JOIN visitante v ON v.cedula_pasaporte=a.cedula_pasaporte
        WHERE (objetivo.nombre_estado,objetivo.nombre_municipio,objetivo.nombre_ruta)=(p_estado,p_municipio,p_ruta);
END;
$$;