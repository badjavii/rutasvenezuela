-- ============================================================
/**
 * @file database/tests/datos-movilidad-rutas.sql
 *
 * @author Sebastián Armas
 *
 * @brief Comprueba la cobertura mínima del conjunto de demostración de
 * movilidad.
 *
 * @spec SDD-MR-02, SDD-MR-03, SDD-MR-04, SDD-MR-05, SDD-MR-01
 *
 * @test Comprueba la cobertura mínima del conjunto de demostración de
 * movilidad.
 *
 * @scenario Inspecciona vías, tramos, paradas, rutas, guías,
 * recorridos, contrataciones, incidencias, proximidad comercial y
 * cuentas de los seis tipos de actor.
 *
 * @expected Los datos persistentes satisfacen los umbrales, dominios y
 * relaciones comprobados por las consultas; cualquier condición
 * incumplida genera una excepción.
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo.
 *
 * @details Las consultas inspeccionan los registros persistentes de
 * demostración; las aserciones y excepciones señalan las discrepancias
 * con los valores esperados.
 *
 * @transaction No se insertan datos de ensayo. Los bloques
 * transaccionales delimitan los ajustes de rol y contexto; se conservan
 * los datos persistentes.
 *
 * @security Las consultas deben ejecutarse desde la sesión autorizada
 * de pruebas; las identidades de actor se establecen por el script
 * cuando corresponde.
 *
 * @note Las comprobaciones de cobertura no vuelven a demostrar cada RR.
 * La consulta de incidencia activa exige una conexión, pero no
 * comprueba que el tramo vecino esté libre de incidencias activas. Los
 * prefijos de cuentas no prueban que el login funcione.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/05_datos/movilidad-vias-y-tramos.sql
 *
 * @see database/05_datos/movilidad-paradas.sql
 *
 * @see database/05_datos/rutas-gestion.sql
 *
 * @see database/05_datos/rutas-recorridos.sql
 *
 * @see database/05_datos/guias-contrataciones.sql
 *
 * @see database/05_datos/movilidad-servicios-y-transbordos.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Delimita el contexto de prueba y permite revertirlo al final
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario de la base de datos.
 *
 * @security La preparación e inspección inicial se realizan con
 * rv_owner, no con los privilegios de los actores de aplicación.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y conserva el orden de los demás esquemas
 * de la sentencia. El ajuste LOCAL termina con la transacción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN

    /**
     * @brief Verificar la cobertura de vías (HU-15 y HU-35).
     *
     * @details Los recuentos exigen ocho vías como mínimo, cinco tipos,
     * cuatro modos y una vía cerrada por mantenimiento. Los EXISTS
     * comprueban escalinatas, desniveles, tramos sin ambos y conexiones
     * entre nombres de vía distintos.
     *
     * @expected Se satisfacen todos los mínimos; no se exige cada
     * combinación posible de escalinata y desnivel.
     */
    IF (SELECT count(*) FROM via) < 8 THEN
        RAISE EXCEPTION 'Datos: faltan vías de demostración';
    END IF;
    IF (SELECT count(DISTINCT tipo_via) FROM via) < 5 THEN
        RAISE EXCEPTION 'Datos: las vías no cubren los tipos';
    END IF;

    /**
     * @brief Localizar una incidencia activa en una parada de ruta.
     *
     * @details Los JOIN recorren usa, esta_en, afecta_tramo e
     * incidencia por la clave completa del tramo. La conexión puede
     * tener el tramo como origen o destino. La consulta verifica estado
     * almacenado activa y existencia de una conexión, no la
     * operatividad del vecino.
     *
     * @expected Al menos una coincidencia.
     */
    IF NOT EXISTS (SELECT 1 FROM via WHERE estado_via = 'cierre total por mantenimiento') THEN
        RAISE EXCEPTION 'Datos: falta una vía cerrada por mantenimiento';
    END IF;
    IF (SELECT count(DISTINCT modo) FROM via_modo) < 4 THEN
        RAISE EXCEPTION 'Datos: los modos de las vías no cubren los cuatro';
    END IF;

    /**
     * @brief Localizar una incidencia preliminar.
     *
     * @details Repite la asociación entre parada y tramo de ruta, sin
     * requerir conecta. Filtra el estado preliminar almacenado,
     * destinado al aviso.
     *
     * @expected Existe una coincidencia.
     */
    IF NOT EXISTS (SELECT 1 FROM tramo WHERE tiene_escalinata)
       OR NOT EXISTS (SELECT 1 FROM tramo WHERE tiene_desnivel)
       OR NOT EXISTS (SELECT 1 FROM tramo WHERE NOT tiene_escalinata AND NOT tiene_desnivel) THEN
        RAISE EXCEPTION 'Datos: faltan tramos con y sin escalinata o desnivel';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM conecta WHERE via_origen <> via_destino) THEN
        RAISE EXCEPTION 'Datos: falta una conexión entre tramos de vías distintas';
    END IF;

    /**
     * @brief Verificar la diversidad de paradas (HU-16).
     *
     * @details Se exigen ocho paradas, cuatro modalidades, tres
     * estados, tres niveles, seis equipamientos, siete días cubiertos y
     * al menos cuatro terminales con hitos cercanos. DISTINCT evita
     * contar repetidamente cada valor de catálogo.
     *
     * @expected Los recuentos alcanzan los umbrales indicados.
     */
    IF (SELECT count(*) FROM parada_transporte) < 8 THEN
        RAISE EXCEPTION 'Datos: faltan paradas de demostración';
    END IF;
    IF (SELECT count(DISTINCT modalidad) FROM parada_transporte) < 4
       OR (SELECT count(DISTINCT estado_parada) FROM parada_transporte) < 3
       OR (SELECT count(DISTINCT nivel_adecuacion) FROM parada_transporte) < 3 THEN
        RAISE EXCEPTION 'Datos: las paradas no cubren modalidades, estados o niveles';
    END IF;
    IF (SELECT count(DISTINCT tipo_equipamiento) FROM equipamiento_urbano) < 6 THEN
        RAISE EXCEPTION 'Datos: el equipamiento no cubre los seis tipos';
    END IF;
    IF (SELECT count(DISTINCT dia_semana) FROM funciona) < 7 THEN
        RAISE EXCEPTION 'Datos: los horarios de las paradas no cubren la semana';
    END IF;
    IF (SELECT count(DISTINCT codigo_terminal) FROM cercana) < 4 THEN
        RAISE EXCEPTION 'Datos: faltan paradas con hitos cercanos';
    END IF;

    /**
     * @brief Verificar las rutas fijas de demostración.
     *
     * @details El JOIN con ruta_turistica cuenta dificultades
     * distintas. La búsqueda correlacionada en usa identifica las rutas
     * fijas sin ninguna parada; no comprueba aquí el orden de cada
     * parada entre hitos.
     *
     * @expected Tres rutas como mínimo, tres dificultades y ninguna
     * ruta fija sin paradas.
     */
    IF (SELECT count(*) FROM ruta_fija) < 3 THEN
        RAISE EXCEPTION 'Datos: faltan rutas fijas';
    END IF;
    IF (SELECT count(DISTINCT t.nivel_dificultad)
        FROM ruta_turistica t JOIN ruta_fija f USING (nombre_estado, nombre_municipio, nombre_ruta)) < 3 THEN
        RAISE EXCEPTION 'Datos: las rutas fijas no cubren las tres dificultades';
    END IF;
    IF EXISTS (SELECT 1 FROM ruta_fija f
               WHERE NOT EXISTS (SELECT 1 FROM usa u
                                 WHERE (u.nombre_estado, u.nombre_municipio, u.nombre_ruta)
                                     = (f.nombre_estado, f.nombre_municipio, f.nombre_ruta))) THEN
        RAISE EXCEPTION 'Datos: una ruta fija no tiene paradas';
    END IF;

    /**
     * @brief Verificar la cobertura de guías y adscripciones.
     *
     * @details Se comparan los recuentos de guías e idiomas; se busca
     * cualquier ruta fija sin una asociación sirve con la clave
     * completa.
     *
     * @expected Al menos tres guías, más filas de idioma que guías y
     * adscripción en cada ruta fija.
     */
    IF (SELECT count(*) FROM guia) < 3 THEN
        RAISE EXCEPTION 'Datos: faltan guías';
    END IF;
    IF (SELECT count(*) FROM guia_idioma) <= (SELECT count(*) FROM guia) THEN
        RAISE EXCEPTION 'Datos: ningún guía habla más de un idioma';
    END IF;
    IF EXISTS (SELECT 1 FROM ruta_fija f
               WHERE NOT EXISTS (SELECT 1 FROM sirve s
                                 WHERE (s.nombre_estado, s.nombre_municipio, s.nombre_ruta)
                                     = (f.nombre_estado, f.nombre_municipio, f.nombre_ruta))) THEN
        RAISE EXCEPTION 'Datos: una ruta fija no tiene guías adscritos';
    END IF;

    /**
     * @brief Verificar la diversidad de rutas dinámicas.
     *
     * @details Se cuentan valores de visibilidad y documentos de
     * creadores distintos.
     *
     * @expected Al menos dos visibilidades y dos visitantes creadores.
     */
    IF (SELECT count(DISTINCT visibilidad) FROM ruta_dinamica) < 2
       OR (SELECT count(DISTINCT cedula_pasaporte) FROM crea) < 2 THEN
        RAISE EXCEPTION 'Datos: faltan rutas dinámicas públicas y privadas de visitantes';
    END IF;

    /**
     * @brief Verificar escenarios de recorridos (HU-21, VA-1 y RP-3).
     *
     * @details COUNT DISTINCT ignora NULL, por lo que se exige aparte
     * un recorrido en curso. Se comprueban dos rutas fijas distintas,
     * una separación temporal de al menos catorce días, dos abandonos
     * de la ruta histórica y un recorrido de ruta dinámica pública.
     *
     * @expected Se satisface cada condición de cobertura, sin ejecutar
     * los reportes VA-1 y RP-3.
     */
    IF (SELECT count(DISTINCT r.estado_recorrido) FROM recorrido r) < 2
       OR NOT EXISTS (SELECT 1 FROM recorrido WHERE estado_recorrido IS NULL) THEN
        RAISE EXCEPTION 'Datos: faltan recorridos completados, abandonados o en curso';
    END IF;
    IF (SELECT count(DISTINCT (s.nombre_estado, s.nombre_municipio, s.nombre_ruta))
        FROM sobre s JOIN ruta_fija f USING (nombre_estado, nombre_municipio, nombre_ruta)) < 2 THEN
        RAISE EXCEPTION 'Datos: los recorridos no cubren dos rutas fijas';
    END IF;
    IF (SELECT max(fecha_hora_inicio) - min(fecha_hora_inicio) FROM recorrido) < INTERVAL '14 days' THEN
        RAISE EXCEPTION 'Datos: los recorridos no alcanzan para filtrar por fechas';
    END IF;
    IF (SELECT count(*) FROM recorrido r JOIN sobre s USING (id_recorrido)
        WHERE (s.nombre_estado, s.nombre_municipio, s.nombre_ruta) = ('Distrito Capital', 'Libertador', 'Ruta histórica de Caracas')
          AND r.estado_recorrido = 'abandonado') < 2 THEN
        RAISE EXCEPTION 'Datos: la ruta histórica no tiene abandonos para VA-1';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM sobre s JOIN ruta_dinamica d USING (nombre_estado, nombre_municipio, nombre_ruta)
                   WHERE d.visibilidad = 'pública') THEN
        RAISE EXCEPTION 'Datos: falta un recorrido sobre una ruta dinámica pública';
    END IF;

    /**
     * @brief Verificar diversidad de contrataciones.
     *
     * @details El recuento de contrataciones se combina con el número
     * de RTN distintos en contrata_guia.
     *
     * @expected Tres contrataciones como mínimo y al menos dos RTN
     * distintos.
     */
    IF (SELECT count(*) FROM contratacion) < 3 OR (SELECT count(DISTINCT rtn) FROM contrata_guia) < 2 THEN
        RAISE EXCEPTION 'Datos: faltan contrataciones de guías';
    END IF;

    /**
     * @brief HU-05 y VA-2: en el tramo de una parada de ruta, una
     * incidencia activa con algún tramo conectado sin incidencias
     * activas (desvío) y, en otro, una preliminar (aviso).
     */
    IF NOT EXISTS (
        SELECT 1 FROM usa u
        JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal
        JOIN afecta_tramo a ON (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
                             = (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)
        JOIN incidencia i ON i.numero_reporte = a.numero_reporte AND i.estado_operativo = 'activa'
        JOIN conecta c ON (c.estado_origen, c.municipio_origen, c.via_origen, c.tramo_origen)
                        = (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)
                       OR (c.estado_destino, c.municipio_destino, c.via_destino, c.tramo_destino)
                        = (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)) THEN
        RAISE EXCEPTION 'Datos: falta una incidencia activa en el tramo de una parada de ruta';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM usa u
        JOIN esta_en e ON e.codigo_terminal = u.codigo_terminal
        JOIN afecta_tramo a ON (a.nombre_estado, a.nombre_municipio, a.nombre_via, a.numero_tramo)
                             = (e.nombre_estado, e.nombre_municipio, e.nombre_via, e.numero_tramo)
        JOIN incidencia i ON i.numero_reporte = a.numero_reporte AND i.estado_operativo = 'preliminar') THEN
        RAISE EXCEPTION 'Datos: falta una incidencia preliminar en el tramo de una parada de ruta';
    END IF;

    /**
     * @brief Verificar proximidad comercial (HU-04).
     *
     * @details JOIN conforma ON true combina comercios y hitos de las
     * rutas; ruta_fija delimita las rutas y registra aporta
     * coordenadas. fn_distancia_m filtra distancias de hasta 500
     * metros; DISTINCT cuenta categorías.
     *
     * @expected Al menos tres categorías comerciales cercanas.
     */
    IF (SELECT count(DISTINCT c.categoria_comercial)
        FROM comercio c
        JOIN ubicado u ON u.rif_juridico = c.rif_juridico
        JOIN conforma k ON true
        JOIN ruta_fija f ON (f.nombre_estado, f.nombre_municipio, f.nombre_ruta) = (k.estado_ruta, k.municipio_ruta, k.nombre_ruta)
        JOIN registra g ON (g.nombre_estado, g.nombre_municipio, g.nombre_parroquia, g.nombre_hito)
                         = (k.estado_hito, k.municipio_hito, k.parroquia_hito, k.nombre_hito)
        WHERE fn_distancia_m(g.latitud, g.longitud, g.elevacion, u.latitud, u.longitud, u.elevacion) <= 500) < 3 THEN
        RAISE EXCEPTION 'Datos: faltan comercios de las tres tipologías cerca de una ruta';
    END IF;

    /**
     * @brief Comprobar cuentas de demostración para V01.
     *
     * @details Cada búsqueda exige una asociación con prefijo de
     * demostración para el tipo de actor correspondiente.
     *
     * @expected Existe al menos una asociación de cada uno de los seis
     * tipos; no se ejecuta la autenticación.
     */
    IF NOT EXISTS (SELECT 1 FROM cuenta_visitante WHERE cedula_pasaporte LIKE 'DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_guia WHERE rtn LIKE 'RTN-DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_comercio WHERE rif_juridico LIKE 'J-DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_ente_publico WHERE rif_institucional LIKE 'DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_funcionario WHERE cedula_funcionario LIKE 'DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_administrador WHERE cedula_admin LIKE 'DEMO-%') THEN
        RAISE EXCEPTION 'Datos: falta una cuenta de demostración de algún tipo de identificador';
    END IF;
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;
\echo 'OK: datos de demostración de movilidad, rutas, recorridos, guías y servicios'