-- ============================================================
/**
 * @file database/04_seguridad/instituciones-entes.sql
 * @author Javier Otero
 * @brief Delimita el acceso administrativo al catálogo de entes
 * públicos, sus cuentas y competencias territoriales.
 * @spec SDD-TP-03
 *
 * @role PUBLIC, rol_administrador
 *
 * @privileges rol_administrador
 * 1.
 * sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB)
 * 2.
 * sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB)
 * 3. sp_eliminar_ente(VARCHAR)
 * 4. fn_consultar_entes()
 * 5. fn_consultar_competencias(VARCHAR)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados. La sesión de construcción debe resolver las firmas no
 * calificadas en rutasvzla.
 *
 * @details HU-31. Distingue las operaciones de mantenimiento de las
 * consultas de instituciones y competencias. Los auxiliares de
 * contraseña y reemplazo de competencias no forman parte del contrato
 * funcional.
 *
 * @security Las rutinas administrativas verifican la cuenta actual. Se
 * retira el acceso público tanto a las rutinas funcionales como a los
 * auxiliares internos.
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note Los roles institucionales no reciben en este archivo permiso
 * para administrar el catálogo de entes. Sus operaciones funcionales se
 * autorizan en otras capacidades.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/instituciones-entes.sql
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Retira la ejecución pública de los auxiliares de administración
 * institucional.
 *
 * @role PUBLIC
 *
 * @privilege ALL (REVOKE)
 *
 * @details fn_hash_contrasena_ente() prepara el hash de la contraseña y
 * fn_reemplazar_competencias() modifica las asociaciones territoriales.
 * Se utilizan desde las rutinas administrativas, sin una concesión
 * funcional directa en este archivo.
 *
 * @security La revocación evita habilitar estos auxiliares mediante
 * PUBLIC. Su ejecución interna depende de los privilegios del contexto
 * de la rutina que los invoca.
 *
 * @see fn_hash_contrasena_ente
 * @see fn_reemplazar_competencias
 */
REVOKE ALL ON FUNCTION fn_hash_contrasena_ente(TEXT),fn_reemplazar_competencias(VARCHAR,JSONB) FROM PUBLIC;

/**
 * @brief Retira la ejecución pública de las operaciones de mantenimiento
 * de entes.
 *
 * @role PUBLIC
 *
 * @privilege ALL (REVOKE)
 *
 * @details Comprende las firmas de alta, modificación y eliminación. Las
 * concesiones al administrador se establecen posteriormente, sin alterar
 * el orden de ejecución original.
 *
 * @see sp_registrar_ente
 * @see sp_modificar_ente
 * @see sp_eliminar_ente
 */
REVOKE ALL ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) FROM PUBLIC;

/**
 * @brief Retira la ejecución pública de las consultas administrativas.
 *
 * @role PUBLIC
 *
 * @privilege ALL (REVOKE)
 *
 * @details Abarca la consulta del catálogo institucional y de la
 * competencia de una institución identificada por su RIF.
 *
 * @see fn_consultar_entes
 * @see fn_consultar_competencias
 */
REVOKE ALL ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) FROM PUBLIC;

/**
 * @brief Autoriza el mantenimiento de instituciones y cuentas.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details Permite registrar un ente con sus datos, contraseña y
 * competencias; modificar los datos de un ente existente; y solicitar su
 * eliminación. Las operaciones se someten a las restricciones
 * referenciales y de negocio.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see sp_registrar_ente
 * @see sp_modificar_ente
 * @see sp_eliminar_ente
 */
GRANT EXECUTE ON PROCEDURE sp_registrar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_modificar_ente(VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,VARCHAR,TEXT,JSONB),sp_eliminar_ente(VARCHAR) TO rol_administrador;

/**
 * @brief Autoriza la consulta de instituciones y sus competencias.
 *
 * @role rol_administrador
 *
 * @privilege EXECUTE
 *
 * @details fn_consultar_entes() recupera el catálogo institucional y
 * fn_consultar_competencias() permite recuperar los territorios
 * asociados al RIF solicitado. Son consultas administrativas, distintas
 * de las consultas de competencia del ente de la sesión.
 *
 * @security La rutina comprueba la identidad administrativa mediante
 * fn_administrador_actual(). Las restricciones y los triggers de la fase
 * 03 conservan la autoridad sobre el estado de los datos.
 *
 * @see fn_consultar_entes
 * @see fn_consultar_competencias
 */
GRANT EXECUTE ON FUNCTION fn_consultar_entes(),fn_consultar_competencias(VARCHAR) TO rol_administrador;