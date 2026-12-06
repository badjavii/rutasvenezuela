-- ============================================================
/**
 * @file database/05_datos/demo-dependencias-sebastian.sql
 * @author Sebastián Armas
 * @brief Carga actores auxiliares para los escenarios de movilidad.
 * @spec SDD-AC-01, SDD-AC-02, SDD-MR-04, SDD-MR-05
 * @dataset Tres visitantes, comercios de demostración y un administrador; no sustituye las
 * implementaciones de identidad.
 * @dependencies catálogos geográficos y horarios; consumido por rutas, guías y recorridos.
 * @tables cuenta, visitante, cuenta_visitante, horario, comercio, cuenta_comercio,
 * ubicacion_geografica, ubicado, disponible, administrador, cuenta_administrador
 * @source Datos de demostración elaborados para el proyecto; no representan registros
 * operativos.
 * @pre Ejecutar después de crear las tablas, claves, reglas y privilegios mediante
 * build.sql.
 * @note La carga participa en la transacción de construcción; las restricciones diferidas se
 * verifican al confirmar.
 * @security No publica contraseñas; demo-acceso.sql habilita las cuentas seleccionadas.
 * @note NO son la entrega de actores-identidades ni de actores-comercios (Valeria): no
 * Contraseñas aleatorias que nadie conoce; no publica credenciales.
 */
-- ============================================================

-- Qué permite demostrar:
-- - HU-25, HU-21 y HU-29.2: tres visitantes que crean rutas dinámicas, hacen
--   recorridos y contratan guías (05_datos/rutas-gestion.sql, rutas-recorridos.sql y
--   guias-contrataciones.sql).
-- - HU-04: un comercio de cada tipología a menos de 500 m de un hito de las rutas
--   fijas de Caracas y del este.
-- - V13 a V18: un administrador, para entrar a las vistas de administración con
--   database/demo-acceso.sql. Aprobado por Sebastián Armas el 05/12/2026.

SET search_path TO rutasvzla, public, extensions;

DO $$
DECLARE
    v_fila RECORD;
    v_cuenta cuenta.id_cuenta%TYPE;
BEGIN
    FOR v_fila IN SELECT * FROM (VALUES
            ('DEMO-S-V1', 'Ana', 'Demostración', 'Venezuela', 'español', '0000001', 'O+', 'ninguna'),
            ('DEMO-S-V2', 'Luis', 'Demostración', 'Colombia', 'español', '0000002', 'A+', 'penicilina'),
            ('DEMO-S-V3', 'Emma', 'Demostración', 'Canadá', 'inglés', '0000003', 'B-', 'ninguna')
        ) AS v(cedula, nombre, apellido, nacionalidad, idioma, telefono, sangre, alergias) LOOP
        INSERT INTO cuenta (contrasena)
            VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf', 10)))
            RETURNING id_cuenta INTO v_cuenta;
        INSERT INTO visitante VALUES (v_fila.cedula, v_fila.nombre, v_fila.apellido, v_fila.nacionalidad,
                                      v_fila.idioma, v_fila.telefono, v_fila.sangre, v_fila.alergias);
        INSERT INTO cuenta_visitante VALUES (v_fila.cedula, v_cuenta);
    END LOOP;
END
$$;

INSERT INTO horario VALUES ('lunes', '08:00', '18:00'), ('sábado', '09:00', '14:00') ON CONFLICT DO NOTHING;

-- Cada comercio queda a unos 70-80 m de un hito: el café del centro histórico, la
-- farmacia de la galería cultural y el alquiler de bicicletas del jardín.
DO $$
DECLARE
    v_fila RECORD;
    v_cuenta cuenta.id_cuenta%TYPE;
BEGIN
    FOR v_fila IN SELECT * FROM (VALUES
            ('J-DEMO-S-01', 'Café de la Plaza (demostración)', 'gastronómico', 40, 10.506500, -66.914000, 900),
            ('J-DEMO-S-02', 'Farmacia de Chacao (demostración)', 'sanitario', 15, 10.496000, -66.852500, 872),
            ('J-DEMO-S-03', 'Bicicletas El Cafetal (demostración)', 'alquiler de equipos', 10, 10.467500, -66.844500, 920)
        ) AS c(rif, razon, categoria, aforo, latitud, longitud, elevacion) LOOP
        INSERT INTO cuenta (contrasena)
            VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf', 10)))
            RETURNING id_cuenta INTO v_cuenta;
        INSERT INTO comercio VALUES (v_fila.rif, v_fila.razon, v_fila.categoria, v_fila.aforo,
                                     'PS-' || v_fila.rif, '0102-0000-00-0000000000');
        INSERT INTO cuenta_comercio VALUES (v_fila.rif, v_cuenta);
        INSERT INTO ubicacion_geografica VALUES (v_fila.latitud, v_fila.longitud, v_fila.elevacion)
            ON CONFLICT DO NOTHING;
        INSERT INTO ubicado VALUES (v_fila.rif, v_fila.latitud, v_fila.longitud, v_fila.elevacion);
        INSERT INTO disponible VALUES (v_fila.rif, 'lunes', '08:00', '18:00'), (v_fila.rif, 'sábado', '09:00', '14:00');
    END LOOP;
END
$$;

-- Administrador de demostración (cédula DEMO-S-A). Correo de un dominio reservado.
DO $$
DECLARE
    v_cuenta cuenta.id_cuenta%TYPE;
BEGIN
    INSERT INTO cuenta (contrasena)
        VALUES (extensions.crypt(gen_random_uuid()::text, extensions.gen_salt('bf', 10)))
        RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO administrador VALUES ('DEMO-S-A', 'administracion.demo@example.org');
    INSERT INTO cuenta_administrador VALUES ('DEMO-S-A', v_cuenta);
END
$$;
