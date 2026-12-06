-- ============================================================
/**
 * @file database/02_claves/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Establece la integridad referencial de Adquisición, destinos, experiencias y
 * cuentas validadoras de credenciales.
 * @spec SDD-AC-03
 *
 * @tables
 * 1. adquiere
 * 2. ampara
 * 3. reserva_hito
 * 4. reserva_comercio
 * 5. valida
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

ALTER TABLE adquiere
    /**
     * @brief Vincula adquiere con la credencial digital.
     * @references credencial_digital
     *
     * @details La clave foránea (codigo_credencial) exige una referencia existente en
     * credencial_digital mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a adquiere.
     * ON DELETE CASCADE: Elimina las filas dependientes de adquiere al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_adquiere_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula adquiere con el visitante.
     * @references visitante
     * @restriction RR-55, RR-72
     *
     * @details La clave foránea (cedula_pasaporte) exige una referencia existente en
     * visitante mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a adquiere.
     * ON DELETE RESTRICT: Impide eliminar la fila de visitante mientras adquiere la
     * referencie.
     */
    ADD CONSTRAINT fk_adquiere_visitante FOREIGN KEY (cedula_pasaporte)
        REFERENCES visitante ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE ampara
    /**
     * @brief Vincula ampara con la credencial digital.
     * @references credencial_digital
     *
     * @details La clave foránea (codigo_credencial) exige una referencia existente en
     * credencial_digital mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ampara.
     * ON DELETE CASCADE: Elimina las filas dependientes de ampara al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_ampara_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula ampara con la experiencia turística.
     * @references experiencia_turistica
     * @restriction RR-56, RR-133, RR-134
     *
     * @details La clave foránea compuesta (titulo, fecha_activacion) exige una referencia
     * existente en experiencia_turistica mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ampara.
     * ON DELETE RESTRICT: Impide eliminar la fila de experiencia_turistica mientras ampara
     * la referencie.
     */
    ADD CONSTRAINT fk_ampara_experiencia FOREIGN KEY (titulo,fecha_activacion)
        REFERENCES experiencia_turistica ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE reserva_hito
    /**
     * @brief Vincula reserva_hito con la credencial digital.
     * @references credencial_digital
     *
     * @details La clave foránea (codigo_credencial) exige una referencia existente en
     * credencial_digital mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a reserva_hito.
     * ON DELETE CASCADE: Elimina las filas dependientes de reserva_hito al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_reserva_hito_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula reserva_hito con el hito patrimonial.
     * @references hito
     * @restriction RR-57, RR-128, RR-132, RR-133
     *
     * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
     * nombre_parroquia, nombre_hito) exige una referencia existente en hito mediante su
     * clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a reserva_hito.
     * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras reserva_hito la
     * referencie.
     */
    ADD CONSTRAINT fk_reserva_hito_hito FOREIGN KEY (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)
        REFERENCES hito ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE reserva_comercio
    /**
     * @brief Vincula reserva_comercio con la credencial digital.
     * @references credencial_digital
     *
     * @details La clave foránea (codigo_credencial) exige una referencia existente en
     * credencial_digital mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a reserva_comercio.
     * ON DELETE CASCADE: Elimina las filas dependientes de reserva_comercio al eliminar la
     * fila referenciada.
     */
    ADD CONSTRAINT fk_reserva_comercio_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula reserva_comercio con el comercio.
     * @references comercio
     * @restriction RR-58, RR-128, RR-130, RR-132, RR-133
     *
     * @details La clave foránea (rif_juridico) exige una referencia existente en comercio
     * mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a reserva_comercio.
     * ON DELETE RESTRICT: Impide eliminar la fila de comercio mientras reserva_comercio la
     * referencie.
     */
    ADD CONSTRAINT fk_reserva_comercio_comercio FOREIGN KEY (rif_juridico)
        REFERENCES comercio ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE valida
    /**
     * @brief Vincula valida con la credencial digital.
     * @references credencial_digital
     *
     * @details La clave foránea (codigo_credencial) exige una referencia existente en
     * credencial_digital mediante su clave primaria.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a valida.
     * ON DELETE CASCADE: Elimina las filas dependientes de valida al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_valida_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula valida con la cuenta lógica.
     * @references cuenta
     * @restriction RR-59, RR-73, RR-129, RR-130
     *
     * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
     * mediante su clave primaria.
     * La FK exige una cuenta existente, pero no garantiza que sea de guía o comercio ni que
     * coincida con el comercio reservado.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a valida.
     * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras valida la referencie.
     */
    ADD CONSTRAINT fk_valida_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta ON UPDATE CASCADE ON DELETE RESTRICT;
