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
