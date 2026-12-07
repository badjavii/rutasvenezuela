-- ============================================================
/**
 * @file database/05_datos/incidencias-gestion.sql
 *
 * @author Javier Otero
 *
 * @brief Puebla reportes de incidencia en distintos estados del ciclo
 * de gestión.
 *
 * @spec SDD-TP-02
 *
 * @dataset Cinco incidencias: preliminar, activa, descartada, vencida y
 * resuelta; una prórroga y las asociaciones de verificación y cierre
 * aplicables.
 *
 * @source Narrativas y niveles de severidad ficticios con prefijo
 * DEMO-J; fechas relativas al día de carga en Caracas.
 *
 * @dependencies demo-dependencias-javier.sql (DEMO-J-V y DEMO-J-F),
 * patrimonio-hitos.sql (Centro histórico de demostración),
 * instituciones-entes.sql (competencia de DEMO-J-002).
 *
 * @tables incidencia, genera, afecta_hito, verifica, cierra, prorroga
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details Los estados, autores, plazos y relaciones permiten consultar
 * y gestionar reportes y observar su vigencia. Todos los reportes
 * afectan el mismo hito para facilitar la comparación por territorio.
 *
 * @security Se reutilizan los identificadores de cuenta existentes
 * mediante SELECT INTO STRICT. No se crean credenciales ni se conceden
 * permisos.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note No es una carga idempotente: se generan números de reporte
 * nuevos. Los estados almacenados reflejan el escenario inicial; la
 * vigencia cambia con el tiempo.
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/05_datos/demo-dependencias-javier.sql
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/incidencias-gestion.sql
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la carga de datos.
 *
 * @details Prioriza rutasvzla para resolver los objetos no calificados.
 * Los demás esquemas conservan el orden indicado: rutasvzla,
 * pg_catalog. SET LOCAL limita la configuración a la transacción de
 * construcción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza. Esta sentencia no modifica el search_path fijado dentro de
 * las rutinas.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Preparación del escenario temporal.
 *
 * @details v_hoy obtiene la fecha de Caracas al ejecutar la sentencia.
 * SELECT INTO STRICT exige una cuenta de cada actor; un actor ausente o
 * un resultado no único impide completar el bloque.
 *
 * Se toma una referencia de fecha común para todos los reportes del
 * bloque. STRICT impide continuar si no se encuentra exactamente una
 * cuenta para cada documento.
 *
 * @see cuenta_visitante
 *
 * @see cuenta_funcionario
 */
DO $$
DECLARE
    v_hoy DATE := (statement_timestamp() AT TIME ZONE 'America/Caracas')::date;
    v_visitante INTEGER;
    v_funcionario INTEGER;
    v_numero INTEGER;
    v_fila RECORD;
BEGIN
    SELECT id_cuenta INTO STRICT v_visitante FROM cuenta_visitante WHERE cedula_pasaporte='DEMO-J-V';
    SELECT id_cuenta INTO STRICT v_funcionario FROM cuenta_funcionario WHERE cedula_funcionario='DEMO-J-F';

    /**
     * @brief Matriz de cinco incidencias.
     *
     * @details Cada fila define estado almacenado, severidad,
     * narrativa, días desde la detección, plazo respecto de hoy y si el
     * autor es visitante. Los plazos negativos permiten representar el
     * vencimiento y los positivos escenarios aún vigentes.
     *
     * La matriz combina tres autores de tipo visitante y dos de tipo
     * funcionario. El estado inicial se inserta explícitamente; el paso
     * del tiempo puede alterar el estado vigente calculado por las
     * rutinas.
     *
     * @see incidencia
     *
     * @see fn_estado_incidencia_vigente
     */
    FOR v_fila IN SELECT * FROM (VALUES
        ('preliminar','medio','Acceso obstruido',2,5,true),
        ('activa','crítico','Deterioro de la entrada',2,3,false),
        ('descartada','bajo','Aviso no confirmado',3,1,true),
        ('vencida','medio','Señalización deteriorada',8,-2,false),
        ('resuelta','bajo','Limpieza completada',5,1,true)
    ) AS x(estado,severidad,narrativa,antiguedad,plazo,visitante)
    LOOP

        /**
         * @brief Generación de reporte y asociaciones.
         *
         * @details La detección se fija a las 09:00; solo la resuelta
         * recibe fecha de cierre, un día antes de la carga. RETURNING
         * conserva el número de reporte para asociar la cuenta autora y
         * el hito afectado.
         *
         * El prefijo DEMO-J distingue las narrativas de prueba. Todas
         * las incidencias se vinculan al hito mediante su clave
         * completa y a la cuenta que las genera.
         *
         * @see genera
         *
         * @see afecta_hito
         */
        INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion,fecha_cierre)
        VALUES((v_hoy-v_fila.antiguedad)+time '09:00',v_fila.severidad,'DEMO-J: '||v_fila.narrativa,v_fila.estado,v_hoy+v_fila.plazo,
            CASE WHEN v_fila.estado='resuelta' THEN v_hoy-1 END)
        RETURNING numero_reporte INTO v_numero;
        INSERT INTO genera VALUES(v_numero,CASE WHEN v_fila.visitante THEN v_visitante ELSE v_funcionario END);
        INSERT INTO afecta_hito VALUES(v_numero,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración');

        /**
         * @brief Verificaciones, cierre y prórroga.
         *
         * @details Las incidencias de visitante no preliminares reciben
         * una verificación del funcionario. Solo la resuelta registra
         * cierre; solo la activa recibe una prórroga hasta siete días
         * después de la carga, ampliando su plazo original de tres
         * días.
         *
         * La descartada y la resuelta reciben verificación; la resuelta
         * también recibe cierre. La activa tiene una prórroga, pero no
         * una verificación de visitante, porque fue generada por el
         * funcionario.
         *
         * @see verifica
         *
         * @see cierra
         *
         * @see prorroga
         */
        IF v_fila.visitante AND v_fila.estado <> 'preliminar' THEN
            INSERT INTO verifica VALUES(v_numero,'DEMO-J-F');
        END IF;
        IF v_fila.estado='resuelta' THEN
            INSERT INTO cierra VALUES(v_numero,'DEMO-J-F');
        END IF;
        IF v_fila.estado='activa' THEN
            INSERT INTO prorroga VALUES(v_numero,v_hoy+7,'Prórroga ficticia de demostración');
        END IF;
    END LOOP;
END;
$$;