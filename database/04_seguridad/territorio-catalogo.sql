-- ============================================================
/**
 * @file database/04_seguridad/territorio-catalogo.sql
 *
 * @author Javier Otero
 *
 * @brief Restringe la administración de estados, municipios y parroquias a
 * rol_administrador.
 *
 * @spec SDD-TP-07
 *
 * @role PUBLIC, rol_administrador
 *
 * @privileges
 * rol_administrador:
 * 1. sp_registrar_estado
 * 2. sp_modificar_estado
 * 3. sp_eliminar_estado
 * 4. fn_consultar_estados
 * 5. sp_registrar_municipio
 * 6. sp_modificar_municipio
 * 7. sp_eliminar_municipio
 * 8. fn_consultar_municipios
 * 9. sp_registrar_parroquia
 * 10. sp_modificar_parroquia
 * 11. sp_eliminar_parroquia
 * 12. fn_consultar_parroquias
 *
 * @pre Los roles y las firmas de las rutinas de la fase 03 deben existir. El
 * contexto de construcción debe resolver las firmas en rutasvzla.
 *
 * @details HU-12, HU-33 y HU-34 corresponden al mantenimiento del catálogo
 * territorial. Las rutinas comprueban fn_administrador_actual() antes de
 * consultar o modificar los registros.
 *
 * @security EXECUTE habilita la invocación de la firma, no SELECT ni
 * escrituras directas sobre tablas. Las claves primarias y foráneas de la
 * jerarquía territorial, así como las acciones referenciales definidas en la
 * fase 02, conservan la autoridad sobre las operaciones. No se conceden
 * permisos directos sobre las tablas.
 *
 * @note REVOKE ALL FROM PUBLIC retira la concesión pública de las firmas
 * indicadas, sin cancelar privilegios independientes o adquiridos por
 * membresía.
 *
 * @see specs/territory-heritage/territorio-catalogo/spec.md
 *
 * @see database/03_reglas/territorio-catalogo.sql
 *
 * @see docs/development/security.md
 *
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Registrar un estado del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite incorporar un estado al catálogo territorial. Las
 * restricciones de clave y las referencias jerárquicas aplicables se
 * verifican en el gestor.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_registrar_estado
 */
REVOKE ALL ON PROCEDURE sp_registrar_estado(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_estado(VARCHAR) TO rol_administrador;

/**
 * @brief Modificar la clave de un estado.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite sustituir la clave anterior por la nueva del estado. Las
 * acciones referenciales de las claves foráneas determinan la propagación del
 * cambio.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_modificar_estado
 */
REVOKE ALL ON PROCEDURE sp_modificar_estado(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_estado(VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Eliminar un estado del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite solicitar la eliminación del estado identificado. No
 * permite ignorar las dependencias que impidan la baja.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_eliminar_estado
 */
REVOKE ALL ON PROCEDURE sp_eliminar_estado(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_estado(VARCHAR) TO rol_administrador;

/**
 * @brief Consultar estados del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Expone el listado administrativo de estados ordenado por nombre.
 * No habilita SELECT directo sobre la relación.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_estados
 */
REVOKE ALL ON FUNCTION fn_consultar_estados() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_estados() TO rol_administrador;

/**
 * @brief Registrar un municipio del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite incorporar un municipio al catálogo territorial. La clave
 * incluye estado. Las restricciones de clave y las referencias jerárquicas
 * aplicables se verifican en el gestor.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_registrar_municipio
 */
REVOKE ALL ON PROCEDURE sp_registrar_municipio(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_municipio(VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Modificar la clave de un municipio.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite sustituir la clave anterior por la nueva del municipio. La
 * clave incluye estado. Las acciones referenciales de las claves foráneas
 * determinan la propagación del cambio.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_modificar_municipio
 */
REVOKE ALL ON PROCEDURE sp_modificar_municipio(VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_municipio(VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Eliminar un municipio del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite solicitar la eliminación del municipio identificado. La
 * clave incluye estado. No permite ignorar las dependencias que impidan la
 * baja.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_eliminar_municipio
 */
REVOKE ALL ON PROCEDURE sp_eliminar_municipio(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_municipio(VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Consultar municipios del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Expone el listado administrativo de municipios filtrado por
 * estado. No habilita SELECT directo sobre la relación.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_municipios
 */
REVOKE ALL ON FUNCTION fn_consultar_municipios(VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_municipios(VARCHAR) TO rol_administrador;

/**
 * @brief Registrar una parroquia del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite incorporar una parroquia al catálogo territorial. La clave
 * incluye estado y municipio. Las restricciones de clave y las referencias
 * jerárquicas aplicables se verifican en el gestor.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_registrar_parroquia
 */
REVOKE ALL ON PROCEDURE sp_registrar_parroquia(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_registrar_parroquia(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Modificar la clave de una parroquia.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite sustituir la clave anterior por la nueva de la parroquia. La
 * clave incluye estado y municipio. Las acciones referenciales de las claves
 * foráneas determinan la propagación del cambio.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_modificar_parroquia
 */
REVOKE ALL ON PROCEDURE sp_modificar_parroquia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_modificar_parroquia(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Eliminar una parroquia del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Permite solicitar la eliminación de la parroquia identificado. La
 * clave incluye estado y municipio. No permite ignorar las dependencias que
 * impidan la baja.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see sp_eliminar_parroquia
 */
REVOKE ALL ON PROCEDURE sp_eliminar_parroquia(VARCHAR, VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_eliminar_parroquia(VARCHAR, VARCHAR, VARCHAR) TO rol_administrador;

/**
 * @brief Consultar parroquias del catálogo.
 *
 * @role PUBLIC, rol_administrador
 *
 * @privilege ALL (revocación a PUBLIC); EXECUTE (concesión a
 * rol_administrador).
 *
 * @details Expone el listado administrativo de parroquias filtrado por estado
 * y municipio. No habilita SELECT directo sobre la relación.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual().
 *
 * @see fn_consultar_parroquias
 */
REVOKE ALL ON FUNCTION fn_consultar_parroquias(VARCHAR, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_consultar_parroquias(VARCHAR, VARCHAR) TO rol_administrador;