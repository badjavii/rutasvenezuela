-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de patrimonio anclajes 3d.
 * @spec SDD-TP-04
 * @role rol_administrador, PUBLIC, rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/patrimonio-anclajes-3d.sql
-- Responsable: Javier Otero

-- Administración: rol_administrador. Proximidad HU-02: rol_visitante.
/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la invocación de sp_registrar_recurso_3d a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_recurso_3d
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_recurso_3d(INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_modificar_recurso_3d a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_recurso_3d
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_recurso_3d(INTEGER,INTEGER,VARCHAR,VARCHAR,NUMERIC,TEXT,TEXT) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_eliminar_recurso_3d a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_recurso_3d
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_recurso_3d(INTEGER) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_registrar_anclaje a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_anclaje
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,JSONB,INTEGER,TEXT[]) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_modificar_anclaje a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_anclaje
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC,JSONB,INTEGER,TEXT[]) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_eliminar_anclaje a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_anclaje
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_anclaje(VARCHAR,VARCHAR,VARCHAR,VARCHAR,NUMERIC,NUMERIC,NUMERIC) TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_recursos_3d a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_recursos_3d
 */
GRANT EXECUTE ON FUNCTION fn_consultar_recursos_3d() TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_usos_recurso_3d a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_usos_recurso_3d
 */
GRANT EXECUTE ON FUNCTION fn_consultar_usos_recurso_3d(INTEGER) TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_anclajes a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_anclajes
 */
GRANT EXECUTE ON FUNCTION fn_consultar_anclajes(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;

-- HU-02: consultar recursos cercanos sin acceso directo a las tablas.
/**
 * @brief Retira ALL sobre fn_distancia_horizontal_m de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_distancia_horizontal_m
 */
REVOKE ALL ON FUNCTION fn_distancia_horizontal_m(NUMERIC,NUMERIC,NUMERIC,NUMERIC) FROM PUBLIC;
/**
 * @brief Retira ALL sobre fn_recursos_3d_cercanos de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_recursos_3d_cercanos
 */
REVOKE ALL ON FUNCTION fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_recursos_3d_cercanos a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_recursos_3d_cercanos
 */
GRANT EXECUTE ON FUNCTION fn_recursos_3d_cercanos(NUMERIC,NUMERIC,NUMERIC) TO rol_visitante;
