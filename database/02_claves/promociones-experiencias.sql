-- ============================================================
/**
 * @file database/02_claves/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Establece la integridad referencial de experiencias, promotores, guías, rutas
 * y destinos incluidos.
 * @spec SDD-AC-04
 *
 * @tables
 * 1. promueve
 * 2. dirige
 * 3. transcurre
 * 4. incluye
 * 5. incluye_comercio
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

ALTER TABLE promueve
    /**
     * @brief Vincula promueve con la experiencia turística.
     * @references experiencia_turistica
     *
     * @details La clave foránea compuesta (titulo, fecha_activacion) exige una referencia
     * existente en experiencia_turistica (titulo, fecha_activacion).
     * La cascada elimina la asociación, no el comercio promotor.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a promueve.
     * ON DELETE CASCADE: Elimina las filas dependientes de promueve al eliminar la fila
     * referenciada.
     * @note HU-18.4 C2: al retirar la experiencia se eliminan sus cinco tipos de vínculos.
     * Los comercios, el guía, la ruta y los hitos conservan su existencia independiente.
     */
    ADD CONSTRAINT fk_promueve_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula promueve con el comercio.
     * @references comercio
     * @restriction RR-52, RR-69
     *
     * @details La clave foránea (rif_juridico) exige una referencia existente en comercio
     * (rif_juridico).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a promueve.
     * ON DELETE RESTRICT: Impide eliminar la fila de comercio mientras promueve la
     * referencie.
     */
    ADD CONSTRAINT fk_promueve_comercio FOREIGN KEY (rif_juridico)
        REFERENCES comercio (rif_juridico) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE dirige
    /**
     * @brief Vincula dirige con la experiencia turística.
     * @references experiencia_turistica
     *
     * @details La clave foránea compuesta (titulo, fecha_activacion) exige una referencia
     * existente en experiencia_turistica (titulo, fecha_activacion).
     * La cascada elimina la asociación, no el guía.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a dirige.
     * ON DELETE CASCADE: Elimina las filas dependientes de dirige al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_dirige_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula dirige con el guía identificado por RTN y licencia.
     * @references guia
     * @restriction RR-53, RR-70
     *
     * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
     * existente en guia (rtn, codigo_licencia).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a dirige.
     * ON DELETE RESTRICT: Impide eliminar la fila de guia mientras dirige la referencie.
     */
    ADD CONSTRAINT fk_dirige_guia FOREIGN KEY (rtn, codigo_licencia)
        REFERENCES guia (rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE transcurre
    /**
     * @brief Vincula transcurre con la experiencia turística.
     * @references experiencia_turistica
     *
     * @details La clave foránea compuesta (titulo, fecha_activacion) exige una referencia
     * existente en experiencia_turistica (titulo, fecha_activacion).
     * La cascada elimina la asociación, no la ruta.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a transcurre.
     * ON DELETE CASCADE: Elimina las filas dependientes de transcurre al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_transcurre_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula transcurre con la ruta turística.
     * @references ruta_turistica
     * @restriction RR-54, RR-71, RR-126
     *
     * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
     * exige una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
     * nombre_ruta).
     * La FK exige una ruta existente; su especialización o visibilidad se verifica aparte.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a transcurre.
     * ON DELETE RESTRICT: Impide eliminar la fila de ruta_turistica mientras transcurre la
     * referencie.
     */
    ADD CONSTRAINT fk_transcurre_ruta_turistica FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
        REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE incluye
    /**
     * @brief Vincula incluye con la experiencia turística.
     * @references experiencia_turistica
     *
     * @details La clave foránea compuesta (titulo, fecha_activacion) exige una referencia
     * existente en experiencia_turistica (titulo, fecha_activacion).
     * La cascada elimina el vínculo, no el hito.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a incluye.
     * ON DELETE CASCADE: Elimina las filas dependientes de incluye al eliminar la fila
     * referenciada.
     */
    ADD CONSTRAINT fk_incluye_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula incluye con el hito patrimonial.
     * @references hito
     * @restriction RR-124, RR-125, RR-133
     *
     * @details La clave foránea compuesta (nombre_estado, nombre_municipio,
     * nombre_parroquia, nombre_hito) exige una referencia existente en hito (nombre_estado,
     * nombre_municipio, nombre_parroquia, nombre_hito).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a incluye.
     * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras incluye la referencie.
     */
    ADD CONSTRAINT fk_incluye_hito FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE incluye_comercio
    /**
     * @brief Vincula incluye_comercio con la experiencia turística.
     * @references experiencia_turistica
     *
     * @details La clave foránea compuesta (titulo, fecha_activacion) exige una referencia
     * existente en experiencia_turistica (titulo, fecha_activacion).
     * La cascada elimina el vínculo, no el comercio.
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a incluye_comercio.
     * ON DELETE CASCADE: Elimina las filas dependientes de incluye_comercio al eliminar la
     * fila referenciada.
     */
    ADD CONSTRAINT fk_incluye_comercio_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    /**
     * @brief Vincula incluye_comercio con el comercio.
     * @references comercio
     * @restriction RR-124, RR-133
     *
     * @details La clave foránea (rif_juridico) exige una referencia existente en comercio
     * (rif_juridico).
     *
     * @referential
     * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a incluye_comercio.
     * ON DELETE RESTRICT: Impide eliminar la fila de comercio mientras incluye_comercio la
     * referencie.
     */
    ADD CONSTRAINT fk_incluye_comercio_comercio FOREIGN KEY (rif_juridico)
        REFERENCES comercio (rif_juridico) ON UPDATE CASCADE ON DELETE RESTRICT;
