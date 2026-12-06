-- ============================================================
/**
 * @file database/02_claves/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Establece la integridad referencial de vías, modos, tramos y conexiones.
 * @spec SDD-MR-03
 *
 * @tables
 * 1. via
 * 2. via_modo
 * 3. tramo
 * 4. conecta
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
 * @brief Vincula via con el municipio.
 * @references municipio
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio) exige una
 * referencia existente en municipio (nombre_estado, nombre_municipio).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a via.
 * ON DELETE RESTRICT: Impide eliminar la fila de municipio mientras via la referencie.
 * @note HU-15.1, criterio 2: la vía está en un municipio registrado. Un municipio con
 * vías no se elimina.
 */
ALTER TABLE via
    ADD CONSTRAINT fk_via_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula via_modo con la vía.
 * @references via
 * @restriction RR-30
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_via)
 * exige una referencia existente en via (nombre_estado, nombre_municipio, nombre_via).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a via_modo.
 * ON DELETE CASCADE: Elimina las filas dependientes de via_modo al eliminar la fila
 * referenciada.
 * @note HU-15.4, criterio 1: eliminar la vía elimina sus modos.
 */
ALTER TABLE via_modo
    ADD CONSTRAINT fk_via_modo_via
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula tramo con la vía.
 * @references via
 * @restriction RR-29
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_via)
 * exige una referencia existente en via (nombre_estado, nombre_municipio, nombre_via).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a tramo.
 * ON DELETE CASCADE: Elimina las filas dependientes de tramo al eliminar la fila
 * referenciada.
 * @note HU-15.4, criterio 1: eliminar la vía elimina sus tramos.
 */
ALTER TABLE tramo
    ADD CONSTRAINT fk_tramo_via
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via)
    REFERENCES via (nombre_estado, nombre_municipio, nombre_via)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula conecta con el tramo.
 * @references tramo
 * @restriction RR-103
 *
 * @details La clave foránea compuesta (estado_origen, municipio_origen, via_origen,
 * tramo_origen) exige una referencia existente en tramo (nombre_estado,
 * nombre_municipio, nombre_via, numero_tramo).
 * La referencia identifica el extremo origen de la interrelación recursiva. La
 * prohibición de conectar un tramo consigo mismo pertenece al CHECK de fase 01.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a conecta.
 * ON DELETE CASCADE: Elimina las filas dependientes de conecta al eliminar la fila
 * referenciada.
 * @note HU-35.4, criterio 1: eliminar un tramo elimina sus conexiones.
 */
ALTER TABLE conecta
    ADD CONSTRAINT fk_conecta_tramo_origen
    FOREIGN KEY (estado_origen, municipio_origen, via_origen, tramo_origen)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula conecta con el tramo.
 * @references tramo
 * @restriction RR-103
 *
 * @details La clave foránea compuesta (estado_destino, municipio_destino, via_destino,
 * tramo_destino) exige una referencia existente en tramo (nombre_estado,
 * nombre_municipio, nombre_via, numero_tramo).
 * La referencia identifica el extremo destino de la interrelación recursiva; ambos
 * extremos deben existir.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a conecta.
 * ON DELETE CASCADE: Elimina las filas dependientes de conecta al eliminar la fila
 * referenciada.
 */
ALTER TABLE conecta
    ADD CONSTRAINT fk_conecta_tramo_destino
    FOREIGN KEY (estado_destino, municipio_destino, via_destino, tramo_destino)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE CASCADE;
