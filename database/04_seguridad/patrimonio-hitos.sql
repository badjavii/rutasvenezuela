-- ============================================================
/**
 * @file database/04_seguridad/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de patrimonio hitos.
 * @spec SDD-TP-06
 * @role rol_administrador, rol_visitante
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- 04_seguridad/patrimonio-hitos.sql
-- Responsable: Javier Otero

-- Solo el administrador puede invocar estas operaciones públicas.
/**
 * @brief Fija la resolución de nombres de las firmas en esta sesión.
 * @warning Los esquemas de búsqueda deben restringir CREATE a roles de confianza.
 */
SET search_path TO rutasvzla, pg_catalog;

/**
 * @brief Autoriza la invocación de sp_registrar_categoria a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_categoria
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_categoria(VARCHAR) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_modificar_categoria a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_categoria
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_categoria(VARCHAR,VARCHAR) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_eliminar_categoria a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_categoria
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_categoria(VARCHAR) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_registrar_hito a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_hito
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,BOOLEAN,VARCHAR,NUMERIC,NUMERIC,NUMERIC,NUMERIC,VARCHAR[],JSONB,JSONB) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_modificar_hito a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_modificar_hito
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,BOOLEAN,VARCHAR,NUMERIC,NUMERIC,NUMERIC,NUMERIC,VARCHAR[],JSONB,JSONB) TO rol_administrador;
/**
 * @brief Autoriza la invocación de sp_eliminar_hito a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_eliminar_hito
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_categorias a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_categorias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_categorias() TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_hitos a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_hitos
 */
GRANT EXECUTE ON FUNCTION fn_consultar_hitos() TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_hito a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_hito
 */
GRANT EXECUTE ON FUNCTION fn_consultar_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_ficha_hito a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La ficha filtra las rutas mediante fn_ruta_visible.
 * @see fn_ficha_hito
 */
GRANT EXECUTE ON FUNCTION fn_ficha_hito(VARCHAR,VARCHAR,VARCHAR,VARCHAR) TO rol_visitante;
