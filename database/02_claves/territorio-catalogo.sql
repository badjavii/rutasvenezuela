-- ============================================================
/**
 * @file database/02_claves/territorio-catalogo.sql
 * @author Javier Otero
 * @brief Integridad referencial de territorio catalogo.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/territorio-catalogo.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: estado, municipio, parroquia
-- Spec: specs/territory-heritage/territorio-catalogo/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-33.1/3/4: cada municipio pertenece a un estado existente.
-- Las modificaciones de claves naturales conservan las relaciones;
-- las eliminaciones con dependientes quedan prohibidas.
-- ------------------------------------------
-- municipio → estado: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de municipio.
 * @details Exige claves existentes en estado.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE municipio
    ADD CONSTRAINT fk_municipio_estado
    FOREIGN KEY (nombre_estado)
    REFERENCES estado (nombre_estado)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-34.1/3/4: cada parroquia pertenece al municipio del estado indicado.
-- ------------------------------------------
-- parroquia → municipio: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de parroquia.
 * @details Exige claves existentes en municipio.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE parroquia
    ADD CONSTRAINT fk_parroquia_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
