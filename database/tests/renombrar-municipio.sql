-- ============================================================
/**
 * @file database/tests/renombrar-municipio.sql
 *
 * @brief Comprueba la propagación de un cambio de nombre municipal
 * sobre rutas, hitos y guías (HU-33.3).
 *
 * @spec SDD-TP-07, SDD-MR-04
 *
 * @test Comprueba la propagación de un cambio de nombre municipal sobre
 * rutas, hitos y guías (HU-33.3).
 *
 * @scenario Confirma un territorio con una ruta fija y un guía
 * adscrito. En otra transacción renombra Municipio A a Municipio A2,
 * comprueba RR-111 y RR-117 y revierte el cambio. Finalmente elimina y
 * confirma la limpieza del fixture.
 *
 * @expected Las referencias de conforma, sirve y trabaja reflejan el
 * nuevo municipio durante el ensayo; después se elimina el territorio
 * de prueba.
 *
 * @restriction RR-111, RR-117
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security El ensayo estructural se ejecuta bajo rv_owner y no
 * pretende comprobar la autorización de las rutinas de aplicación.
 *
 * @transaction Tres transacciones: COMMIT de preparación, ROLLBACK del
 * cambio y COMMIT de limpieza.
 *
 * @note A diferencia de las demás pruebas, confirma datos. Si falla
 * entre los COMMIT, pueden quedar registros persistentes. La coordenada
 * (1,1,1) y los identificadores del fixture deben estar libres. No
 * ejecutar sobre producción ni reconstruir una base existente sin
 * autorización.
 *
 * @post La limpieza confirmada elimina los datos del fixture; si el
 * ensayo falla antes, pueden persistir. Las secuencias no se restauran.
 *
 * @see specs/territory-heritage/territorio-catalogo/spec.md
 *
 * @see database/03_reglas/territorio-catalogo.sql
 *
 * @see specs/mobility-routes/rutas-gestion/spec.md
 *
 * @see database/03_reglas/rutas-gestion.sql
 *
 * @see specs/mobility-routes/guias-contrataciones/spec.md
 *
 * @see database/03_reglas/guias-contrataciones.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Preparar y confirmar el fixture de regresión.
 *
 * @details La fila de conforma recibe cambios por la ruta y por el
 * hito. El ensayo original distingue las filas ya confirmadas de las
 * insertadas en la misma transacción.
 *
 * @warning El COMMIT posterior persiste estos datos de prueba.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_cuenta integer;
BEGIN
    INSERT INTO estado VALUES ('Test RM');
    INSERT INTO municipio VALUES ('Test RM', 'Municipio A'), ('Test RM', 'Municipio B');
    INSERT INTO parroquia VALUES ('Test RM', 'Municipio A', 'Parroquia A');
    INSERT INTO categoria VALUES ('Categoría RM');
    INSERT INTO ubicacion_geografica VALUES (1, 1, 1);
    INSERT INTO hito VALUES ('Test RM', 'Municipio A', 'Parroquia A', 'Hito 1', 'Prueba', true, 'disponible', NULL),
                            ('Test RM', 'Municipio A', 'Parroquia A', 'Hito 2', 'Prueba', true, 'disponible', NULL);
    INSERT INTO clasifica VALUES ('Test RM', 'Municipio A', 'Parroquia A', 'Hito 1', 'Categoría RM'),
                                 ('Test RM', 'Municipio A', 'Parroquia A', 'Hito 2', 'Categoría RM');
    INSERT INTO registra VALUES ('Test RM', 'Municipio A', 'Parroquia A', 'Hito 1', 1, 1, 1),
                                ('Test RM', 'Municipio A', 'Parroquia A', 'Hito 2', 1, 1, 1);
    INSERT INTO ruta_turistica VALUES ('Test RM', 'Municipio A', 'Fija', 60, '08:00', 'baja');
    INSERT INTO ruta_fija VALUES ('Test RM', 'Municipio A', 'Fija');
    INSERT INTO conforma VALUES ('Test RM', 'Municipio A', 'Fija', 'Test RM', 'Municipio A', 'Parroquia A', 'Hito 1', 1),
                                ('Test RM', 'Municipio A', 'Fija', 'Test RM', 'Municipio A', 'Parroquia A', 'Hito 2', 2);
    INSERT INTO guia VALUES ('RTN-RM', 'LIC-RM', 'Acreditación', 5, 20);
    INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta INTO v_cuenta;
    INSERT INTO cuenta_guia VALUES ('RTN-RM', 'LIC-RM', v_cuenta);
    INSERT INTO guia_idioma VALUES ('RTN-RM', 'LIC-RM', 'español');
    INSERT INTO guia_especialidad VALUES ('RTN-RM', 'LIC-RM', 'historia');
    INSERT INTO trabaja VALUES ('RTN-RM', 'LIC-RM', 'Test RM', 'Municipio A'),
                               ('RTN-RM', 'LIC-RM', 'Test RM', 'Municipio B');
    INSERT INTO sirve VALUES ('RTN-RM', 'LIC-RM', 'Test RM', 'Municipio A', 'Fija');
END
$$;

/**
 * @brief Confirmar el fixture inicial.
 *
 * @post Los registros persisten aunque una transacción posterior se
 * revierta.
 */
