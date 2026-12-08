-- ============================================================
/**
 * @file database/02_claves/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de la jerarquía de estados, municipios y
 * parroquias.
 * @spec SDD-TP-07
 *
 * @tables
 * 1. municipio
 * 2. parroquia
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
 * @brief Vincula municipio con el estado.
 * @references estado
 *
 * @details La clave foránea (nombre_estado) exige una referencia existente en estado
 * (nombre_estado).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a municipio.
 * ON DELETE RESTRICT: Impide eliminar la fila de estado mientras municipio la
 * referencie.
 * @note HU-33.1/3/4: cada municipio pertenece a un estado existente. Las modificaciones
 * de claves naturales conservan las relaciones; las eliminaciones con dependientes
 * quedan prohibidas.
 */
ALTER TABLE municipio
    ADD CONSTRAINT fk_municipio_estado
    FOREIGN KEY (nombre_estado)
    REFERENCES estado (nombre_estado)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula parroquia con el municipio.
 * @references municipio
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio) exige una
 * referencia existente en municipio (nombre_estado, nombre_municipio).
 * La clave compuesta distingue municipios homónimos de estados distintos.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a parroquia.
 * ON DELETE RESTRICT: Impide eliminar la fila de municipio mientras parroquia la
 * referencie.
 * @note HU-34.1/3/4: cada parroquia pertenece al municipio del estado indicado.
 */
ALTER TABLE parroquia
    ADD CONSTRAINT fk_parroquia_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
