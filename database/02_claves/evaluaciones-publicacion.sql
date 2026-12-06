-- ============================================================
/**
 * @file database/02_claves/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de Evaluaciones, recorrido de respaldo y
 * destino evaluado.
 * @spec SDD-TP-01
 *
 * @tables
 * 1. respaldada_por
 * 2. evalua_hito
 * 3. evalua_ruta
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
 * @brief Vincula respaldada_por con la evaluación.
 * @references evaluacion_experiencia
 *
 * @details La clave foránea (codigo_resena) exige una referencia existente en
 * evaluacion_experiencia (codigo_resena).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a respaldada_por.
 * ON DELETE RESTRICT: Impide eliminar la fila de evaluacion_experiencia mientras
 * respaldada_por la referencie.
 */
ALTER TABLE respaldada_por
    ADD CONSTRAINT fk_respaldada_por_evaluacion_experiencia
    FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion_experiencia (codigo_resena)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula evalua_hito con la evaluación.
 * @references evaluacion_experiencia
 *
 * @details La clave foránea (codigo_resena) exige una referencia existente en
 * evaluacion_experiencia (codigo_resena).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a evalua_hito.
 * ON DELETE RESTRICT: Impide eliminar la fila de evaluacion_experiencia mientras
 * evalua_hito la referencie.
 */
ALTER TABLE evalua_hito
    ADD CONSTRAINT fk_evalua_hito_evaluacion_experiencia
    FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion_experiencia (codigo_resena)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula evalua_ruta con la evaluación.
 * @references evaluacion_experiencia
 *
 * @details La clave foránea (codigo_resena) exige una referencia existente en
 * evaluacion_experiencia (codigo_resena).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a evalua_ruta.
 * ON DELETE RESTRICT: Impide eliminar la fila de evaluacion_experiencia mientras
 * evalua_ruta la referencie.
 */
ALTER TABLE evalua_ruta
    ADD CONSTRAINT fk_evalua_ruta_evaluacion_experiencia
    FOREIGN KEY (codigo_resena)
    REFERENCES evaluacion_experiencia (codigo_resena)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula respaldada_por con el recorrido.
 * @references recorrido
 * @restriction RR-9, RR-19, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @details La clave foránea (id_recorrido) exige una referencia existente en recorrido
 * (id_recorrido).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a respaldada_por.
 * ON DELETE RESTRICT: Impide eliminar la fila de recorrido mientras respaldada_por la
 * referencie.
 */
ALTER TABLE respaldada_por
    ADD CONSTRAINT fk_respaldada_por_recorrido
    FOREIGN KEY (id_recorrido)
    REFERENCES recorrido (id_recorrido)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula evalua_hito con el hito patrimonial.
 * @references hito
 * @restriction RR-10, RR-95, RR-97, RR-100
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a evalua_hito.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras evalua_hito la
 * referencie.
 */
ALTER TABLE evalua_hito
    ADD CONSTRAINT fk_evalua_hito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula evalua_ruta con la ruta turística.
 * @references ruta_turistica
 * @restriction RR-11, RR-95, RR-96, RR-100
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a evalua_ruta.
 * ON DELETE RESTRICT: Impide eliminar la fila de ruta_turistica mientras evalua_ruta la
 * referencie.
 */
ALTER TABLE evalua_ruta
    ADD CONSTRAINT fk_evalua_ruta_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
