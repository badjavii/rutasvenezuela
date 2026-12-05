-- ============================================================
/**
 * @file database/02_claves/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Integridad referencial de movilidad paradas.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- 02_claves/movilidad-paradas.sql · Responsable: Sebastián Armas
-- Tablas: parada_transporte, equipamiento_urbano, se_localiza, esta_en, funciona, cercana
-- Spec: specs/mobility-routes/movilidad-paradas/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-16.4, criterio 1: eliminar la parada elimina sus datos (equipamiento,
-- ubicación, tramo, horarios e hitos cercanos). Lo que la bloquea es usa → parada
-- (rutas-gestion, ON DELETE RESTRICT; HU-16.4, criterio 2).
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de equipamiento_urbano.
 * @details Exige claves existentes en parada_transporte.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE equipamiento_urbano
    ADD CONSTRAINT fk_equipamiento_urbano_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de se_localiza.
 * @details Exige claves existentes en parada_transporte.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE se_localiza
    ADD CONSTRAINT fk_se_localiza_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de esta_en.
 * @details Exige claves existentes en parada_transporte.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE esta_en
    ADD CONSTRAINT fk_esta_en_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de funciona.
 * @details Exige claves existentes en parada_transporte.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE funciona
    ADD CONSTRAINT fk_funciona_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cercana.
 * @details Exige claves existentes en parada_transporte.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE cercana
    ADD CONSTRAINT fk_cercana_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- HU-15.4 y HU-35.4, criterio 2: un tramo con paradas no se elimina, y por eso
-- tampoco su vía.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de esta_en.
 * @details Exige claves existentes en tramo.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE esta_en
    ADD CONSTRAINT fk_esta_en_tramo
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- La ubicación y los horarios son los catálogos compartidos de patrimonio-hitos: una
-- ubicación o un horario en uso por una parada no se eliminan. Acción por defecto,
-- ON DELETE RESTRICT, como registra y abre en patrimonio-hitos.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de se_localiza.
 * @details Exige claves existentes en ubicacion_geografica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE se_localiza
    ADD CONSTRAINT fk_se_localiza_ubicacion_geografica
    FOREIGN KEY (latitud, longitud, elevacion)
    REFERENCES ubicacion_geografica (latitud, longitud, elevacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de funciona.
 * @details Exige claves existentes en horario.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE funciona
    ADD CONSTRAINT fk_funciona_horario
    FOREIGN KEY (dia_semana, hora_apertura, hora_cierre)
    REFERENCES horario (dia_semana, hora_apertura, hora_cierre)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- Eliminar hito (patrimonio-hitos), criterio 1: un hito que no forma parte de rutas
-- ni tiene anclajes, eventos, evaluaciones o incidencias se elimina, aunque tenga
-- paradas cercanas; deja de ser cercano a ellas.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cercana.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE cercana
    ADD CONSTRAINT fk_cercana_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE CASCADE;
