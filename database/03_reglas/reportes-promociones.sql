-- ============================================================
/**
 * @file database/03_reglas/reportes-promociones.sql
 *
 * @author Valeria Loreto
 *
 * @brief Implementa los indicadores de desempeño de las experiencias
 * turísticas por edición y actor responsable (RP-2).
 *
 * @spec SDD-AC-06
 *
 * @functions
 * 1. fn_desempeno_experiencias
 *
 * @pre Deben existir las relaciones de experiencias, promotores, guías
 * y credenciales, y las funciones de identidad y estado de credencial
 * deben estar disponibles al ejecutar el reporte.
 *
 * @note Capacidad de lectura. Agrupa por título y fecha de activación;
 * utiliza el estado efectivo de las credenciales para los conteos y
 * sumas, y conserva las ediciones sin credenciales mediante LEFT JOIN.
 * No modifica estados ni montos registrados.
 *
 * @security La identidad del promotor o guía se obtiene mediante
 * fn_actor_experiencias(). La consulta restringe las ediciones por
 * pertenencia y la fase 04 concede EXECUTE a rol_comercio y rol_guia.
 */
-- ============================================================

-- Qué hace: Reporte RP-2: ventas, canjes y cancelaciones de credenciales por experiencia del comercio o guía.
/**
 * @brief Calcula el desempeño de las credenciales digitales de cada
 * edición de experiencia del comercio promotor o guía autenticado
 * (RP-2).
 *
 * @return TABLE con los siguientes atributos:
 * - titulo: Título de la experiencia (varchar).
 * - fecha_activacion: Fecha que identifica la edición junto con el
 * título (date).
 * - cupo_maximo: Capacidad máxima registrada por grupo (integer).
 * - dias_restantes: Días calendario hasta el vencimiento, con mínimo de
 * cero (integer).
 * - emitidas: Credenciales cuyo estado efectivo es emitido (bigint).
 * - canjeadas: Credenciales cuyo estado efectivo es canjeado (bigint).
 * - canceladas: Credenciales cuyo estado efectivo es cancelado
 * (bigint).
 * - vencidas: Credenciales cuyo estado efectivo es vencido (bigint).
 * - cupos_canjeados: Suma de beneficiarios de las credenciales
 * canjeadas (bigint).
 * - monto_abonado: Suma de los montos abonados de las credenciales cuyo
 * estado efectivo es diferente de cancelado (numeric).
 *
 * @pre La cuenta actual debe corresponder a un comercio o guía.
 *
 * @details Resuelve la identidad mediante fn_actor_experiencias(). Une
 * experiencia_turistica con promueve y dirige por la clave de la
 * edición. Restringe las filas al RIF del promotor o a la combinación
 * RTN y licencia del guía autenticado.
 *
 * Recupera las credenciales mediante LEFT JOIN con ampara y
 * credencial_digital. Esto conserva las ediciones que todavía no tienen
 * credenciales. GROUP BY agrupa por titulo y fecha_activacion para
 * generar una fila por edición, sin combinar ediciones del mismo
 * título.
 *
 * Calcula los días restantes restando a fecha_vencimiento la fecha
 * local de Venezuela obtenida mediante statement_timestamp() AT TIME
 * ZONE 'America/Caracas'. GREATEST limita los valores negativos a cero.
 * El día de vencimiento se representa con cero días restantes.
 *
 * Utiliza fn_estado_credencial() para evaluar el estado efectivo de
 * cada credencial según su estado almacenado y su fecha programada.
 * COUNT(*) FILTER contabiliza separadamente las cuatro categorías de
 * estado. Los cupos canjeados se obtienen mediante SUM de
 * cantidad_beneficiarios únicamente para credenciales canjeadas; no
 * equivalen a la cantidad de credenciales.
 *
 * SUM de monto_abonado excluye las credenciales cuyo estado efectivo es
 * cancelado. COALESCE convierte las sumas nulas en cero. El indicador
 * económico no distingue otras categorías de credenciales ni representa
 * por sí solo una utilidad neta.
 *
 * @note Implementa RP-2. No establece un ORDER BY en el resultado. El
 * cupo máximo corresponde a la edición y no al saldo de cupos por
 * vender. Los indicadores dependen del estado efectivo que devuelve la
 * función auxiliar; no modifica el estado persistido.
 *
 * @security Ejecuta con los privilegios del propietario mediante
 * SECURITY DEFINER y fija search_path a rutasvzla, pg_temp.
 *
 * La identidad se obtiene mediante fn_actor_experiencias(), sin recibir
 * el identificador del actor autenticado como parámetro de
 * autorización. La fase 04 concede EXECUTE a rol_comercio y rol_guia.
 * Cada fila se filtra por la pertenencia de su edición antes de
 * realizar la agregación.
 *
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