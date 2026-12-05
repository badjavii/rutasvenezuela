-- ============================================================
/**
 * @file database/02_claves/instituciones-entes.sql
 * @author Javier Otero
 * @brief Integridad referencial de instituciones entes.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/instituciones-entes.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: ente_publico, cuenta_ente_publico, competencia
-- Spec: specs/territory-heritage/instituciones-entes/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- cuenta_ente_publico → ente_publico: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_ente_publico.
 * @details Exige claves existentes en ente_publico.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cuenta_ente_publico
    ADD CONSTRAINT fk_cuenta_ente_publico_ente_publico
    FOREIGN KEY (rif_institucional)
    REFERENCES ente_publico (rif_institucional)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- competencia → ente_publico: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de competencia.
 * @details Exige claves existentes en ente_publico.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE competencia
    ADD CONSTRAINT fk_competencia_ente_publico
    FOREIGN KEY (rif_institucional)
    REFERENCES ente_publico (rif_institucional)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- competencia → municipio: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de competencia.
 * @details Exige claves existentes en municipio.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE competencia
    ADD CONSTRAINT fk_competencia_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- cuenta_ente_publico → cuenta: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_ente_publico.
 * @details Exige claves existentes en cuenta.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cuenta_ente_publico
    ADD CONSTRAINT fk_cuenta_ente_publico_cuenta
    FOREIGN KEY (id_cuenta) REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE ON DELETE RESTRICT;

