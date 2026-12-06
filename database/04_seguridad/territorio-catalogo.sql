-- ============================================================
/**
 * @file database/04_seguridad/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Permisos de ejecución de territorio catalogo.
 * @spec SDD-TP-07
 * @role PUBLIC, rol_administrador
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- HU-12, HU-33 y HU-34. Solo el rol de administrador ejecuta las rutinas.
/**
 * @brief Retira ALL sobre sp_registrar_estado de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_registrar_estado
 */
REVOKE ALL ON PROCEDURE sp_registrar_estado(VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_estado a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_registrar_estado
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_estado(VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_estado de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_modificar_estado
 */
REVOKE ALL ON PROCEDURE sp_modificar_estado(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_estado a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_modificar_estado
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_estado(VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_estado de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_eliminar_estado
 */
REVOKE ALL ON PROCEDURE sp_eliminar_estado(VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_estado a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_eliminar_estado
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_estado(VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_estados de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_estados
 */
REVOKE ALL ON FUNCTION fn_consultar_estados() FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_estados a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see fn_consultar_estados
 */
GRANT EXECUTE ON FUNCTION fn_consultar_estados() TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_registrar_municipio de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_registrar_municipio
 */
REVOKE ALL ON PROCEDURE sp_registrar_municipio(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_municipio a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_registrar_municipio
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_municipio(VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_municipio de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_modificar_municipio
 */
REVOKE ALL ON PROCEDURE sp_modificar_municipio(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_municipio a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_modificar_municipio
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_municipio(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_municipio de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_eliminar_municipio
 */
REVOKE ALL ON PROCEDURE sp_eliminar_municipio(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_municipio a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_eliminar_municipio
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_municipio(VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_municipios de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_municipios
 */
REVOKE ALL ON FUNCTION fn_consultar_municipios(VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_municipios a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see fn_consultar_municipios
 */
GRANT EXECUTE ON FUNCTION fn_consultar_municipios(VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_registrar_parroquia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_registrar_parroquia
 */
REVOKE ALL ON PROCEDURE sp_registrar_parroquia(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_registrar_parroquia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_registrar_parroquia
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_parroquia(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_modificar_parroquia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_modificar_parroquia
 */
REVOKE ALL ON PROCEDURE sp_modificar_parroquia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_modificar_parroquia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_modificar_parroquia
 */
GRANT EXECUTE ON PROCEDURE sp_modificar_parroquia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre sp_eliminar_parroquia de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see sp_eliminar_parroquia
 */
REVOKE ALL ON PROCEDURE sp_eliminar_parroquia(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de sp_eliminar_parroquia a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see sp_eliminar_parroquia
 */
GRANT EXECUTE ON PROCEDURE sp_eliminar_parroquia(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;
/**
 * @brief Retira ALL sobre fn_consultar_parroquias de PUBLIC.
 * @role PUBLIC
 * @privilege ALL
 * @security Elimina la concesión indicada a PUBLIC. No revoca otros permisos obtenidos por
 * membresía.
 * @see fn_consultar_parroquias
 */
REVOKE ALL ON FUNCTION fn_consultar_parroquias(VARCHAR, VARCHAR) FROM PUBLIC;
/**
 * @brief Autoriza la invocación de fn_consultar_parroquias a rol_administrador.
 * @role rol_administrador
 * @privilege EXECUTE
 * @details Administración de los objetos de la capacidad.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note Las rutinas comprueban fn_administrador_actual antes de ejecutar la operación.
 * @see fn_consultar_parroquias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_parroquias(VARCHAR, VARCHAR) TO rol_administrador;
