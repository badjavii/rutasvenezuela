-- ============================================================
/**
 * @file database/02_claves/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Establece la integridad referencial de Identidades de actores, cuentas lógicas
 * y adscripción institucional.
 * @spec SDD-AC-01
 *
 * @tables
 * 1. cuenta_visitante
 * 2. cuenta_funcionario
 * 3. cuenta_administrador
 * 4. pertenece_a
 *
 * @pre Las relaciones de origen y destino de la fase 01 deben existir.
 * @note Las FK garantizan referencias válidas; las participaciones mínimas,
 * exclusividades y condiciones entre relaciones se comprueban aparte.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla y sitúa pg_temp al final de los esquemas explícitos.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path = rutasvzla, pg_temp;

ALTER TABLE cuenta_visitante
    /**
     * @brief Vincula cuenta_visitante con el visitante.
     * @references visitante
     *
     * @details La clave foránea (cedula_pasaporte) exige una referencia existente en
     * visitante (cedula_pasaporte).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_visitante.
     * ON DELETE RESTRICT: Impide eliminar la fila de visitante mientras cuenta_visitante la
     * referencie.
     */
    ADD CONSTRAINT fk_cuenta_visitante_visitante FOREIGN KEY (cedula_pasaporte)
        REFERENCES visitante (cedula_pasaporte) ON UPDATE CASCADE ON DELETE RESTRICT,
    /**
     * @brief Vincula cuenta_visitante con la cuenta lógica.
     * @references cuenta
     * @restriction RR-46, RR-62, RR-61
     *
     * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
     * (id_cuenta).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_visitante.
     * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras cuenta_visitante la
     * referencie.
     */
    ADD CONSTRAINT fk_cuenta_visitante_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE cuenta_funcionario
    /**
     * @brief Vincula cuenta_funcionario con el funcionario.
     * @references funcionario
     *
     * @details La clave foránea (cedula_funcionario) exige una referencia existente en
     * funcionario (cedula_funcionario).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_funcionario.
     * ON DELETE RESTRICT: Impide eliminar la fila de funcionario mientras
     * cuenta_funcionario la referencie.
     */
    ADD CONSTRAINT fk_cuenta_funcionario_funcionario FOREIGN KEY (cedula_funcionario)
        REFERENCES funcionario (cedula_funcionario) ON UPDATE CASCADE ON DELETE RESTRICT,
    /**
     * @brief Vincula cuenta_funcionario con la cuenta lógica.
     * @references cuenta
     * @restriction RR-49, RR-64, RR-61
     *
     * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
     * (id_cuenta).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_funcionario.
     * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras cuenta_funcionario la
     * referencie.
     */
    ADD CONSTRAINT fk_cuenta_funcionario_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE cuenta_administrador
    /**
     * @brief Vincula cuenta_administrador con el administrador.
     * @references administrador
     *
     * @details La clave foránea (cedula_admin) exige una referencia existente en
     * administrador (cedula_admin).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a
     * cuenta_administrador.
     * ON DELETE RESTRICT: Impide eliminar la fila de administrador mientras
     * cuenta_administrador la referencie.
     */
    ADD CONSTRAINT fk_cuenta_administrador_administrador FOREIGN KEY (cedula_admin)
        REFERENCES administrador (cedula_admin) ON UPDATE CASCADE ON DELETE RESTRICT,
    /**
     * @brief Vincula cuenta_administrador con la cuenta lógica.
     * @references cuenta
     * @restriction RR-51, RR-65, RR-61
     *
     * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
     * (id_cuenta).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a
     * cuenta_administrador.
     * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras cuenta_administrador
     * la referencie.
     */
    ADD CONSTRAINT fk_cuenta_administrador_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE pertenece_a
    /**
     * @brief Vincula pertenece_a con el funcionario.
     * @references funcionario
     *
     * @details La clave foránea (cedula_funcionario) exige una referencia existente en
     * funcionario (cedula_funcionario).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a pertenece_a.
     * ON DELETE RESTRICT: Impide eliminar la fila de funcionario mientras pertenece_a la
     * referencie.
     */
    ADD CONSTRAINT fk_pertenece_a_funcionario FOREIGN KEY (cedula_funcionario)
        REFERENCES funcionario (cedula_funcionario) ON UPDATE CASCADE ON DELETE RESTRICT,
    /**
     * @brief Vincula pertenece_a con el ente público.
     * @references ente_publico
     * @restriction RR-50, RR-68
     *
     * @details La clave foránea (rif_institucional) exige una referencia existente en
     * ente_publico (rif_institucional).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a pertenece_a.
     * ON DELETE RESTRICT: Impide eliminar la fila de ente_publico mientras pertenece_a la
     * referencie.
     */
    ADD CONSTRAINT fk_pertenece_a_ente_publico FOREIGN KEY (rif_institucional)
        REFERENCES ente_publico (rif_institucional) ON UPDATE CASCADE ON DELETE RESTRICT;