COMMIT;

/**
 * @brief Renombrar un municipio cuyos datos ya están confirmados.
 *
 * @details Se comprueban las cascadas hacia conforma, trabaja y sirve
 * después de adelantar las restricciones diferidas.
 *
 * @expected Ambas claves municipales de conforma y las asociaciones del
 * guía reflejan Municipio A2.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN
    UPDATE municipio SET nombre_municipio = 'Municipio A2'
        WHERE nombre_estado = 'Test RM' AND nombre_municipio = 'Municipio A';
    SET CONSTRAINTS ALL IMMEDIATE;
    IF EXISTS (SELECT 1 FROM conforma WHERE estado_ruta = 'Test RM'
               AND (municipio_ruta <> 'Municipio A2' OR municipio_hito <> 'Municipio A2')) THEN
        RAISE EXCEPTION 'El cambio de nombre del municipio no llegó a la ruta y a sus hitos';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM sirve WHERE rtn = 'RTN-RM' AND nombre_municipio = 'Municipio A2')
       OR NOT EXISTS (SELECT 1 FROM trabaja WHERE rtn = 'RTN-RM' AND nombre_municipio = 'Municipio A2') THEN
        RAISE EXCEPTION 'El cambio de nombre del municipio no llegó a la zona y la adscripción del guía';
    END IF;
END
$$;

/**
 * @brief Revertir exclusivamente el cambio de nombre.
 *
 * @post Los datos originales confirmados en la primera transacción
 * permanecen hasta la limpieza.
 */
ROLLBACK;

/**
 * @brief Limpiar los registros confirmados en la primera transacción.
 *
 * @details Elimina dependencias antes de los registros referenciados y
 * confirma la limpieza.
 *
 * @warning Si se interrumpe esta fase, los datos del primer COMMIT
 * pueden permanecer.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
DECLARE
    v_cuenta integer;
BEGIN
    SELECT id_cuenta INTO v_cuenta FROM cuenta_guia WHERE rtn = 'RTN-RM';
    DELETE FROM sirve WHERE rtn = 'RTN-RM';
    DELETE FROM guia WHERE rtn = 'RTN-RM';
    DELETE FROM cuenta WHERE id_cuenta = v_cuenta;
    DELETE FROM ruta_turistica WHERE nombre_estado = 'Test RM';
    DELETE FROM clasifica WHERE nombre_estado = 'Test RM';
    DELETE FROM registra WHERE nombre_estado = 'Test RM';
    DELETE FROM hito WHERE nombre_estado = 'Test RM';
    DELETE FROM parroquia WHERE nombre_estado = 'Test RM';
    DELETE FROM municipio WHERE nombre_estado = 'Test RM';
    DELETE FROM estado WHERE nombre_estado = 'Test RM';
    DELETE FROM categoria WHERE denominacion = 'Categoría RM';
    DELETE FROM ubicacion_geografica WHERE (latitud, longitud, elevacion) = (1, 1, 1);
    IF EXISTS (SELECT 1 FROM municipio WHERE nombre_estado = 'Test RM') THEN
        RAISE EXCEPTION 'No se eliminaron los datos de la prueba';
    END IF;
END
$$;

/**
 * @brief Confirmar la eliminación de los datos del fixture.
 *
 * @post La limpieza solo es definitiva si este COMMIT concluye
 * correctamente.
 */
COMMIT;
\echo 'OK: renombrar-municipio (HU-33.3, RR-111 y RR-117 con datos confirmados)'