-- ============================================================
/**
 * @file database/04_seguridad/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Controla los privilegios de acceso a las rutinas de credenciales gestion.
 * @spec SDD-AC-03
 * @role rol_visitante, rol_comercio, rol_guia
 * @pre Las rutinas y roles indicados deben existir.
 * @security Los permisos se conceden por firma; EXECUTE no concede SELECT ni
 * escritura directa en tablas. Las comprobaciones de identidad y autorización
 * por registro pertenecen a la rutina y, cuando procede, a RLS.
 * @see SDD-SEG
 */
-- ============================================================

-- V08. El visitante solo opera mediante rutinas que resuelven su propia identidad.
/**
 * @brief Autoriza la invocación de fn_mis_credenciales, fn_opciones_credencial a
 * rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see fn_mis_credenciales
 * @see fn_opciones_credencial
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_mis_credenciales(), rutasvzla.fn_opciones_credencial() TO rol_visitante;
/**
 * @brief Autoriza la invocación de sp_adquirir_credencial a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_adquirir_credencial
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb) TO rol_visitante;
/**
 * @brief Autoriza la invocación de sp_cancelar_credencial a rol_visitante.
 * @role rol_visitante
 * @privilege EXECUTE
 * @details operaciones del visitante según el contrato de la rutina.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @see sp_cancelar_credencial
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_cancelar_credencial(varchar) TO rol_visitante;

/**
 * @brief Autoriza la invocación de fn_validar_credencial a rol_comercio, rol_guia.
 * @role rol_comercio, rol_guia
 * @privilege EXECUTE
 * @details operaciones del comercio dentro de su ámbito autorizado; operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La identidad del validador y su relación con la credencial se comprueban en las
 * rutinas.
 * @see fn_validar_credencial
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_validar_credencial(varchar) TO rol_comercio, rol_guia;
/**
 * @brief Autoriza la invocación de sp_canjear_credencial a rol_comercio, rol_guia.
 * @role rol_comercio, rol_guia
 * @privilege EXECUTE
 * @details operaciones del comercio dentro de su ámbito autorizado; operaciones del guía
 * dentro de su ámbito autorizado.
 * @security Habilita la rutina por su firma; no habilita acceso directo a tablas ni
 * sustituye sus validaciones.
 * @note La identidad del validador y su relación con la credencial se comprueban en las
 * rutinas.
 * @see sp_canjear_credencial
 */
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_canjear_credencial(varchar) TO rol_comercio, rol_guia;
