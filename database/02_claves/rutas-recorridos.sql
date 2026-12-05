-- ============================================================
/**
 * @file database/02_claves/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Integridad referencial de rutas recorridos.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- 02_claves/rutas-recorridos.sql · Responsable: Sebastián Armas
-- Tablas: recorrido, realiza, sobre, transita
-- Spec: specs/mobility-routes/rutas-recorridos/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-21, criterios 5 y 6: los recorridos quedan en el historial y no hay rutinas
-- para eliminarlos. Sus datos usan la acción por defecto, ON DELETE RESTRICT.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de realiza.
 * @details Exige claves existentes en recorrido.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE realiza
    ADD CONSTRAINT fk_realiza_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de sobre.
 * @details Exige claves existentes en recorrido.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE sobre
    ADD CONSTRAINT fk_sobre_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de transita.
 * @details Exige claves existentes en recorrido.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE transita
    ADD CONSTRAINT fk_transita_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-17.4, criterio 2, y HU-25.4, criterio 3: una ruta con recorridos no se
-- elimina, para conservar su historial.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de sobre.
 * @details Exige claves existentes en ruta_turistica.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE sobre
    ADD CONSTRAINT fk_sobre_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- Eliminar hito (patrimonio-hitos), criterio 1: un hito que ya no forma parte de
-- rutas ni tiene anclajes, eventos, evaluaciones o incidencias se elimina; la HU no
-- cuenta los recorridos entre lo que lo impide, así que sus pasos se eliminan con él.
-- Mientras el hito esté en una ruta, fk_conforma_hito impide eliminarlo.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de transita.
 * @details Exige claves existentes en hito.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE transita
    ADD CONSTRAINT fk_transita_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- Eliminar visitante (actores-identidades), criterio 2: un visitante con recorridos no se
-- elimina. Acción por defecto, ON DELETE RESTRICT.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de realiza.
 * @details Exige claves existentes en visitante.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE realiza
    ADD CONSTRAINT fk_realiza_visitante
    FOREIGN KEY (cedula_pasaporte)
    REFERENCES visitante (cedula_pasaporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
