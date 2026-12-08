-- ============================================================
/**
 * @file database/02_claves/instituciones-entes.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de entes públicos, cuentas y competencia
 * territorial.
 * @spec SDD-TP-03
 *
 * @tables
 * 1. cuenta_ente_publico
 * 2. competencia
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
 * @brief Vincula cuenta_ente_publico con el ente público.
 * @references ente_publico
 *
 * @details La clave foránea (rif_institucional) exige una referencia existente en
 * ente_publico (rif_institucional).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a
 * cuenta_ente_publico.
 * ON DELETE RESTRICT: Impide eliminar la fila de ente_publico mientras
 * cuenta_ente_publico la referencie.
 */
ALTER TABLE cuenta_ente_publico
    ADD CONSTRAINT fk_cuenta_ente_publico_ente_publico
    FOREIGN KEY (rif_institucional)
    REFERENCES ente_publico (rif_institucional)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula competencia con el ente público.
 * @references ente_publico
 *
 * @details La clave foránea (rif_institucional) exige una referencia existente en
 * ente_publico (rif_institucional).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a competencia.
 * ON DELETE RESTRICT: Impide eliminar la fila de ente_publico mientras competencia la
 * referencie.
 */
ALTER TABLE competencia
    ADD CONSTRAINT fk_competencia_ente_publico
    FOREIGN KEY (rif_institucional)
    REFERENCES ente_publico (rif_institucional)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula competencia con el municipio identificado por estado y nombre.
 * @references municipio
 * @restriction RR-16, RR-82
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio) exige una
 * referencia existente en municipio (nombre_estado, nombre_municipio).
 * La identidad territorial compuesta evita asignar una competencia a un municipio
 * inexistente. La extensión territorial según nivel se verifica en fase 03.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a competencia.
 * ON DELETE RESTRICT: Impide eliminar la fila de municipio mientras competencia la
 * referencie.
 */
ALTER TABLE competencia
    ADD CONSTRAINT fk_competencia_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula cuenta_ente_publico con la cuenta lógica.
 * @references cuenta
 * @restriction RR-4, RR-17, RR-61
 *
 * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
 * (id_cuenta).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a
 * cuenta_ente_publico.
 * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras cuenta_ente_publico la
 * referencie.
 */
ALTER TABLE cuenta_ente_publico
    ADD CONSTRAINT fk_cuenta_ente_publico_cuenta
    FOREIGN KEY (id_cuenta) REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE ON DELETE RESTRICT;
