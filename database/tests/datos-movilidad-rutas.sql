/**
 * @file database/tests/datos-movilidad-rutas.sql
 * @author Sebastián Armas
 * @brief Comprueba la cobertura de los datos de movilidad para la defensa.
 * @spec SDD-MR-02, SDD-MR-03, SDD-MR-04, SDD-MR-05, SDD-MR-01
 * @test Comprueba la cobertura de los datos de movilidad para la defensa.
 * @scenario Inspecciona los registros existentes después de cargar los datos de
 * demostración.
 * @expected Existen los tipos, estados, conexiones y situaciones funcionales comprobados.
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- ==========================================
-- tests/datos-movilidad-rutas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Contrato de los datos de demostración de vías, tramos, paradas, rutas, recorridos,
-- guías, contrataciones, incidencias en tramos y comercios cercanos
-- (05_datos). Las RR ya las comprueba el COMMIT de build.sql; aquí se verifica que
-- los datos alcancen para demostrar cada caso de las HU en la defensa.

BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    -- HU-15 y HU-35: vías de varios tipos y modos, una cerrada, y tramos con y sin
    -- escalinata o desnivel, conectados también entre vías distintas.
    IF (SELECT count(*) FROM via) < 8 THEN
        RAISE EXCEPTION 'Datos: faltan vías de demostración';
    END IF;
    IF (SELECT count(DISTINCT tipo_via) FROM via) < 5 THEN
        RAISE EXCEPTION 'Datos: las vías no cubren los tipos';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM via WHERE estado_via = 'cierre total por mantenimiento') THEN
        RAISE EXCEPTION 'Datos: falta una vía cerrada por mantenimiento';
    END IF;
    IF (SELECT count(DISTINCT modo) FROM via_modo) < 4 THEN
        RAISE EXCEPTION 'Datos: los modos de las vías no cubren los cuatro';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM tramo WHERE tiene_escalinata)
       OR NOT EXISTS (SELECT 1 FROM tramo WHERE tiene_desnivel)
       OR NOT EXISTS (SELECT 1 FROM tramo WHERE NOT tiene_escalinata AND NOT tiene_desnivel) THEN
        RAISE EXCEPTION 'Datos: faltan tramos con y sin escalinata o desnivel';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM conecta WHERE via_origen <> via_destino) THEN
        RAISE EXCEPTION 'Datos: falta una conexión entre tramos de vías distintas';
    END IF;

    -- HU-16: paradas de las cuatro modalidades, los tres estados y los tres niveles,
    -- todo el equipamiento, horarios de varios días e hitos cercanos.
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

    -- HU-17: rutas fijas de las tres dificultades, cada una con paradas entre sus hitos.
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

    -- HU-28 y HU-29: guías completos, y cada ruta fija con al menos un guía adscrito.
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

    -- HU-25: rutas dinámicas de visitantes, una pública y una privada.
    IF (SELECT count(DISTINCT visibilidad) FROM ruta_dinamica) < 2
       OR (SELECT count(DISTINCT cedula_pasaporte) FROM crea) < 2 THEN
        RAISE EXCEPTION 'Datos: faltan rutas dinámicas públicas y privadas de visitantes';
    END IF;

    -- HU-21, VA-1 y RP-3: recorridos completados, abandonados y en curso en dos rutas
    -- fijas por lo menos, repartidos en más de dos semanas (filtro de fechas), y uno
    -- sobre una ruta dinámica pública.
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

    -- HU-29.2: contrataciones de guías adscritos, de dos guías por lo menos.
    IF (SELECT count(*) FROM contratacion) < 3 OR (SELECT count(DISTINCT rtn) FROM contrata_guia) < 2 THEN
        RAISE EXCEPTION 'Datos: faltan contrataciones de guías';
    END IF;

    -- HU-05 y VA-2: en el tramo de una parada de ruta, una incidencia activa con algún
    -- tramo conectado sin incidencias activas (desvío) y, en otro, una preliminar (aviso).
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

    -- HU-04: comercios de las tres tipologías a 500 m o menos de un hito de una ruta fija.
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

    -- V01: cada tipo de identificador tiene al menos una cuenta de demostración, para
    -- entrar con demo-acceso.sql a las vistas de todos los roles, también las del
    -- administrador (V13 a V18).
    IF NOT EXISTS (SELECT 1 FROM cuenta_visitante WHERE cedula_pasaporte LIKE 'DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_guia WHERE rtn LIKE 'RTN-DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_comercio WHERE rif_juridico LIKE 'J-DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_ente_publico WHERE rif_institucional LIKE 'DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_funcionario WHERE cedula_funcionario LIKE 'DEMO-%')
       OR NOT EXISTS (SELECT 1 FROM cuenta_administrador WHERE cedula_admin LIKE 'DEMO-%') THEN
        RAISE EXCEPTION 'Datos: falta una cuenta de demostración de algún tipo de identificador';
    END IF;
END $$;
ROLLBACK;
\echo 'OK: datos de demostración de movilidad, rutas, recorridos, guías y servicios'
