-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Separa el acceso administrativo a recursos y anclajes 3D de la
 * consulta de proximidad del visitante.
 * @spec SDD-TP-04
 *
 * @role rol_administrador, PUBLIC, rol_visitante
 *
 * @privileges rol_administrador
 * 1. sp_registrar_recurso_3d(INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT)
 * 2.
 * sp_modificar_recurso_3d(INTEGER,INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT)
 * 3. sp_eliminar_recurso_3d(INTEGER)
 * 4.
 * sp_registrar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,JSONB,INTEGER,TEXT[])
 * 5.
 * sp_modificar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC,JSONB,INTEGER,TEXT[])
 * 6.
 * sp_eliminar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC)
 * 7. fn_consultar_recursos_3d()
 * 8. fn_consultar_usos_recurso_3d(INTEGER)
 * 9. fn_consultar_anclajes(VARCHAR,VARCHAR,VARCHAR,VARCHAR)
 *
 * @privileges rol_visitante
 * 1. fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados.
 *
 * @details HU-13 y HU-14. El administrador mantiene los recursos y
 * puntos geoespaciales. HU-02. El visitante consulta recursos cercanos
 * mediante una función específica.
 *
 * @security Las rutinas administrativas verifican
 * fn_administrador_actual(). La consulta de proximidad verifica la
 * identidad del visitante; no se concede acceso general al catálogo ni a
 * las asociaciones de proyección.
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note fn_distancia_horizontal_m es auxiliar de cálculo y no recibe
 * EXECUTE funcional en este archivo. RR-15 se controla en la fase 03
 * mediante sus comprobaciones y triggers de restricción.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/patrimonio-anclajes-3d.sql
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Resuelve las firmas sin calificación de esquema mediante
 * rutasvzla, pg_catalog. No modifica el search_path definido dentro de
 * las rutinas.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza el registro de un recurso tridimensional.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Recibe el identificador, formato, versión, tamaño, ruta de
 * almacenamiento y descripción del recurso.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_recurso_3d
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_recurso_3d(INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT) TO rol_administrador;

/**
 * @brief Autoriza la modificación de un recurso tridimensional.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Distingue el identificador anterior del nuevo y actualiza los
 * metadatos del recurso. Las relaciones referenciales determinan la
 * propagación del cambio de clave.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_modificar_recurso_3d
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_recurso_3d(INTEGER,INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de un recurso tridimensional.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Recibe el identificador del recurso. Las restricciones
 * referenciales determinan si puede eliminarse cuando existen anclajes
 * que lo utilizan.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_eliminar_recurso_3d
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_recurso_3d(INTEGER) TO rol_administrador;

/**
 * @brief Autoriza el registro de un anclaje geoespacial.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details La clave del hito, el objeto JSONB de parámetros, el recurso
 * y los hipervínculos permiten construir el punto y sus asociaciones.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_anclaje
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,JSONB,INTEGER,TEXT[]) TO rol_administrador;

/**
 * @brief Autoriza la modificación de un anclaje.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details La clave del hito y las coordenadas originales identifican el
 * punto. Los nuevos parámetros, recurso e hipervínculos se procesan en
 * la rutina.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_modificar_anclaje
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC,JSONB,INTEGER,TEXT[]) TO rol_administrador;

/**
 * @brief Autoriza la eliminación de un anclaje.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Identifica el punto mediante la clave del hito, latitud,
 * longitud y altitud respecto al suelo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_eliminar_anclaje
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC) TO rol_administrador;

/**
 * @brief Autoriza la consulta del catálogo de recursos.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Recupera los registros del catálogo de recursos
 * tridimensionales para el mantenimiento administrativo.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_recursos_3d
 */
GRANT EXECUTE ON FUNCTION fn_consultar_recursos_3d() TO rol_administrador;

/**
 * @brief Autoriza la consulta de usos de un recurso.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Recibe el identificador del recurso y recupera en JSONB las
 * asociaciones de proyección que lo utilizan.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_usos_recurso_3d
 */
GRANT EXECUTE ON FUNCTION fn_consultar_usos_recurso_3d(INTEGER) TO rol_administrador;

/**
 * @brief Autoriza la consulta de anclajes de un hito.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details La clave natural del hito delimita la consulta de puntos,
 * recursos e hipervínculos asociados.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_anclajes
 */
GRANT EXECUTE ON FUNCTION fn_consultar_anclajes(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;

/**
 * @brief Retira la ejecución pública del cálculo de distancia
 * horizontal.
 *
 * @role PUBLIC
 *
 * @privilege ALL (REVOKE)
 *
 * @details fn_distancia_horizontal_m() realiza el cálculo geométrico
 * utilizado por la consulta de proximidad. La operación matemática es
 * auxiliar y no constituye una consulta funcional independiente.
 *
 * @security No se concede EXECUTE a los actores en este archivo. El
 * acceso al cálculo se produce mediante las rutinas que lo utilizan.
 *
 * @see fn_distancia_horizontal_m
 * @see fn_recursos_3d_cercanos
 */
REVOKE ALL ON FUNCTION fn_distancia_horizontal_m(NUMERIC,NUMERIC,NUMERIC,NUMERIC) FROM PUBLIC;

/**
 * @brief Autoriza la consulta de recursos 3D próximos a la posición del
 * visitante.
 *
 * @role PUBLIC, rol_visitante
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_visitante)
 *
 * @details Los argumentos numéricos representan latitud, longitud y
 * elevación de la posición actual. La elevación se valida, pero el
 * filtro utiliza la distancia horizontal hasta cada punto y su propio
 * radio de activación. Devuelve los recursos e hipervínculos asociados,
 * ordenados por distancia.
 *
 * @security La consulta verifica la identidad del visitante. No otorga
 * SELECT sobre punto_geoespacial, proyecta ni recurso_3d, ni permite
 * registrar o modificar anclajes.
 *
 * @see fn_recursos_3d_cercanos
 */
REVOKE ALL ON FUNCTION fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC) TO rol_visitante;