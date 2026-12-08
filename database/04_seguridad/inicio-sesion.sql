-- ============================================================
/**
 * @file database/04_seguridad/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Establece el contrato de ejecución de la autenticación y del
 * ciclo de vida de las sesiones por dispositivo.
 * @spec SDD-AC-01
 *
 * @role PUBLIC, rol_autenticacion
 *
 * @privileges rol_autenticacion
 * 1. fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR)
 * 2. fn_validar_sesion(UUID)
 * 3. sp_cerrar_sesion(UUID)
 *
 * @pre Las rutinas y los roles indicados deben existir. La fase 00 debe
 * haber establecido el esquema, los propietarios y los privilegios
 * predeterminados.
 *
 * @details HU-08. Separa la comprobación de credenciales, la validación
 * de sesiones vigentes y su revocación individual. La sesión se utiliza
 * para identificar la cuenta y el rol funcional, sin concederlos
 * automáticamente.
 *
 * @security El acceso de la aplicación se realiza por el pool de
 * autenticación app_rv_auth, que asume rol_autenticacion. Los actores
 * funcionales no reciben en este archivo permisos sobre sesion_web ni
 * sobre las rutinas de autenticación.
 * EXECUTE habilita la invocación de la firma indicada, sin otorgar por
 * sí mismo SELECT, INSERT, UPDATE ni DELETE sobre las tablas. Una
 * revocación a PUBLIC no elimina los privilegios obtenidos por otras
 * concesiones o membresías.
 *
 * @note La fase 00 revoca el EXECUTE predeterminado de PUBLIC para las
 * rutinas de rv_owner. Las revocaciones explícitas de este archivo
 * refuerzan ese contrato. Las sesiones y los hashes no se exponen
 * mediante permisos directos a los actores.
 *
 * @see database/00_esquema.sql
 * @see database/03_reglas/inicio-sesion.sql
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda de la sesión de construcción.
 *
 * @details Resuelve las firmas sin calificación de esquema mediante
 * rutasvzla, public, extensions. No modifica el search_path definido
 * dentro de las rutinas.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Retira los privilegios públicos sobre el almacenamiento de
 * sesiones.
 *
 * @role PUBLIC
 *
 * @privilege ALL (REVOKE)
 *
 * @details Revoca los privilegios de tabla concedidos a PUBLIC sobre
 * sesion_web, incluidos los de consulta y modificación.
 *
 * @security No modifica la propiedad de la tabla ni elimina otras
 * concesiones explícitas. La aplicación opera sobre las sesiones
 * mediante las tres rutinas autorizadas.
 *
 * @see fn_iniciar_sesion
 * @see fn_validar_sesion
 * @see sp_cerrar_sesion
 */
REVOKE ALL ON TABLE sesion_web FROM PUBLIC;

/**
 * @brief Autoriza la autenticación y emisión de sesiones.
 *
 * @role PUBLIC, rol_autenticacion
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_autenticacion)
 *
 * @details fn_iniciar_sesion() resuelve el actor según el tipo de
 * identificador, verifica la contraseña contra su hash y emite una
 * sesión de 30 minutos cuando existe una única coincidencia válida.
 * Devuelve el identificador de sesión, cuenta, rol y vencimiento, no el
 * hash.
 *
 * @security La aplicación utiliza el login técnico app_rv_auth y asume
 * rol_autenticacion dentro de su transacción. La rutina no otorga una
 * membresía en el rol funcional que identifica.
 *
 * @see fn_iniciar_sesion
 */
REVOKE ALL ON FUNCTION fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_iniciar_sesion(VARCHAR, VARCHAR, TEXT, VARCHAR) TO rol_autenticacion;

/**
 * @brief Autoriza la comprobación de una sesión existente.
 *
 * @role PUBLIC, rol_autenticacion
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_autenticacion)
 *
 * @details fn_validar_sesion() recupera cuenta, rol y vencimiento
 * únicamente cuando la sesión no está revocada, no ha expirado y
 * conserva su asociación con el actor. La aplicación verifica
 * previamente la cookie firmada.
 *
 * @security La aplicación utiliza el login técnico app_rv_auth y asume
 * rol_autenticacion dentro de su transacción. La rutina no otorga una
 * membresía en el rol funcional que identifica.
 *
 * @see fn_validar_sesion
 */
REVOKE ALL ON FUNCTION fn_validar_sesion(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_validar_sesion(UUID) TO rol_autenticacion;

/**
 * @brief Autoriza el cierre individual de una sesión.
 *
 * @role PUBLIC, rol_autenticacion
 *
 * @privilege ALL (REVOKE de PUBLIC); EXECUTE (GRANT a rol_autenticacion)
 *
 * @details sp_cerrar_sesion() registra la revocación del UUID recibido.
 * No revoca las demás sesiones de la cuenta; una sesión inexistente o ya
 * revocada no provoca una nueva modificación.
 *
 * @security La aplicación utiliza el login técnico app_rv_auth y asume
 * rol_autenticacion dentro de su transacción. La rutina no otorga una
 * membresía en el rol funcional que identifica.
 *
 * @see sp_cerrar_sesion
 */
REVOKE ALL ON PROCEDURE sp_cerrar_sesion(UUID) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_cerrar_sesion(UUID) TO rol_autenticacion;