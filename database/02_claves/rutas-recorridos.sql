-- ============================================================
/**
 * @file database/02_claves/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Establece la integridad referencial de recorridos, visitantes, rutas y pasos
 * por hitos.
 * @spec SDD-MR-05
 *
 * @tables
 * 1. realiza
 * 2. sobre
 * 3. transita
 *
 * @pre Las relaciones de origen y destino de la fase 01 deben existir.
 * @note Las FK garantizan referencias válidas; las participaciones mínimas,
 * exclusividades y condiciones entre relaciones se comprueban aparte.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Vincula realiza con el recorrido.
 * @references recorrido
 *
 * @details La clave foránea (id_recorrido) exige una referencia existente en recorrido
 * (id_recorrido).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a realiza.
 * ON DELETE RESTRICT: Impide eliminar la fila de recorrido mientras realiza la
 * referencie.
 * @note HU-21, criterios 5 y 6: los recorridos quedan en el historial y no hay rutinas
 * para eliminarlos. Sus datos usan la acción explícita ON DELETE RESTRICT.
 */
ALTER TABLE realiza
    ADD CONSTRAINT fk_realiza_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula sobre con el recorrido.
 * @references recorrido
 *
 * @details La clave foránea (id_recorrido) exige una referencia existente en recorrido
 * (id_recorrido).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a sobre.
 * ON DELETE RESTRICT: Impide eliminar la fila de recorrido mientras sobre la
 * referencie.
 */
ALTER TABLE sobre
    ADD CONSTRAINT fk_sobre_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula transita con el recorrido.
 * @references recorrido
 *
 * @details La clave foránea (id_recorrido) exige una referencia existente en recorrido
 * (id_recorrido).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a transita.
 * ON DELETE RESTRICT: Impide eliminar la fila de recorrido mientras transita la
 * referencie.
 */
ALTER TABLE transita
    ADD CONSTRAINT fk_transita_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula sobre con la ruta turística.
 * @references ruta_turistica
 * @restriction RR-28, RR-45, RR-112
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 * Conserva la ruta asociada a un recorrido; visibilidad y propiedad de rutas dinámicas
 * se verifican mediante reglas adicionales.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a sobre.
 * ON DELETE RESTRICT: Impide eliminar la fila de ruta_turistica mientras sobre la
 * referencie.
 * @note HU-17.4, criterio 2, y HU-25.4, criterio 3: una ruta con recorridos no se
 * elimina, para conservar su historial.
 */
ALTER TABLE sobre
    ADD CONSTRAINT fk_sobre_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula transita con el hito patrimonial.
 * @references hito
 * @restriction RR-114, RR-115
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 * La cascada afecta los pasos registrados en transita, no elimina el recorrido. Otras
 * dependencias pueden impedir la eliminación del hito.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a transita.
 * ON DELETE CASCADE: Elimina las filas dependientes de transita al eliminar la fila
 * referenciada.
 * @note Eliminar hito (patrimonio-hitos), criterio 1: un hito que ya no forma parte de
 * rutas ni tiene anclajes, eventos, evaluaciones o incidencias se elimina; la HU no
 * cuenta los recorridos entre lo que lo impide, así que sus pasos se eliminan con él.
 * Mientras el hito esté en una ruta, fk_conforma_hito impide eliminarlo.
 */
ALTER TABLE transita
    ADD CONSTRAINT fk_transita_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula realiza con el visitante.
 * @references visitante
 * @restriction RR-27, RR-44
 *
 * @details La clave foránea (cedula_pasaporte) exige una referencia existente en
 * visitante (cedula_pasaporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a realiza.
 * ON DELETE RESTRICT: Impide eliminar la fila de visitante mientras realiza la
 * referencie.
 * @note Eliminar visitante (actores-identidades), criterio 2: un visitante con
 * recorridos no se elimina. Acción explícita ON DELETE RESTRICT.
 */
ALTER TABLE realiza
    ADD CONSTRAINT fk_realiza_visitante
    FOREIGN KEY (cedula_pasaporte)
    REFERENCES visitante (cedula_pasaporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
