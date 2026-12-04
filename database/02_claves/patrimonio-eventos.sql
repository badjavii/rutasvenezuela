-- ============================================================
/**
 * @file database/02_claves/patrimonio-eventos.sql
 * @author Javier Otero
 * @brief Integridad referencial de patrimonio eventos.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/patrimonio-eventos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: evento
-- Spec: specs/territory-heritage/patrimonio-eventos/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-10.4: un hito con eventos no se elimina; eliminar evento no altera hito.
-- ------------------------------------------
-- evento → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de evento.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE evento
    ADD CONSTRAINT fk_evento_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
