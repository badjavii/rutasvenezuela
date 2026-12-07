-- ============================================================
/**
 * @file database/05_datos/patrimonio-anclajes-3d.sql
 *
 * @author Javier Otero
 *
 * @brief Carga recursos y anclajes tridimensionales para demostrar
 * HU-02.
 *
 * @spec SDD-TP-04
 *
 * @dataset Un recurso glTF, tres puntos geoespaciales, tres
 * proyecciones y un hipervínculo.
 *
 * @source Modelo y ubicaciones de demostración; los puntos no acreditan
 * la existencia de instalaciones reales.
 *
 * @dependencies patrimonio-hitos.sql: Centro histórico y Galería
 * cultural de demostración; web/public/models/demo.gltf: recurso
 * servido por la aplicación.
 *
 * @tables recurso_3d, punto_geoespacial, proyecta, punto_hipervinculo
 *
 * @pre Ejecutar mediante build.sql después de crear las tablas, claves,
 * reglas y privilegios, y de cargar los conjuntos de datos requeridos.
 *
 * @details El mismo recurso se reutiliza con distintas orientaciones,
 * radios y escalas. Dos puntos pertenecen al centro histórico y uno a
 * Chacao. La consulta de proximidad evalúa los puntos, no el centro del
 * hito; el criterio horizontal de HU-02 reside en la fase 03.
 *
 * @transaction Las sentencias participan en la transacción de
 * construcción. La carga no inserta cuentas. El recurso se referencia
 * por ID explícito y los puntos por la clave completa del hito y sus
 * coordenadas.
 *
 * @note ON CONFLICT DO NOTHING omite conflictos; no sincroniza cambios
 * sobre registros preexistentes ni verifica el contenido del archivo
 * glTF.
 *
 * @see specs/territory-heritage/patrimonio-anclajes-3d/spec.md
 *
 * @see database/05_datos/patrimonio-hitos.sql
 *
 * @see database/03_reglas/patrimonio-anclajes-3d.sql
 *
 * @see web/public/models/demo.gltf
 *
 * @see database/build.sql
 */
-- ============================================================

/**
 * @brief Configura la resolución de nombres en la sesión de
 * construcción.
 *
 * @details Prioriza rutasvzla para las referencias no calificadas de
 * este archivo. Los demás esquemas mantienen el orden explícito de la
 * sentencia.
 *
 * @warning La creación de objetos en los esquemas de búsqueda debe
 * limitarse a roles de confianza. Este SET no modifica el search_path
 * propio de las rutinas.
 *
 * @see database/build.sql
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Registrar el recurso tridimensional compartido.
 *
 * @details El identificador 900001 referencia una malla de formato
 * gltf, versión 2.0 y tamaño declarado de 0.01 MB. La ruta
 * /models/demo.gltf corresponde al recurso web de demostración; la
 * sentencia solo guarda sus metadatos, no carga ni verifica el archivo
 * binario.
 *
 * Si el identificador ya existe, ON CONFLICT conserva el registro
 * previo.
 *
 * @see recurso_3d
 *
 * @see web/public/models/demo.gltf
 */
INSERT INTO recurso_3d (id_recurso,formato,version,tamano_mb,ruta_almacenamiento,descripcion)
VALUES (900001,'gltf','2.0',0.01,'/models/demo.gltf','Malla tridimensional ficticia para demostración')
ON CONFLICT DO NOTHING;

/**
 * @brief Registrar los tres puntos geoespaciales de proyección.
 *
 * @details Se crean dos puntos en el Centro histórico y uno en la
 * Galería cultural. Cada punto se identifica por la clave completa del
 * hito, latitud, longitud y altitud respecto al suelo. Los puntos del
 * centro histórico tienen coordenadas y parámetros de orientación
 * diferentes.
 *
 * Los radios de activación son 25, 15 y 20, respectivamente, y las
 * escalas son 1, 0.8 y 1. La consulta HU-02 compara la distancia
 * horizontal con el radio particular de cada punto; no utiliza la
 * elevación como componente de esa distancia.
 *
 * @see punto_geoespacial
 *
 * @see fn_recursos_3d_cercanos
 *
 * @see fn_distancia_horizontal_m
 */
INSERT INTO punto_geoespacial VALUES
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506100,-66.914500,2,30,0,0,25,1),
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506150,-66.914500,3,60,15,0,15,0.8),
 ('Miranda','Chacao','Chacao','Galería cultural de demostración',10.495400,-66.853000,2,0,0,0,20,1)
ON CONFLICT DO NOTHING;

/**
 * @brief Asociar los puntos con el recurso tridimensional.
 *
 * @details Las tres filas de proyecta reutilizan el recurso 900001. La
 * clave del punto incluye las coordenadas y la altitud respecto al
 * suelo; por ello los dos puntos del mismo hito se mantienen como
 * proyecciones distintas.
 *
 * La reutilización evita duplicar el registro de metadatos del recurso.
 * No altera el archivo del modelo ni sus parámetros de proyección.
 *
 * @see proyecta
 *
 * @see recurso_3d
 *
 * @see punto_geoespacial
 */
INSERT INTO proyecta VALUES
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506100,-66.914500,2,900001),
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506150,-66.914500,3,900001),
 ('Miranda','Chacao','Chacao','Galería cultural de demostración',10.495400,-66.853000,2,900001)
ON CONFLICT DO NOTHING;

/**
 * @brief Registrar un hipervínculo de demostración.
 *
 * @details Solo el primer punto del centro histórico recibe
 * https://example.org, dominio de ejemplo. La asociación usa la clave
 * completa del punto y no la del recurso, por lo que los demás anclajes
 * no heredan automáticamente este vínculo.
 *
 * La consulta de proximidad puede devolver puntos sin hipervínculos. No
 * se valida la disponibilidad del sitio en esta carga.
 *
 * @see punto_hipervinculo
 *
 * @see v_punto_hipervinculos
 */
INSERT INTO punto_hipervinculo VALUES
 ('Distrito Capital','Libertador','Catedral','Centro histórico de demostración',10.506100,-66.914500,2,'https://example.org')
ON CONFLICT DO NOTHING;