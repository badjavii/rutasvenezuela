-- ============================================================
/**
 * @file database/02_claves/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de hitos, categorías, ubicaciones,
 * horarios y tramos.
 * @spec SDD-TP-06
 *
 * @tables
 * 1. hito
 * 2. clasifica
 * 3. registra
 * 4. abre
 * 5. se_ubica_en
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
 * @brief Vincula hito con la parroquia.
 * @references parroquia
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia) exige una referencia existente en parroquia (nombre_estado,
 * nombre_municipio, nombre_parroquia).
 * La identidad territorial incluye el estado y municipio para distinguir parroquias
 * homónimas.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a hito.
 * ON DELETE RESTRICT: Impide eliminar la fila de parroquia mientras hito la referencie.
 */
ALTER TABLE hito
    ADD CONSTRAINT fk_hito_parroquia
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia)
    REFERENCES parroquia (nombre_estado, nombre_municipio, nombre_parroquia)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula clasifica con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a clasifica.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras clasifica la referencie.
 */
ALTER TABLE clasifica
    ADD CONSTRAINT fk_clasifica_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula registra con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a registra.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras registra la referencie.
 */
ALTER TABLE registra
    ADD CONSTRAINT fk_registra_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula abre con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a abre.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras abre la referencie.
 */
ALTER TABLE abre
    ADD CONSTRAINT fk_abre_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula clasifica con la categoría patrimonial.
 * @references categoria
 * @restriction RR-13
 *
 * @details La clave foránea (denominacion) exige una referencia existente en categoria
 * (denominacion).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a clasifica.
 * ON DELETE RESTRICT: Impide eliminar la fila de categoria mientras clasifica la
 * referencie.
 */
ALTER TABLE clasifica
    ADD CONSTRAINT fk_clasifica_categoria
    FOREIGN KEY (denominacion)
    REFERENCES categoria (denominacion)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula registra con la ubicación del catálogo compartido.
 * @references ubicacion_geografica
 * @restriction RR-1, RR-14
 *
 * @details La clave foránea compuesta (latitud, longitud, elevacion) exige una
 * referencia existente en ubicacion_geografica (latitud, longitud, elevacion).
 * El catálogo puede compartir coordenadas entre hitos, paradas y comercios. La FK no
 * exige que cada hito tenga una fila en registra.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a registra.
 * ON DELETE RESTRICT: Impide eliminar la fila de ubicacion_geografica mientras registra
 * la referencie.
 */
ALTER TABLE registra
    ADD CONSTRAINT fk_registra_ubicacion
    FOREIGN KEY (latitud, longitud, elevacion)
    REFERENCES ubicacion_geografica (latitud, longitud, elevacion)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula abre con el intervalo del catálogo compartido.
 * @references horario
 * @restriction RR-75, RR-77
 *
 * @details La clave foránea compuesta (dia_semana, hora_apertura, hora_cierre) exige
 * una referencia existente en horario (dia_semana, hora_apertura, hora_cierre).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a abre.
 * ON DELETE RESTRICT: Impide eliminar la fila de horario mientras abre la referencie.
 */
ALTER TABLE abre
    ADD CONSTRAINT fk_abre_horario
    FOREIGN KEY (dia_semana, hora_apertura, hora_cierre)
    REFERENCES horario (dia_semana, hora_apertura, hora_cierre)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula se_ubica_en con el hito patrimonial.
 * @references hito
 *
 * @details La clave foránea compuesta (estado_hito, municipio_hito, parroquia_hito,
 * nombre_hito) exige una referencia existente en hito (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a se_ubica_en.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras se_ubica_en la
 * referencie.
 */
ALTER TABLE se_ubica_en
    ADD CONSTRAINT fk_se_ubica_en_hito
    FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula se_ubica_en con el tramo.
 * @references tramo
 * @restriction RR-2, RR-79
 *
 * @details La clave foránea compuesta (estado_tramo, municipio_tramo, nombre_via,
 * numero_tramo) exige una referencia existente en tramo (nombre_estado,
 * nombre_municipio, nombre_via, numero_tramo).
 * La clave compuesta identifica un tramo concreto. La igualdad de municipio con el hito
 * se verifica mediante reglas adicionales.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a se_ubica_en.
 * ON DELETE RESTRICT: Impide eliminar la fila de tramo mientras se_ubica_en la
 * referencie.
 */
ALTER TABLE se_ubica_en
    ADD CONSTRAINT fk_se_ubica_en_tramo
    FOREIGN KEY (estado_tramo, municipio_tramo, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE ON DELETE RESTRICT;
