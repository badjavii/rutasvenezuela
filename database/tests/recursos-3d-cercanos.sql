-- ============================================================
/**
 * @file database/tests/recursos-3d-cercanos.sql
 * @author Javier Otero
 * @brief Consulta de recursos tridimensionales cercanos.
 * @spec SDD-TP-04
 * @test Consulta de recursos tridimensionales cercanos.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected La selección por cercanía y las comprobaciones asociadas producen los resultados
 * esperados.
 * @fixture fixtures/hitos-prueba.sql
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path TO rutasvzla, pg_catalog;

-- Preparación: hito, visitante y tres puntos con radios distintos.
INSERT INTO estado VALUES ('TEST HU02');
INSERT INTO municipio VALUES ('TEST HU02','M');
\ir fixtures/hitos-prueba.sql
SELECT pg_temp.crear_hitos('TEST HU02','M','P','H1');
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS visitor_id \gset
INSERT INTO visitante VALUES ('TEST-HU02-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante VALUES ('TEST-HU02-V',:visitor_id);
INSERT INTO cuenta(contrasena) VALUES ('fixture') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('TEST-HU02-A','hu02@example.org');
INSERT INTO cuenta_administrador VALUES ('TEST-HU02-A',:admin_id);
INSERT INTO recurso_3d VALUES (920001,'gltf','2.0',1,'/models/demo.gltf','Modelo de prueba');
INSERT INTO punto_geoespacial VALUES
 ('TEST HU02','M','P','H1',0,0,2,30,-10,45,10,1),
 ('TEST HU02','M','P','H1',0,0.000090,3,0,0,0,11,2),
 ('TEST HU02','M','P','H1',0,0.000090,4,0,0,0,9,1),
 ('TEST HU02','M','P','H1',0,-179.999950,0,0,0,0,20,1);
INSERT INTO proyecta SELECT nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito,latitud,longitud,altitud_respecto_suelo,920001 FROM punto_geoespacial WHERE nombre_estado='TEST HU02';
INSERT INTO punto_hipervinculo VALUES
 ('TEST HU02','M','P','H1',0,0,2,'https://example.org/a'),
 ('TEST HU02','M','P','H1',0,0,2,'https://example.org/b');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
RESET ROLE;
SET SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', :'visitor_id', true);

-- Ejecución y aserciones: orden, radio propio, formato y parámetros.
DO $$
DECLARE
    v_result JSONB;
BEGIN
    v_result := fn_recursos_3d_cercanos(0,0,850);
    IF jsonb_array_length(v_result) <> 2
       OR (v_result->0->>'distancia_m')::numeric <> 0
       OR (v_result->1->>'distancia_m')::numeric NOT BETWEEN 10 AND 10.02
       OR (v_result->0->>'altitud_respecto_suelo')::numeric <> 2
       OR (v_result->0->>'azimut')::numeric <> 30
       OR (v_result->0->>'inclinacion')::numeric <> -10
       OR (v_result->0->>'rotacion')::numeric <> 45
       OR (v_result->1->>'escala_visualizacion')::numeric <> 2
       OR v_result->0->'recurso'->>'formato' IS DISTINCT FROM 'gltf'
       OR v_result->0->'recurso'->>'ruta_almacenamiento' IS DISTINCT FROM '/models/demo.gltf'
       OR jsonb_array_length(v_result->0->'hipervinculos') <> 2
       OR v_result->1->'hipervinculos' IS DISTINCT FROM '[]'::jsonb THEN
        RAISE EXCEPTION 'HU-02: resultado inesperado: %',v_result;
    END IF;
    IF fn_recursos_3d_cercanos(30,30,0) IS DISTINCT FROM '[]'::jsonb THEN
        RAISE EXCEPTION 'HU-02: esperaba lista vacía';
    END IF;
    -- Cruce del antimeridiano: no calcular diferencia cartesiana en grados.
    IF jsonb_array_length(fn_recursos_3d_cercanos(0,179.999950,0)) <> 1 THEN
        RAISE EXCEPTION 'HU-02: distancia incorrecta en antimeridiano';
    END IF;
END $$;

-- Coordenadas inválidas y sesión ausente deben rechazarse.
DO $$
BEGIN
    BEGIN
        PERFORM fn_recursos_3d_cercanos(91,0,0);
        RAISE EXCEPTION 'Aceptó latitud inválida';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    BEGIN
        PERFORM fn_recursos_3d_cercanos(0,0,NULL);
        RAISE EXCEPTION 'Aceptó elevación nula';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
END $$;
SELECT set_config('app.id_cuenta','',true);
DO $$
BEGIN
    BEGIN
        PERFORM fn_recursos_3d_cercanos(0,0,0);
        RAISE EXCEPTION 'Aceptó identidad ausente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;
SET SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);
DO $$
BEGIN
    BEGIN
        PERFORM fn_recursos_3d_cercanos(0,0,0);
        RAISE EXCEPTION 'Concedió HU-02 al administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
END $$;
RESET SESSION AUTHORIZATION;
ROLLBACK;
