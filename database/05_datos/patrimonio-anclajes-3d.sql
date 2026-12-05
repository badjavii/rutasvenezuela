-- ============================================================
/**
 * @file database/05_datos/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Recurso glTF local y puntos de anclaje ficticios de HU-02.
 * @note Se cargan después de los hitos. No crean cuentas de otros integrantes.
 */
-- ============================================================
SET search_path TO rutasvzla, pg_catalog;

-- El archivo de demostración se distribuye en web/public/models/demo.gltf.
INSERT INTO recurso_3d (id_recurso,formato,version,tamano_mb,ruta_almacenamiento,descripcion)
VALUES (900001,'gltf','2.0',0.01,'/models/demo.gltf','Malla tridimensional ficticia para demostración')
ON CONFLICT DO NOTHING;

-- Dos puntos cercanos al centro histórico y uno en Chacao.
INSERT INTO punto_geoespacial VALUES
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506100,-66.914500,2,30,0,0,25,1),
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506150,-66.914500,3,60,15,0,15,0.8),
 ('Miranda','Chacao','Chacao','Galería cultural de demostración',10.495400,-66.853000,2,0,0,0,20,1)
ON CONFLICT DO NOTHING;

-- Reutilizar un mismo recurso conservando la clave completa de cada punto.
INSERT INTO proyecta VALUES
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506100,-66.914500,2,900001),
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506150,-66.914500,3,900001),
 ('Miranda','Chacao','Chacao','Galería cultural de demostración',10.495400,-66.853000,2,900001)
ON CONFLICT DO NOTHING;

INSERT INTO punto_hipervinculo VALUES
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506100,-66.914500,2,'https://example.org')
ON CONFLICT DO NOTHING;
