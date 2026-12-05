-- ==========================================
-- tests/datos-movilidad-rutas.sql
-- Responsable: Sebastián Armas
-- ==========================================
-- Contrato de los datos de demostración de vías, tramos, paradas, rutas fijas y guías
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
END $$;
ROLLBACK;
\echo 'OK: datos de demostración de movilidad, rutas fijas y guías'
