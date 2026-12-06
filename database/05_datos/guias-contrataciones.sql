-- ============================================================
/**
 * @file database/05_datos/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Carga guías ficticios, idiomas, especialidades, zonas y contrataciones.
 * @spec SDD-MR-01
 * @dataset Guías con distintos idiomas, zonas y adscripciones; incluye un guía sin ruta para
 * demostrar adscripción.
 * @dependencies territorio-catalogo, rutas-gestion, demo-dependencias-sebastian.
 * @tables guia, cuenta, cuenta_guia, guia_idioma, guia_especialidad, trabaja, sirve,
 * contratacion, contrata_visitante, contrata_guia, contrata_ruta
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @security Los hashes se generan con contraseñas aleatorias desconocidas.
 */
-- ============================================================

-- 05_datos/guias-contrataciones.sql
-- Responsable: Sebastián Armas

-- Guías FICTICIOS para la demostración (HU-29 y HU-28). RR-37 a RR-40 y RR-117 se
-- verifican al COMMIT; RR-61 (una cuenta, un actor), también.
-- Cada guía tiene su cuenta (RR-37) con una contraseña aleatoria que nadie conoce,
-- como los datos de Javier: este archivo no publica credenciales. Las credenciales
-- de demostración se definirán con el inicio de sesión (actores-identidades).
-- Las contrataciones (HU-29.2) son de los visitantes de apoyo DEMO-S
-- (demo-dependencias-sebastian.sql); este archivo no inserta visitantes.
--
-- Qué permite demostrar:
-- - Guías con uno o varios idiomas y especialidades, y zonas en varios municipios.
-- - Cada ruta fija con al menos un guía adscrito en una de sus zonas (RR-117).
-- - Un guía sin rutas adscritas (Mérida), que se puede adscribir en vivo.

SET search_path TO rutasvzla, public, extensions;

INSERT INTO guia (rtn, codigo_licencia, acreditacion, anios_trayectoria, tarifa_horaria) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Guía de turismo cultural', 8, 25.00),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Guía de naturaleza y aventura', 5, 20.00),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'Guía de patrimonio regional', 12, 30.00),
    ('RTN-DEMO-004', 'LIC-MER-404', 'Baquiano de montaña', 20, 15.00);

-- Una cuenta por guía (RR-37 y RR-61).
DO $$
DECLARE
    v_guia RECORD;
    v_cuenta cuenta.id_cuenta%TYPE;
BEGIN
    FOR v_guia IN SELECT rtn, codigo_licencia FROM guia WHERE rtn LIKE 'RTN-DEMO-%' ORDER BY rtn LOOP
        INSERT INTO cuenta (contrasena)
            VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf', 10)))
            RETURNING id_cuenta INTO v_cuenta;
        INSERT INTO cuenta_guia (rtn, codigo_licencia, id_cuenta)
            VALUES (v_guia.rtn, v_guia.codigo_licencia, v_cuenta);
    END LOOP;
END
$$;

INSERT INTO guia_idioma (rtn, codigo_licencia, idioma) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'español'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'inglés'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'español'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'portugués'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'español'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'inglés'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'italiano'),
    ('RTN-DEMO-004', 'LIC-MER-404', 'español');

INSERT INTO guia_especialidad (rtn, codigo_licencia, especialidad) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'historia colonial'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'arquitectura'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'senderismo'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'flora y fauna'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'museos'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'historia republicana'),
    ('RTN-DEMO-004', 'LIC-MER-404', 'montañismo');

-- Zonas asignadas (RR-40).
INSERT INTO trabaja (rtn, codigo_licencia, nombre_estado, nombre_municipio) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Distrito Capital', 'Libertador'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Miranda', 'Chacao'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Miranda', 'Sucre'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Baruta'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Sucre'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Brión'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'Carabobo', 'Valencia'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'Lara', 'Iribarren'),
    ('RTN-DEMO-004', 'LIC-MER-404', 'Mérida', 'Libertador');

-- Adscripción a rutas fijas: el municipio de la ruta es una zona del guía (RR-117).
INSERT INTO sirve (rtn, codigo_licencia, nombre_estado, nombre_municipio, nombre_ruta) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Baruta', 'Ruta verde del este'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'Carabobo', 'Valencia', 'Ruta cultural del centro-occidente');

-- HU-29.2: tres contrataciones de guías adscritos a la ruta fija contratada (RR-118).
DO $$
DECLARE
    v_fila RECORD;
    v_nro contratacion.nro_contratacion%TYPE;
BEGIN
    FOR v_fila IN SELECT * FROM (VALUES
            ('DEMO-S-V1', 'RTN-DEMO-001', 'LIC-CCS-101', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas', DATE '2026-11-08'),
            ('DEMO-S-V2', 'RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Baruta', 'Ruta verde del este', DATE '2026-11-30'),
            ('DEMO-S-V3', 'RTN-DEMO-001', 'LIC-CCS-101', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote', DATE '2026-12-04')
        ) AS c(visitante, rtn, licencia, estado, municipio, ruta, fecha) LOOP
        INSERT INTO contratacion (fecha_contratacion) VALUES (v_fila.fecha) RETURNING nro_contratacion INTO v_nro;
        INSERT INTO contrata_visitante (nro_contratacion, cedula_pasaporte) VALUES (v_nro, v_fila.visitante);
        INSERT INTO contrata_guia (nro_contratacion, rtn, codigo_licencia) VALUES (v_nro, v_fila.rtn, v_fila.licencia);
        INSERT INTO contrata_ruta (nro_contratacion, nombre_estado, nombre_municipio, nombre_ruta)
            VALUES (v_nro, v_fila.estado, v_fila.municipio, v_fila.ruta);
    END LOOP;
END
$$;
