-- ============================================================
/**
 * @file database/tests/datos-demostracion.sql
 * @brief Disponibilidad de los datos persistentes de demostración.
 * @spec SDD-TP-06, SDD-TP-07
 * @test Disponibilidad de los datos persistentes de demostración.
 * @scenario Inspecciona los registros existentes después de cargar el conjunto de
 * demostración.
 * @expected El catálogo y los registros requeridos por la defensa existen según las
 * comprobaciones.
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 0 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Contrato de carga del catálogo territorial y patrimonio (modo demostración).
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM (VALUES ('Distrito Capital','Libertador'),
        ('Miranda','Chacao'),
        ('Miranda','Baruta'),
        ('Miranda','Sucre'),
        ('Miranda','Brión'),
        ('Mérida','Libertador'),
        ('Zulia','Maracaibo'),
        ('Carabobo','Valencia'),
        ('Lara','Iribarren'),
        ('Falcón','Miranda')) AS esperado(estado, municipio)
        WHERE NOT EXISTS (SELECT 1 FROM municipio m WHERE m.nombre_estado=esperado.estado AND m.nombre_municipio=esperado.municipio)) THEN
        RAISE EXCEPTION 'Falta un municipio requerido para movilidad';
    END IF;
    IF (SELECT count(*) FROM hito WHERE descripcion='Registro ficticio para demostrar las funciones de RutasVenezuela.') <> 10 THEN
        RAISE EXCEPTION 'Faltan hitos de demostración';
    END IF;
    IF EXISTS (SELECT 1 FROM hito h WHERE h.descripcion='Registro ficticio para demostrar las funciones de RutasVenezuela.' AND (NOT EXISTS (SELECT 1 FROM registra r WHERE (r.nombre_estado,r.nombre_municipio,r.nombre_parroquia,r.nombre_hito)=(h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito)) OR NOT EXISTS (SELECT 1 FROM clasifica c WHERE (c.nombre_estado,c.nombre_municipio,c.nombre_parroquia,c.nombre_hito)=(h.nombre_estado,h.nombre_municipio,h.nombre_parroquia,h.nombre_hito)))) THEN
        RAISE EXCEPTION 'Hito de demostración sin ubicación o categoría';
    END IF;
END $$;
ROLLBACK;
\echo 'OK: datos de demostración'

-- Verificar asociaciones del recurso de demostración sin alterar los fixtures.
DO $$
BEGIN
    IF (SELECT count(*) FROM rutasvzla.proyecta WHERE id_recurso=900001) <> 3
       OR NOT EXISTS (SELECT 1 FROM rutasvzla.recurso_3d WHERE id_recurso=900001 AND ruta_almacenamiento='/models/demo.gltf') THEN
        RAISE EXCEPTION 'HU-02: datos iniciales de anclajes incompletos';
    END IF;
END $$;

-- Verificar los escenarios propios de defensa.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN
    IF (SELECT count(*) FROM ente_publico WHERE rif_institucional LIKE 'DEMO-J-%') <> 5
       OR (SELECT count(*) FROM cuenta_ente_publico WHERE rif_institucional LIKE 'DEMO-J-%') <> 5
       OR (SELECT count(*) FROM competencia WHERE rif_institucional LIKE 'DEMO-J-%') <> 8 THEN
        RAISE EXCEPTION 'Datos de instituciones incompletos';
    END IF;
    IF (SELECT count(*) FROM incidencia WHERE narrativa_evento LIKE 'DEMO-J: %') <> 5
       OR (SELECT count(DISTINCT i.estado_operativo) FROM incidencia i WHERE narrativa_evento LIKE 'DEMO-J: %') <> 5 THEN
        RAISE EXCEPTION 'Datos de incidencias incompletos';
    END IF;
    IF (SELECT count(*) FROM evaluacion_experiencia WHERE codigo_resena LIKE 'DEMO-J-%') <> 5
       OR (SELECT count(*) FROM evaluacion_experiencia WHERE codigo_resena LIKE 'DEMO-J-%' AND NOT recorrido_verificado) <> 1 THEN
        RAISE EXCEPTION 'Datos de evaluaciones incompletos';
    END IF;
END $$;
ROLLBACK;
