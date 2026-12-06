-- ============================================================
/**
 * @file database/04_seguridad/instituciones-entes.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de instituciones entes.
 * @spec SDD-TP-03
 * @role PUBLIC, rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- HU-31. Solo el administrador accede al contrato de operaciones.
/**
 * @brief Retira ALL sobre fn_hash_contrasena_ente, fn_reemplazar_competencias de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_hash_contrasena_ente
 * @see fn_reemplazar_competencias
 */
REVOKE ALL ON FUNCTION fn_hash_contrasena_ente(TEXT),fn_reemplazar_competencias(VARCHAR,JSONB) FROM PUBLIC;
/**
 * @brief Retira ALL sobre sp_registrar_ente, sp_modificar_ente, sp_eliminar_ente de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see sp_registrar_ente
 * @see sp_modificar_ente
 * @see sp_eliminar_ente
 */
REVOKE ALL ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) FROM PUBLIC;
/**
 * @brief Retira ALL sobre fn_consultar_entes, fn_consultar_competencias de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada al rol PUBLIC. No revoca automáticamente otros
 * permisos obtenidos por membresía.
 * @see fn_consultar_entes
 * @see fn_consultar_competencias
 */
REVOKE ALL ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_ente, sp_modificar_ente, sp_eliminar_ente a
 * rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_registrar_ente
 * @see sp_modificar_ente
 * @see sp_eliminar_ente
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) TO rol_administrador;
/**
 * @brief Autoriza la invocación de fn_consultar_entes, fn_consultar_competencias a
 * rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_consultar_entes
 * @see fn_consultar_competencias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) TO rol_administrador;
