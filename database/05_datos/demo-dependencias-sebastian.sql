-- ============================================================
/**
 * @file database/05_datos/demo-dependencias-sebastian.sql
 *
 * @author Sebastián Armas
 *
 * @brief Prepara actores auxiliares para escenarios de movilidad y
 * administración.
 *
 * @spec SDD-AC-01, SDD-AC-02, SDD-MR-04, SDD-MR-05
 *
 * @dataset Tres visitantes, tres comercios de distintas tipologías y un
 * administrador.
 *
 * @source Identidades, datos bancarios, comercios de demostración;
 * coordenadas aproximadas. El correo administrativo emplea example.org,
 * dominio reservado.
 *
 * @dependencies Tablas de identidad, comercio, ubicación y horario; las
 * ubicaciones de comercios se eligen en relación con los hitos de
 * demostración.
 *
 * @tables cuenta, visitante, cuenta_visitante, horario, comercio,
 * cuenta_comercio, ubicacion_geografica, ubicado, disponible,
 * administrador, cuenta_administrador
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details HU-25, HU-21 y HU-29.2: actores para crear rutas dinámicas,
 * registrar recorridos y contratar guías. HU-04: comercios de las tres
 * categorías cerca de hitos de Caracas y del este. V13 a V18: cuenta
 * administrativa para las vistas. Esta carga no sustituye las
 * implementaciones de Valeria Loreto.
 *
 * @security Los hashes bcrypt se crean con UUID aleatorios y costo 10;
 * no se publican contraseñas. La cuenta administrativa de demostración
 * fue aprobada por Sebastián Armas el 05/12/2026, según el comentario
 * original. demo-acceso.sql habilita las cuentas seleccionadas.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note Solo los catálogos compartidos de ubicación y horario omiten
 * conflictos. Los actores se cargan en una construcción limpia.
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see specs/actors-commerce/actores-comercios/spec.md
 *
 * @see specs/mobility-routes/rutas-gestion/spec.md
 *
 * @see specs/mobility-routes/rutas-recorridos/spec.md
 *
 * @see database/05_datos/rutas-gestion.sql
 *
 * @see database/05_datos/rutas-recorridos.sql
 *
 * @see database/05_datos/guias-contrataciones.sql
 *
 * @see database/demo-acceso.sql
 *
 * @see database/build.sql
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la carga de datos.
 *
 * @details Prioriza rutasvzla para resolver los objetos no calificados.
 * Los demás esquemas conservan el orden indicado: rutasvzla, public,
 * extensions. SET configura la búsqueda de la sesión; si la transacción
 * confirma, puede persistir hasta otra modificación.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza. Esta sentencia no modifica el search_path fijado dentro de
 * las rutinas.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Visitantes de apoyo.
 *
 * @details Crea DEMO-S-V1 a DEMO-S-V3 con cuentas independientes. Sus
 * claves se reutilizan en rutas dinámicas, recorridos, contrataciones y
 * reservas.
 *
 * Cada iteración crea una cuenta, inserta el perfil y establece
 * cuenta_visitante. La columna auxiliar alergias se inserta por
 * posición en el último atributo del perfil; se conserva el dato
 * original sin reinterpretarlo.
 *
 * @see visitante
 *
 * @see cuenta_visitante
 */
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

/**
 * @brief Franjas compartidas.
 *
 * @details Registra lunes de 08:00 a 18:00 y sábado de 09:00 a 14:00,
 * reutilizando filas existentes.
 *
 * Las franjas son comunes a los tres comercios. La existencia previa de
 * una clave en horario no modifica su contenido.
 *
 * @see horario
 *
 * @see disponible
 */
INSERT INTO horario VALUES ('lunes', '08:00', '18:00'), ('sábado', '09:00', '14:00') ON CONFLICT DO NOTHING;

/**
 * @brief Comercios próximos a hitos.
 *
 * @details Se registran un café, una farmacia y un alquiler de
 * bicicletas, con ubicación y disponibilidad. Las coordenadas se
 * seleccionaron para situarlos aproximadamente a 70–80 m de los hitos
 * correspondientes, según el escenario original de HU-04.
 *
 * Los tres comercios reciben las dos franjas y una asociación ubicado
 * por su clave de coordenadas. La proximidad mencionada es el objetivo
 * de diseño de los datos, no una medición verificada en esta carga.
 *
 * @see comercio
 *
 * @see ubicado
 *
 * @see disponible
 *
 * @see fn_servicios_en_ruta
 */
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

/**
 * @brief Administrador de demostración.
 *
 * @details Crea DEMO-S-A con un correo de example.org y asocia su
 * cuenta. Permite ingresar a las vistas V13 a V18 una vez habilitado el
 * acceso de demostración.
 *
 * La asociación cuenta_administrador identifica al actor
 * administrativo; no crea un rol PostgreSQL ni concede privilegios. El
 * acceso requiere habilitar la cuenta de demostración por el mecanismo
 * previsto.
 *
 * @see cuenta_administrador
 *
 * @see database/demo-acceso.sql
 */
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