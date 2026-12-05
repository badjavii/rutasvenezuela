-- ============================================================
/**
 * @file database/02_claves/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Integridad referencial de incidencias gestion.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/incidencias-gestion.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: incidencia, genera, afecta_hito, afecta_tramo, verifica, prorroga, cierra
-- Spec: specs/territory-heritage/incidencias-gestion/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- genera → incidencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de genera.
 * @details Exige claves existentes en incidencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE genera
    ADD CONSTRAINT fk_genera_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- afecta_hito → incidencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de afecta_hito.
 * @details Exige claves existentes en incidencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE afecta_hito
    ADD CONSTRAINT fk_afecta_hito_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- afecta_tramo → incidencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de afecta_tramo.
 * @details Exige claves existentes en incidencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE afecta_tramo
    ADD CONSTRAINT fk_afecta_tramo_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- verifica → incidencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de verifica.
 * @details Exige claves existentes en incidencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE verifica
    ADD CONSTRAINT fk_verifica_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- prorroga → incidencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de prorroga.
 * @details Exige claves existentes en incidencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE prorroga
    ADD CONSTRAINT fk_prorroga_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- cierra → incidencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cierra.
 * @details Exige claves existentes en incidencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cierra
    ADD CONSTRAINT fk_cierra_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- afecta_hito → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de afecta_hito.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE afecta_hito
    ADD CONSTRAINT fk_afecta_hito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- afecta_tramo → tramo: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de afecta_tramo.
 * @details Exige claves existentes en tramo.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE afecta_tramo
    ADD CONSTRAINT fk_afecta_tramo_tramo
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- genera → cuenta: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de genera.
 * @details Exige claves existentes en cuenta.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE genera
    ADD CONSTRAINT fk_genera_cuenta
    FOREIGN KEY (id_cuenta) REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- verifica → funcionario: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de verifica.
 * @details Exige claves existentes en funcionario.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE verifica
    ADD CONSTRAINT fk_verifica_funcionario
    FOREIGN KEY (cedula_funcionario) REFERENCES funcionario (cedula_funcionario)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- cierra → funcionario: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cierra.
 * @details Exige claves existentes en funcionario.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cierra
    ADD CONSTRAINT fk_cierra_funcionario
    FOREIGN KEY (cedula_funcionario) REFERENCES funcionario (cedula_funcionario)
    ON UPDATE CASCADE ON DELETE RESTRICT;

