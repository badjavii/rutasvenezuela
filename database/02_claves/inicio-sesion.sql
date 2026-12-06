-- ============================================================
/**
 * @file database/02_claves/inicio-sesion.sql
 * @author Sebastián Armas
 * @brief Establece la integridad referencial de sesiones web y su cuenta de
 * autenticación (HU-08, sección 8).
 * @spec SDD-AC-01
 *
 * @tables
 * 1. sesion_web
 *
 * @pre Las relaciones de origen y destino de la fase 01 deben existir.
 * @note Las FK garantizan referencias válidas; las participaciones mínimas,
 * exclusividades y condiciones entre relaciones se comprueban aparte.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Vincula sesion_web con la cuenta lógica.
 * @references cuenta
 *
 * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
 * (id_cuenta).
 * Eliminar la cuenta elimina sus sesiones registradas; esta FK no revoca por sí sola
 * una sesión individual. La actualización de id_cuenta no se propaga automáticamente.
 *
 * @referential
 * ON UPDATE NO ACTION: No propaga automáticamente cambios de la clave referenciada
 * (acción predeterminada).
 * ON DELETE CASCADE: Elimina las filas dependientes de sesion_web al eliminar la fila
 * referenciada.
 * @note Al eliminar una cuenta se eliminan sus sesiones.
 */
ALTER TABLE sesion_web
    ADD CONSTRAINT fk_sesion_web_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON DELETE CASCADE;
