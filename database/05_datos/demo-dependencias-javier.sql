-- ============================================================
/**
 * @file database/05_datos/demo-dependencias-javier.sql
 *
 * @author Javier Otero
 *
 * @brief Prepara actores y recorridos de apoyo para evaluaciones e
 * incidencias.
 *
 * @spec SDD-TP-01, SDD-TP-02
 *
 * @dataset Un visitante, un funcionario adscrito a un ente, dos
 * recorridos completados y uno abandonado.
 *
 * @source Actores y recorridos ficticios sobre el catálogo de
 * demostración.
 *
 * @dependencies instituciones-entes.sql (DEMO-J-002), rutas-gestion.sql
 * (Ruta histórica de Caracas), patrimonio-hitos.sql (tres hitos de esa
 * ruta).
 *
 * @tables cuenta, visitante, cuenta_visitante, funcionario,
 * cuenta_funcionario, pertenece_a, recorrido, realiza, sobre, transita
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details Proporciona recorridos de distinta duración y finalización
 * para evaluaciones, además de identidades para generar y gestionar
 * incidencias. No sustituye las entregas de identidad ni movilidad de
 * otros integrantes.
 *
 * @security fn_hash_contrasena_ente genera hashes de valores aleatorios
 * que no se conservan como contraseñas; las cuentas se asocian a cada
 * actor con RETURNING.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note Requiere una carga limpia: las inserciones de actores no
 * manejan conflictos. Las fechas se calculan con referencia a Caracas.
 *
 * @see specs/territory-heritage/evaluaciones-publicacion/spec.md
 *
 * @see specs/territory-heritage/incidencias-gestion/spec.md
 *
 * @see database/05_datos/evaluaciones-publicacion.sql
 *
 * @see database/05_datos/incidencias-gestion.sql
 *
 * @see database/05_datos/movilidad-servicios-y-transbordos.sql
 *
 * @see database/build.sql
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
 * @brief Actores y recorridos auxiliares.
 *
 * @details Las variables conservan los identificadores generados de
 * cuentas y recorridos para insertar sus asociaciones sin depender del
 * valor de una secuencia.
 *
 * El bloque reúne las relaciones obligatorias antes de confirmar la
 * transacción de construcción. Los datos posteriores de evaluaciones e
 * incidencias reutilizan estas claves.
 *
 * @see cuenta
 *
 * @see recorrido
 */
DO $$
DECLARE
    v_cuenta INTEGER;
    v_viaje INTEGER;
    v_inicio TIMESTAMP;
    v_numero INTEGER;
BEGIN

    /**
     * @brief Visitante de apoyo.
     *
     * @details Se crea DEMO-J-V con su propia cuenta. Será el autor de
     * los tres recorridos y de los reportes de visitante.
     *
     * El hash se calcula con fn_hash_contrasena_ente sobre un UUID
     * aleatorio. RETURNING permite relacionar el documento con la
     * cuenta recién creada sin asumir el valor de la secuencia.
     *
     * @see cuenta_visitante
     */
    INSERT INTO cuenta(contrasena) VALUES(fn_hash_contrasena_ente(gen_random_uuid()::text)) RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO visitante VALUES('DEMO-J-V','Visitante','Demostración','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES('DEMO-J-V',v_cuenta);

    /**
     * @brief Funcionario de apoyo.
     *
     * @details Se crea DEMO-J-F y se vincula a DEMO-J-002 mediante
     * pertenece_a. Su competencia institucional incluye Libertador,
     * Distrito Capital.
     *
     * La adscripción se registra con el RIF DEMO-J-002, que debe
     * existir antes del bloque. Esta identidad sirve para demostrar la
     * gestión territorial de incidencias.
     *
     * @see cuenta_funcionario
     *
     * @see pertenece_a
     */
    INSERT INTO cuenta(contrasena) VALUES(fn_hash_contrasena_ente(gen_random_uuid()::text)) RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO funcionario VALUES('DEMO-J-F','Funcionario de demostración','Inspector ficticio');
    INSERT INTO cuenta_funcionario VALUES('DEMO-J-F',v_cuenta);
    INSERT INTO pertenece_a VALUES('DEMO-J-F','DEMO-J-002');

    /**
     * @brief Historial de tres recorridos.
     *
     * @details Los inicios se sitúan cuatro, tres y dos días antes de
     * la carga, a las 08:00 en Caracas. Cada recorrido queda asociado
     * al mismo visitante y a la Ruta histórica de Caracas.
     *
     * El primer paso se registra a los 15 minutos en el Centro
     * histórico de demostración. Las asociaciones realiza y sobre
     * establecen el titular y la ruta antes de registrar transita.
     *
     * @see recorrido
     *
     * @see realiza
     *
     * @see sobre
     *
     * @see transita
     */
    FOR v_numero IN 1..3 LOOP
        v_inicio := ((statement_timestamp() AT TIME ZONE 'America/Caracas')::date - (5-v_numero)) + time '08:00';
        INSERT INTO recorrido(fecha_hora_inicio) VALUES(v_inicio) RETURNING id_recorrido INTO v_viaje;
        INSERT INTO realiza VALUES(v_viaje,'DEMO-J-V');
        INSERT INTO sobre VALUES(v_viaje,'Distrito Capital','Libertador','Ruta histórica de Caracas');
        INSERT INTO transita VALUES(v_viaje,'Distrito Capital','Libertador','Catedral','Centro histórico de demostración',v_inicio+interval '15 minutes');

        /**
         * @brief Diferencia entre finalización y abandono.
         *
         * @details Los dos primeros registran los hitos de Chacao y
         * Petare a los 90 y 150 minutos y terminan a los 180; el
         * tercero solo conserva el paso inicial y termina abandonado a
         * los 60 minutos.
         *
         * El abandono conserva el paso efectivamente registrado y no
         * inventa pasos posteriores. El escenario permite contrastar
         * porcentajes de finalización y elegibilidad de reseñas.
         *
         * @see fn_reporte_afluencia
         *
         * @see fn_tiempos_ruta
         */
        IF v_numero < 3 THEN
            INSERT INTO transita VALUES(v_viaje,'Miranda','Chacao','Chacao','Galería cultural de demostración',v_inicio+interval '90 minutes');
            INSERT INTO transita VALUES(v_viaje,'Miranda','Sucre','Petare','Casa patrimonial de demostración',v_inicio+interval '150 minutes');
            UPDATE recorrido SET fecha_hora_fin=v_inicio+interval '180 minutes',estado_recorrido='completado' WHERE id_recorrido=v_viaje;
        ELSE
            UPDATE recorrido SET fecha_hora_fin=v_inicio+interval '60 minutes',estado_recorrido='abandonado' WHERE id_recorrido=v_viaje;
        END IF;
    END LOOP;
END;
$$;