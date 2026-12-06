-- ============================================================
/**
 * @file database/tests/renombrar-municipio.sql
 * @brief Regresión de la propagación de cambios de nombre municipal.
 * @spec SDD-TP-07, SDD-MR-04
 * @test Regresión de la propagación de cambios de nombre municipal.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las referencias y las relaciones dependientes conservan su coherencia tras la
 * actualización.
 * @restriction RR-111, RR-117
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Renombrar un municipio con rutas, hitos y guías (HU-33.3), con los datos ya
-- confirmados, como ocurre en el sistema.
-- Por qué no va en una transacción con ROLLBACK, como las demás pruebas: el cambio
-- llega a conforma por dos caminos (municipio → ruta_turistica → conforma y
-- municipio → parroquia → hito → conforma). Cuando la fila de conforma se creó en la
-- misma transacción, PostgreSQL vuelve a revisar fk_conforma_hito tras el primer
-- camino, antes de que llegue el segundo, y la rechaza. Con la fila ya confirmada,
-- esa revisión no se hace porque la clave hacia hito no cambió en ese paso.
-- Primera transacción: crea y confirma los datos. Segunda: renombra y verifica, y
-- termina en ROLLBACK. Tercera: elimina los datos confirmados. Si la prueba falla en
-- medio, los datos quedan en la base; build.sql la reconstruye desde cero.

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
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

COMMIT;

BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

DO $$
BEGIN
    -- HU-33.3: renombrar el municipio se acepta. ON UPDATE CASCADE cambia el
    -- municipio de la ruta y, por parroquia → hito → conforma, el del hito, en pasos
    -- distintos; RR-111 lo ve consistente al confirmar. También cambia la zona del
    -- guía (trabaja) y su adscripción (sirve) en pasos distintos; RR-117 lo ve
    -- consistente al confirmar.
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

ROLLBACK;

-- Eliminar los datos confirmados. Se elimina primero lo que impide eliminar lo demás
-- (ON DELETE RESTRICT), como lo harían las rutinas de eliminar.
BEGIN;
-- Preparar el contexto de permisos de prueba: rv_owner.
SET LOCAL ROLE rv_owner;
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

COMMIT;
\echo 'OK: renombrar-municipio (HU-33.3, RR-111 y RR-117 con datos confirmados)'
