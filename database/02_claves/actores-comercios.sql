-- ============================================================
/**
 * @file database/02_claves/actores-comercios.sql
 * @author Valeria Loreto
 * @brief Establece la integridad referencial de Comercios, sus cuentas y catálogos
 * compartidos de ubicación y horarios.
 * @spec SDD-AC-02
 *
 * @tables
 * 1. cuenta_comercio
 * 2. ubicado
 * 3. disponible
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
 * @brief Vincula cuenta_comercio con el comercio.
 * @references comercio
 *
 * @details La clave foránea (rif_juridico) exige una referencia existente en comercio
 * (rif_juridico).
 * La cascada elimina la asociación, no la fila de cuenta referenciada; la rutina de
 * eliminación gestiona la cuenta lógica.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_comercio.
 * ON DELETE CASCADE: Elimina las filas dependientes de cuenta_comercio al eliminar la
 * fila referenciada.
 * @note HU-30.4, criterio 1: eliminar un comercio sin experiencias ni credenciales
 * elimina también su cuenta asociada, ubicación y horarios.
 */
ALTER TABLE cuenta_comercio
    ADD CONSTRAINT fk_cuenta_comercio_comercio
    FOREIGN KEY (rif_juridico)
    REFERENCES comercio (rif_juridico)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula cuenta_comercio con la cuenta lógica.
 * @references cuenta
 * @restriction RR-47, RR-63, RR-61
 *
 * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
 * (id_cuenta).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_comercio.
 * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras cuenta_comercio la
 * referencie.
 */
ALTER TABLE cuenta_comercio
    ADD CONSTRAINT fk_cuenta_comercio_cuenta
    FOREIGN KEY (id_cuenta)
    REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula ubicado con el comercio.
 * @references comercio
 *
 * @details La clave foránea (rif_juridico) exige una referencia existente en comercio
 * (rif_juridico).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ubicado.
 * ON DELETE CASCADE: Elimina las filas dependientes de ubicado al eliminar la fila
 * referenciada.
 */
ALTER TABLE ubicado
    ADD CONSTRAINT fk_ubicado_comercio
    FOREIGN KEY (rif_juridico)
    REFERENCES comercio (rif_juridico)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula ubicado con la ubicación del catálogo compartido.
 * @references ubicacion_geografica
 * @restriction RR-48, RR-66
 *
 * @details La clave foránea compuesta (latitud, longitud, elevacion) exige una
 * referencia existente en ubicacion_geografica (latitud, longitud, elevacion).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ubicado.
 * ON DELETE RESTRICT: Impide eliminar la fila de ubicacion_geografica mientras ubicado
 * la referencie.
 * @note Catálogo compartido: una ubicación en uso por un comercio no se elimina.
 */
ALTER TABLE ubicado
    ADD CONSTRAINT fk_ubicado_ubicacion_geografica
    FOREIGN KEY (latitud, longitud, elevacion)
    REFERENCES ubicacion_geografica (latitud, longitud, elevacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula disponible con el comercio.
 * @references comercio
 *
 * @details La clave foránea (rif_juridico) exige una referencia existente en comercio
 * (rif_juridico).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a disponible.
 * ON DELETE CASCADE: Elimina las filas dependientes de disponible al eliminar la fila
 * referenciada.
 */
ALTER TABLE disponible
    ADD CONSTRAINT fk_disponible_comercio
    FOREIGN KEY (rif_juridico)
    REFERENCES comercio (rif_juridico)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula disponible con el horario del catálogo compartido.
 * @references horario
 * @restriction RR-67, RR-119
 *
 * @details La clave foránea compuesta (dia_semana, hora_apertura, hora_cierre) exige
 * una referencia existente en horario (dia_semana, hora_apertura, hora_cierre).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a disponible.
 * ON DELETE RESTRICT: Impide eliminar la fila de horario mientras disponible la
 * referencie.
 * @note Catálogo compartido: un horario en uso por un comercio no se elimina.
 */
ALTER TABLE disponible
    ADD CONSTRAINT fk_disponible_horario
    FOREIGN KEY (dia_semana, hora_apertura, hora_cierre)
    REFERENCES horario (dia_semana, hora_apertura, hora_cierre)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
