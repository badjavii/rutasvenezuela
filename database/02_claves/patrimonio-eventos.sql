-- ============================================================
/**
 * @file database/02_claves/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de eventos culturales vinculados a hitos.
 * @spec SDD-TP-05
 *
 * @tables
 * 1. evento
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
 * @brief Vincula evento con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a evento.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras evento la referencie.
 * @note HU-10.4: un hito con eventos no se elimina; eliminar evento no altera hito.
 */
ALTER TABLE evento
    ADD CONSTRAINT fk_evento_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
