-- ============================================================
/**
 * @file database/02_claves/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de anclajes, hipervínculos y recursos
 * tridimensionales.
 * @spec SDD-TP-04
 *
 * @tables
 * 1. punto_geoespacial
 * 2. punto_hipervinculo
 * 3. proyecta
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
 * @brief Vincula punto_geoespacial con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a punto_geoespacial.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras punto_geoespacial la
 * referencie.
 */
ALTER TABLE punto_geoespacial
    ADD CONSTRAINT fk_punto_geoespacial_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula punto_hipervinculo con el anclaje geoespacial.
 * @references punto_geoespacial
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) exige una
 * referencia existente en punto_geoespacial (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a punto_hipervinculo.
 * ON DELETE CASCADE: Elimina las filas dependientes de punto_hipervinculo al eliminar
 * la fila referenciada.
 * @note HU de eliminación del anclaje: eliminar sus hipervínculos.
 */
ALTER TABLE punto_hipervinculo
    ADD CONSTRAINT fk_punto_hipervinculo_punto_geoespacial
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    REFERENCES punto_geoespacial (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula proyecta con el anclaje geoespacial.
 * @references punto_geoespacial
 * @restriction RR-15
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo) exige una
 * referencia existente en punto_geoespacial (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a proyecta.
 * ON DELETE RESTRICT: Impide eliminar la fila de punto_geoespacial mientras proyecta la
 * referencie.
 */
ALTER TABLE proyecta
    ADD CONSTRAINT fk_proyecta_punto_geoespacial
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    REFERENCES punto_geoespacial (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula proyecta con el recurso tridimensional.
 * @references recurso_3d
 * @restriction RR-3, RR-15
 *
 * @details La clave foránea (id_recurso) exige una referencia existente en recurso_3d
 * (id_recurso).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a proyecta.
 * ON DELETE RESTRICT: Impide eliminar la fila de recurso_3d mientras proyecta la
 * referencie.
 */
ALTER TABLE proyecta
    ADD CONSTRAINT fk_proyecta_recurso_3d
    FOREIGN KEY (id_recurso)
    REFERENCES recurso_3d (id_recurso)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
