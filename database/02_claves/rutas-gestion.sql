-- ============================================================
/**
 * @file database/02_claves/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Integridad referencial de rutas gestion.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- 02_claves/rutas-gestion.sql · Responsable: Sebastián Armas
-- Tablas: ruta_turistica, ruta_fija, ruta_dinamica, conforma, usa, crea
-- Spec: specs/mobility-routes/rutas-gestion/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- La ruta está en un municipio registrado; un municipio con rutas no se elimina.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de ruta_turistica.
 * @details Exige claves existentes en municipio.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE ruta_turistica
    ADD CONSTRAINT fk_ruta_turistica_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-17.4, criterio 1, y HU-25.4, criterio 2: eliminar la ruta elimina su tipo,
-- su secuencia y su creador. Lo que la bloquea son sobre, contrata_ruta,
-- transcurre y evalua_ruta (ON DELETE RESTRICT, en sus capacidades).
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de ruta_fija.
 * @details Exige claves existentes en ruta_turistica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE ruta_fija
    ADD CONSTRAINT fk_ruta_fija_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de ruta_dinamica.
 * @details Exige claves existentes en ruta_turistica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE ruta_dinamica
    ADD CONSTRAINT fk_ruta_dinamica_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de conforma.
 * @details Exige claves existentes en ruta_turistica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE conforma
    ADD CONSTRAINT fk_conforma_ruta_turistica
    FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de usa.
 * @details Exige claves existentes en ruta_turistica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE usa
    ADD CONSTRAINT fk_usa_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de crea.
 * @details Exige claves existentes en ruta_dinamica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE crea
    ADD CONSTRAINT fk_crea_ruta_dinamica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_dinamica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- HU-16.4, criterio 2: una parada que forma parte de una ruta no se elimina.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de usa.
 * @details Exige claves existentes en parada_transporte.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE usa
    ADD CONSTRAINT fk_usa_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- Eliminar hito (patrimonio-hitos), criterio 2: un hito que forma parte de una ruta
-- no se elimina. Renombrar el hito o su municipio llega a la secuencia (HU-10.3,
-- HU-33.3); RR-111 lo ve consistente al confirmar.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de conforma.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE conforma
    ADD CONSTRAINT fk_conforma_hito
    FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- Eliminar visitante (actores-identidades), criterio 2: un visitante con rutas propias no se
-- elimina. Acción por defecto, ON DELETE RESTRICT.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de crea.
 * @details Exige claves existentes en visitante.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE crea
    ADD CONSTRAINT fk_crea_visitante
    FOREIGN KEY (cedula_pasaporte)
    REFERENCES visitante (cedula_pasaporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
