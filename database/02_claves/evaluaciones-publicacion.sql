-- ============================================================
/**
 * @file database/02_claves/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Integridad referencial de evaluaciones publicacion.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- ==========================================
-- 02_claves/evaluaciones-publicacion.sql
-- Responsable: Javier Otero
-- ==========================================
-- Tablas: evaluacion_experiencia, respaldada_por, evalua_hito, evalua_ruta
-- Spec: specs/territory-heritage/evaluaciones-publicacion/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- ------------------------------------------
-- respaldada_por → evaluacion_experiencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de respaldada_por.
 * @details Exige claves existentes en evaluacion_experiencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE respaldada_por
    ADD CONSTRAINT fk_respaldada_por_evaluacion_experiencia
    FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion_experiencia (codigo_resena)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- evalua_hito → evaluacion_experiencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de evalua_hito.
 * @details Exige claves existentes en evaluacion_experiencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE evalua_hito
    ADD CONSTRAINT fk_evalua_hito_evaluacion_experiencia
    FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion_experiencia (codigo_resena)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- evalua_ruta → evaluacion_experiencia: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de evalua_ruta.
 * @details Exige claves existentes en evaluacion_experiencia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE evalua_ruta
    ADD CONSTRAINT fk_evalua_ruta_evaluacion_experiencia
    FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion_experiencia (codigo_resena)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- respaldada_por → recorrido: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de respaldada_por.
 * @details Exige claves existentes en recorrido.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE respaldada_por
    ADD CONSTRAINT fk_respaldada_por_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- evalua_hito → hito: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de evalua_hito.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE evalua_hito
    ADD CONSTRAINT fk_evalua_hito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------
-- evalua_ruta → ruta_turistica: exige que exista la clave referenciada.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de evalua_ruta.
 * @details Exige claves existentes en ruta_turistica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE evalua_ruta
    ADD CONSTRAINT fk_evalua_ruta_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

