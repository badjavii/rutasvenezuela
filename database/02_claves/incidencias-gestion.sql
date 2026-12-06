-- ============================================================
/**
 * @file database/02_claves/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Establece la integridad referencial de reportes de incidencias, afectados,
 * generadores, verificadores y cierre.
 * @spec SDD-TP-02
 *
 * @tables
 * 1. genera
 * 2. afecta_hito
 * 3. afecta_tramo
 * 4. verifica
 * 5. prorroga
 * 6. cierra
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
 * @brief Vincula genera con el reporte de incidencia.
 * @references incidencia
 *
 * @details La clave foránea (numero_reporte) exige una referencia existente en
 * incidencia (numero_reporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a genera.
 * ON DELETE RESTRICT: Impide eliminar la fila de incidencia mientras genera la
 * referencie.
 */
ALTER TABLE genera
    ADD CONSTRAINT fk_genera_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula afecta_hito con el reporte de incidencia.
 * @references incidencia
 *
 * @details La clave foránea (numero_reporte) exige una referencia existente en
 * incidencia (numero_reporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a afecta_hito.
 * ON DELETE RESTRICT: Impide eliminar la fila de incidencia mientras afecta_hito la
 * referencie.
 */
ALTER TABLE afecta_hito
    ADD CONSTRAINT fk_afecta_hito_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula afecta_tramo con el reporte de incidencia.
 * @references incidencia
 *
 * @details La clave foránea (numero_reporte) exige una referencia existente en
 * incidencia (numero_reporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a afecta_tramo.
 * ON DELETE RESTRICT: Impide eliminar la fila de incidencia mientras afecta_tramo la
 * referencie.
 */
ALTER TABLE afecta_tramo
    ADD CONSTRAINT fk_afecta_tramo_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula verifica con el reporte de incidencia.
 * @references incidencia
 *
 * @details La clave foránea (numero_reporte) exige una referencia existente en
 * incidencia (numero_reporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a verifica.
 * ON DELETE RESTRICT: Impide eliminar la fila de incidencia mientras verifica la
 * referencie.
 */
ALTER TABLE verifica
    ADD CONSTRAINT fk_verifica_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula prorroga con el reporte de incidencia.
 * @references incidencia
 *
 * @details La clave foránea (numero_reporte) exige una referencia existente en
 * incidencia (numero_reporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a prorroga.
 * ON DELETE RESTRICT: Impide eliminar la fila de incidencia mientras prorroga la
 * referencie.
 */
ALTER TABLE prorroga
    ADD CONSTRAINT fk_prorroga_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula cierra con el reporte de incidencia.
 * @references incidencia
 *
 * @details La clave foránea (numero_reporte) exige una referencia existente en
 * incidencia (numero_reporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cierra.
 * ON DELETE RESTRICT: Impide eliminar la fila de incidencia mientras cierra la
 * referencie.
 */
ALTER TABLE cierra
    ADD CONSTRAINT fk_cierra_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula afecta_hito con el hito patrimonial.
 * @references hito
 * @restriction RR-6, RR-84
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
 * nombre_municipio, nombre_parroquia, nombre_hito).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a afecta_hito.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras afecta_hito la
 * referencie.
 */
ALTER TABLE afecta_hito
    ADD CONSTRAINT fk_afecta_hito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula afecta_tramo con el tramo identificado por su vía y número.
 * @references tramo
 * @restriction RR-84, RR-85
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_via,
 * numero_tramo) exige una referencia existente en tramo (nombre_estado,
 * nombre_municipio, nombre_via, numero_tramo).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a afecta_tramo.
 * ON DELETE RESTRICT: Impide eliminar la fila de tramo mientras afecta_tramo la
 * referencie.
 */
ALTER TABLE afecta_tramo
    ADD CONSTRAINT fk_afecta_tramo_tramo
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula genera con la cuenta lógica.
 * @references cuenta
 * @restriction RR-5, RR-18, RR-86
 *
 * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
 * (id_cuenta).
 * Exige una cuenta existente; los tipos de actor autorizados se comprueban en fase 03.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a genera.
 * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras genera la referencie.
 */
ALTER TABLE genera
    ADD CONSTRAINT fk_genera_cuenta
    FOREIGN KEY (id_cuenta) REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula verifica con el funcionario.
 * @references funcionario
 * @restriction RR-7, RR-87, RR-88
 *
 * @details La clave foránea (cedula_funcionario) exige una referencia existente en
 * funcionario (cedula_funcionario).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a verifica.
 * ON DELETE RESTRICT: Impide eliminar la fila de funcionario mientras verifica la
 * referencie.
 */
ALTER TABLE verifica
    ADD CONSTRAINT fk_verifica_funcionario
    FOREIGN KEY (cedula_funcionario) REFERENCES funcionario (cedula_funcionario)
    ON UPDATE CASCADE ON DELETE RESTRICT;

/**
 * @brief Vincula cierra con el funcionario.
 * @references funcionario
 * @restriction RR-8, RR-89, RR-90
 *
 * @details La clave foránea (cedula_funcionario) exige una referencia existente en
 * funcionario (cedula_funcionario).
 * Exige un funcionario existente; su competencia territorial y autorización se
 * comprueban en fase 03.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cierra.
 * ON DELETE RESTRICT: Impide eliminar la fila de funcionario mientras cierra la
 * referencie.
 */
ALTER TABLE cierra
    ADD CONSTRAINT fk_cierra_funcionario
    FOREIGN KEY (cedula_funcionario) REFERENCES funcionario (cedula_funcionario)
    ON UPDATE CASCADE ON DELETE RESTRICT;
