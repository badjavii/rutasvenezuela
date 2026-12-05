-- ============================================================
/**
 * @file database/02_claves/patrimonio-anclajes-3d.sql
 * @author Javier Otero
 * @brief Integridad referencial de patrimonio anclajes 3d.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/patrimonio-anclajes-3d.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: punto_geoespacial, punto_hipervinculo, recurso_3d, proyecta
-- Spec: specs/territory-heritage/patrimonio-anclajes-3d/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- punto_geoespacial → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de punto_geoespacial.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE punto_geoespacial
    ADD CONSTRAINT fk_punto_geoespacial_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU de eliminación del anclaje: eliminar sus hipervínculos.
-- ------------------------------------------
-- punto_hipervinculo → punto_geoespacial: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de punto_hipervinculo.
 * @details Exige claves existentes en punto_geoespacial.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE punto_hipervinculo
    ADD CONSTRAINT fk_punto_hipervinculo_punto_geoespacial
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    REFERENCES punto_geoespacial (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------
-- proyecta → punto_geoespacial: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de proyecta.
 * @details Exige claves existentes en punto_geoespacial.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE proyecta
    ADD CONSTRAINT fk_proyecta_punto_geoespacial
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    REFERENCES punto_geoespacial (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, latitud, longitud, altitud_respecto_suelo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- proyecta → recurso_3d: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de proyecta.
 * @details Exige claves existentes en recurso_3d.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE proyecta
    ADD CONSTRAINT fk_proyecta_recurso_3d
    FOREIGN KEY (id_recurso)
    REFERENCES recurso_3d (id_recurso)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

