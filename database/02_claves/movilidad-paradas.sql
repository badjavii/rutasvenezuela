-- ============================================================
/**
 * @file database/02_claves/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Establece la integridad referencial de Paradas, equipamiento, tramos,
 * ubicaciones, horarios e hitos cercanos.
 * @spec SDD-MR-02
 *
 * @tables
 * 1. equipamiento_urbano
 * 2. se_localiza
 * 3. esta_en
 * 4. funciona
 * 5. cercana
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
 * @brief Vincula equipamiento_urbano con la parada de transporte.
 * @references parada_transporte
 *
 * @details La clave foránea (codigo_terminal) exige una referencia existente en
 * parada_transporte (codigo_terminal).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a
 * equipamiento_urbano.
 * ON DELETE CASCADE: Elimina las filas dependientes de equipamiento_urbano al eliminar
 * la fila referenciada.
 * @note HU-16.4, criterio 1: eliminar la parada elimina sus datos (equipamiento,
 * (rutas-gestion, ON DELETE RESTRICT; HU-16.4, criterio 2).
 */
ALTER TABLE equipamiento_urbano
    ADD CONSTRAINT fk_equipamiento_urbano_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula se_localiza con la parada de transporte.
 * @references parada_transporte
 *
 * @details La clave foránea (codigo_terminal) exige una referencia existente en
 * parada_transporte (codigo_terminal).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a se_localiza.
 * ON DELETE CASCADE: Elimina las filas dependientes de se_localiza al eliminar la fila
 * referenciada.
 */
ALTER TABLE se_localiza
    ADD CONSTRAINT fk_se_localiza_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula esta_en con la parada de transporte.
 * @references parada_transporte
 *
 * @details La clave foránea (codigo_terminal) exige una referencia existente en
 * parada_transporte (codigo_terminal).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a esta_en.
 * ON DELETE CASCADE: Elimina las filas dependientes de esta_en al eliminar la fila
 * referenciada.
 */
ALTER TABLE esta_en
    ADD CONSTRAINT fk_esta_en_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula funciona con la parada de transporte.
 * @references parada_transporte
 *
 * @details La clave foránea (codigo_terminal) exige una referencia existente en
 * parada_transporte (codigo_terminal).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a funciona.
 * ON DELETE CASCADE: Elimina las filas dependientes de funciona al eliminar la fila
 * referenciada.
 */
ALTER TABLE funciona
    ADD CONSTRAINT fk_funciona_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula cercana con la parada de transporte.
 * @references parada_transporte
 *
 * @details La clave foránea (codigo_terminal) exige una referencia existente en
 * parada_transporte (codigo_terminal).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cercana.
 * ON DELETE CASCADE: Elimina las filas dependientes de cercana al eliminar la fila
 * referenciada.
 */
ALTER TABLE cercana
    ADD CONSTRAINT fk_cercana_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula esta_en con el tramo identificado por su vía y número.
 * @references tramo
 * @restriction RR-21, RR-32
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_via,
 * numero_tramo) exige una referencia existente en tramo (nombre_estado,
 * nombre_municipio, nombre_via, numero_tramo).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a esta_en.
 * ON DELETE RESTRICT: Impide eliminar la fila de tramo mientras esta_en la referencie.
 * @note HU-15.4 y HU-35.4, criterio 2: un tramo con paradas no se elimina, y por eso
 * tampoco su vía.
 */
ALTER TABLE esta_en
    ADD CONSTRAINT fk_esta_en_tramo
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula se_localiza con la ubicación del catálogo compartido.
 * @references ubicacion_geografica
 * @restriction RR-20, RR-31
 *
 * @details La clave foránea compuesta (latitud, longitud, elevacion) exige una
 * referencia existente en ubicacion_geografica (latitud, longitud, elevacion).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a se_localiza.
 * ON DELETE RESTRICT: Impide eliminar la fila de ubicacion_geografica mientras
 * se_localiza la referencie.
 * @note La ubicación y los horarios son los catálogos compartidos de patrimonio-hitos:
 * una ubicación o un horario en uso por una parada no se eliminan. Acción por defecto,
 * ON DELETE RESTRICT, como registra y abre en patrimonio-hitos.
 */
ALTER TABLE se_localiza
    ADD CONSTRAINT fk_se_localiza_ubicacion_geografica
    FOREIGN KEY (latitud, longitud, elevacion)
    REFERENCES ubicacion_geografica (latitud, longitud, elevacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula funciona con el horario del catálogo compartido.
 * @references horario
 * @restriction RR-33, RR-101
 *
 * @details La clave foránea compuesta (dia_semana, hora_apertura, hora_cierre) exige
 * una referencia existente en horario (dia_semana, hora_apertura, hora_cierre).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a funciona.
 * ON DELETE RESTRICT: Impide eliminar la fila de horario mientras funciona la
 * referencie.
 */
ALTER TABLE funciona
    ADD CONSTRAINT fk_funciona_horario
    FOREIGN KEY (dia_semana, hora_apertura, hora_cierre)
    REFERENCES horario (dia_semana, hora_apertura, hora_cierre)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula cercana con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cercana.
 * ON DELETE CASCADE: Elimina las filas dependientes de cercana al eliminar la fila
 * referenciada.
 * @note Eliminar hito (patrimonio-hitos), criterio 1: un hito que no forma parte de
 * rutas ni tiene anclajes, eventos, evaluaciones o incidencias se elimina, aunque tenga
 * paradas cercanas; deja de ser cercano a ellas.
 */
ALTER TABLE cercana
    ADD CONSTRAINT fk_cercana_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE CASCADE;
