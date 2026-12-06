/**
 * @file database/03_reglas/reportes-promociones.sql
 * @author Valeria Loreto
 * @brief Agrega los estados y montos de las credenciales por edición y propietario.
 * @spec SDD-AC-06
 */
-- RP-2: desempeño por edición de las experiencias del promotor o guía de la sesión.
/**
 * @brief Agrega indicadores de credenciales por edición de experiencia (RP-2).
 * @spec SDD-AC-06
 * @return TABLE ( titulo varchar, fecha_activacion date, cupo_maximo integer, dias_restantes
 * integer, emitidas bigint, canjeadas bigint, canceladas bigint, vencidas bigint,
 * cupos_canjeados bigint, monto_abonado numeric ). Resultado según los parámetros de la
 * rutina.
 * @details Orígenes consultados: fn_actor_experiencias, experiencia_turistica, promueve,
 * dirige, ampara, credencial_digital. Delega comprobaciones o cálculos en
 * fn_actor_experiencias, fn_estado_credencial.
 * @security Ejecuta con privilegios del propietario. Fija search_path a rutasvzla, pg_temp.
 * @see fn_actor_experiencias
 * @see fn_estado_credencial
 */
CREATE FUNCTION rutasvzla.fn_desempeno_experiencias()
RETURNS TABLE (
    titulo varchar, fecha_activacion date, cupo_maximo integer, dias_restantes integer,
    emitidas bigint, canjeadas bigint, canceladas bigint, vencidas bigint,
    cupos_canjeados bigint, monto_abonado numeric
)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE actor record;
BEGIN
    SELECT * INTO actor FROM fn_actor_experiencias();
    RETURN QUERY
        SELECT e.titulo, e.fecha_activacion, e.cupo_maximo,
               greatest(0, e.fecha_vencimiento - (statement_timestamp() AT TIME ZONE 'America/Caracas')::date),
               count(*) FILTER (WHERE fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada)='emitido'),
               count(*) FILTER (WHERE fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada)='canjeado'),
               count(*) FILTER (WHERE fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada)='cancelado'),
               count(*) FILTER (WHERE fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada)='vencido'),
               coalesce(sum(c.cantidad_beneficiarios) FILTER (WHERE fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada)='canjeado'),0),
               coalesce(sum(c.monto_abonado) FILTER (WHERE fn_estado_credencial(c.estado_credencial,c.fecha_hora_programada)<>'cancelado'),0)
        FROM experiencia_turistica e
        JOIN promueve p ON (p.titulo,p.fecha_activacion)=(e.titulo,e.fecha_activacion)
        JOIN dirige d ON (d.titulo,d.fecha_activacion)=(e.titulo,e.fecha_activacion)
        LEFT JOIN ampara a ON (a.titulo,a.fecha_activacion)=(e.titulo,e.fecha_activacion)
        LEFT JOIN credencial_digital c ON c.codigo_credencial=a.codigo_credencial
        WHERE p.rif_juridico=actor.rif OR (d.rtn,d.codigo_licencia)=(actor.rtn,actor.licencia)
        GROUP BY e.titulo,e.fecha_activacion;
END;
$$;
