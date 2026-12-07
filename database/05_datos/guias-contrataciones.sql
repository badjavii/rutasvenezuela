-- ============================================================
/**
 * @file database/05_datos/guias-contrataciones.sql
 *
 * @author Sebastián Armas
 *
 * @brief Puebla guías, sus especialidades, zonas, adscripciones y
 * contrataciones.
 *
 * @spec SDD-MR-01
 *
 * @dataset Cuatro guías ficticios, 8 idiomas asociados, 7
 * especialidades asociadas, 9 zonas, 5 adscripciones y 3
 * contrataciones.
 *
 * @source Acreditaciones, tarifas, experiencia e identidades simuladas;
 * las contrataciones tienen fechas explícitas de demostración.
 *
 * @dependencies territorio-catalogo.sql (municipios), rutas-gestion.sql
 * (rutas fijas), demo-dependencias-sebastian.sql (visitantes DEMO-S).
 *
 * @tables guia, cuenta, cuenta_guia, guia_idioma, guia_especialidad,
 * trabaja, sirve, contratacion, contrata_visitante, contrata_guia,
 * contrata_ruta
 *
 * @pre Ejecutar mediante build.sql, después de las fases 01 a 04 y en
 * el orden de carga definido allí, con los privilegios de construcción.
 *
 * @details HU-29 y HU-28: diversidad de idiomas, especialidades y
 * zonas; rutas fijas con guías adscritos y un guía de Mérida sin
 * adscripción para demostrar esa operación. Las contrataciones
 * reutilizan visitantes ya existentes.
 *
 * @security Cada guía recibe una cuenta con hash bcrypt de un UUID
 * aleatorio y costo 10, sin contraseña publicada. RR-37 y RR-61 se
 * verifican mediante el modelo de cuentas.
 *
 * @transaction La carga participa en la transacción de build.sql. Las
 * restricciones inmediatas se aplican durante las escrituras; las
 * diferidas inicialmente se comprueban al confirmar, salvo SET
 * CONSTRAINTS.
 *
 * @note La carga requiere un esquema limpio; las fechas fijas de
 * contratación no se recalculan. RR-37 a RR-40 y RR-117 se comprueban
 * al confirmar según la documentación original.
 *
 * @see specs/mobility-routes/guias-contrataciones/spec.md
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/guias-contrataciones.sql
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
 * @brief Perfiles de guías.
 *
 * @details Registra cuatro claves compuestas RTN/licencia con
 * acreditaciones, años de trayectoria y tarifas diferentes.
 *
 * La combinación RTN y código de licencia permite identificar a cada
 * guía sin depender del nombre de una persona. Se conservan las tarifas
 * y trayectorias de demostración.
 *
 * @see guia
 */
INSERT INTO guia (rtn, codigo_licencia, acreditacion, anios_trayectoria, tarifa_horaria) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Guía de turismo cultural', 8, 25.00),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Guía de naturaleza y aventura', 5, 20.00),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'Guía de patrimonio regional', 12, 30.00),
    ('RTN-DEMO-004', 'LIC-MER-404', 'Baquiano de montaña', 20, 15.00);

/**
 * @brief Creación de cuentas de guía (RR-37 y RR-61).
 *
 * @details El bucle selecciona los RTN con prefijo RTN-DEMO- y los
 * ordena. Genera una cuenta y conserva su identificador para
 * cuenta_guia; presupone la carga limpia y no evita conflictos si se
 * repite.
 *
 * Se recorre todo guía que satisfaga LIKE RTN-DEMO-%, no una lista
 * cerrada de cuatro claves. Cada cuenta nueva se relaciona por RTN y
 * licencia.
 *
 * @see cuenta
 *
 * @see cuenta_guia
 */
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

/**
 * @brief Idiomas de atención.
 *
 * @details Las ocho asociaciones representan guías con uno, dos o tres
 * idiomas.
 *
 * Cada idioma es una fila de la relación, en lugar de un texto
 * concatenado. El conjunto incluye español, inglés, portugués e
 * italiano.
 *
 * @see guia_idioma
 */
INSERT INTO guia_idioma (rtn, codigo_licencia, idioma) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'español'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'inglés'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'español'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'portugués'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'español'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'inglés'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'italiano'),
    ('RTN-DEMO-004', 'LIC-MER-404', 'español');

/**
 * @brief Especialidades turísticas.
 *
 * @details Las siete asociaciones diversifican los perfiles entre
 * patrimonio cultural, naturaleza y montaña.
 *
 * Los valores se asocian por la misma clave compuesta del guía.
 * Permiten probar la representación de varias especialidades por
 * perfil.
 *
 * @see guia_especialidad
 */
INSERT INTO guia_especialidad (rtn, codigo_licencia, especialidad) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'historia colonial'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'arquitectura'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'senderismo'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'flora y fauna'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'museos'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'historia republicana'),
    ('RTN-DEMO-004', 'LIC-MER-404', 'montañismo');

/**
 * @brief Zonas de trabajo (RR-40).
 *
 * @details Vincula cada guía con uno o varios municipios mediante la
 * clave estado/municipio. La cobertura se reutiliza para comprobar
 * adscripciones.
 *
 * Las nueve filas cubren ámbitos municipales distintos; la pertenencia
 * a una zona no equivale por sí sola a una adscripción a una ruta.
 *
 * @see trabaja
 */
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

/**
 * @brief Adscripciones a rutas fijas (RR-117).
 *
 * @details Cada asociación utiliza una ruta cuyo municipio pertenece a
 * las zonas del guía. Petare-Higuerote tiene dos guías; el guía de
 * Mérida no tiene ninguna adscripción inicial.
 *
 * La relación sirve hace explícita la adscripción. El guía RTN-DEMO-004
 * queda disponible para demostrar una adscripción posterior.
 *
 * @see sirve
 *
 * @see sp_adscribir_guia
 */
INSERT INTO sirve (rtn, codigo_licencia, nombre_estado, nombre_municipio, nombre_ruta) VALUES
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Distrito Capital', 'Libertador', 'Ruta histórica de Caracas'),
    ('RTN-DEMO-001', 'LIC-CCS-101', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Baruta', 'Ruta verde del este'),
    ('RTN-DEMO-002', 'LIC-MIR-202', 'Miranda', 'Sucre', 'Ruta Petare-Higuerote'),
    ('RTN-DEMO-003', 'LIC-CAR-303', 'Carabobo', 'Valencia', 'Ruta cultural del centro-occidente');

/**
 * @brief Contrataciones de demostración (HU-29.2 y RR-118).
 *
 * @details Los tres visitantes contratan guías adscritos a la ruta fija
 * elegida. RETURNING recupera el número de contratación para asociar
 * visitante, guía y ruta. Las fechas son literales fijos del escenario.
 *
 * Cada número generado vincula las tres relaciones de contratación. Los
 * literales DATE de noviembre y diciembre de 2026 son históricos fijos;
 * no se ajustan al día de reconstrucción.
 *
 * @see contratacion
 *
 * @see contrata_visitante
 *
 * @see contrata_guia
 *
 * @see contrata_ruta
 */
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