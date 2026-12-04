-- ============================================================
/**
 * @file database/02_claves/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Integridad referencial de patrimonio hitos.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/patrimonio-hitos.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: hito, categoria, clasifica, ubicacion_geografica, registra, horario, abre, se_ubica_en
-- Spec: specs/territory-heritage/patrimonio-hitos/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- hito → parroquia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de hito.
 * @details Exige claves existentes en parroquia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE hito
    ADD CONSTRAINT fk_hito_parroquia
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia)
    REFERENCES parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- clasifica → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de clasifica.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE clasifica
    ADD CONSTRAINT fk_clasifica_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- registra → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de registra.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE registra
    ADD CONSTRAINT fk_registra_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- abre → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de abre.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE abre
    ADD CONSTRAINT fk_abre_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- clasifica → categoria: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de clasifica.
 * @details Exige claves existentes en categoria.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE clasifica
    ADD CONSTRAINT fk_clasifica_categoria
    FOREIGN KEY (denominacion)
    REFERENCES categoria (denominacion)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- registra → ubicacion_geografica: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de registra.
 * @details Exige claves existentes en ubicacion_geografica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE registra
    ADD CONSTRAINT fk_registra_ubicacion
    FOREIGN KEY (latitud, longitud, elevacion)
    REFERENCES ubicacion_geografica (latitud, longitud, elevacion)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- abre → horario: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de abre.
 * @details Exige claves existentes en horario.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE abre
    ADD CONSTRAINT fk_abre_horario
    FOREIGN KEY (dia_semana, hora_apertura, hora_cierre)
    REFERENCES horario (dia_semana, hora_apertura, hora_cierre)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- se_ubica_en → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de se_ubica_en.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE se_ubica_en
    ADD CONSTRAINT fk_se_ubica_en_hito
    FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------
-- se_ubica_en → tramo: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de se_ubica_en.
 * @details Exige claves existentes en tramo.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE se_ubica_en
    ADD CONSTRAINT fk_se_ubica_en_tramo
    FOREIGN KEY (estado_tramo, municipio_tramo, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE ON DELETE RESTRICT;
