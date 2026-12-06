-- ============================================================
/**
 * @file database/02_claves/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Establece la integridad referencial de rutas, especializaciones, secuencia y
 * autoría.
 * @spec SDD-MR-04
 *
 * @tables
 * 1. ruta_turistica
 * 2. ruta_fija
 * 3. ruta_dinamica
 * 4. conforma
 * 5. usa
 * 6. crea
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
 * @brief Vincula ruta_turistica con el municipio.
 * @references municipio
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio) exige una
 * referencia existente en municipio (nombre_estado, nombre_municipio).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ruta_turistica.
 * ON DELETE RESTRICT: Impide eliminar la fila de municipio mientras ruta_turistica la
 * referencie.
 * @note La ruta está en un municipio registrado; un municipio con rutas no se elimina.
 */
ALTER TABLE ruta_turistica
    ADD CONSTRAINT fk_ruta_turistica_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula ruta_fija con la ruta turística.
 * @references ruta_turistica
 * @restriction RR-35, RR-107
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 * El vínculo implementa la referencia del subtipo a su supertipo; no garantiza por sí
 * solo especialización total y disjunta.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ruta_fija.
 * ON DELETE CASCADE: Elimina las filas dependientes de ruta_fija al eliminar la fila
 * referenciada.
 * @note HU-17.4, criterio 1, y HU-25.4, criterio 2: eliminar la ruta elimina su tipo,
 * su secuencia y su creador. Lo que la bloquea son sobre, contrata_ruta, transcurre y
 * evalua_ruta (ON DELETE RESTRICT, en sus capacidades).
 */
ALTER TABLE ruta_fija
    ADD CONSTRAINT fk_ruta_fija_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula ruta_dinamica con la ruta turística.
 * @references ruta_turistica
 * @restriction RR-35, RR-36
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 * El vínculo implementa la referencia del subtipo a su supertipo; no garantiza por sí
 * solo especialización total y disjunta.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a ruta_dinamica.
 * ON DELETE CASCADE: Elimina las filas dependientes de ruta_dinamica al eliminar la
 * fila referenciada.
 */
ALTER TABLE ruta_dinamica
    ADD CONSTRAINT fk_ruta_dinamica_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula conforma con la ruta turística.
 * @references ruta_turistica
 * @restriction RR-34, RR-108, RR-109
 *
 * @details La clave foránea compuesta (estado_ruta, municipio_ruta, nombre_ruta) exige
 * una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a conforma.
 * ON DELETE CASCADE: Elimina las filas dependientes de conforma al eliminar la fila
 * referenciada.
 */
ALTER TABLE conforma
    ADD CONSTRAINT fk_conforma_ruta_turistica
    FOREIGN KEY (estado_ruta, municipio_ruta, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula usa con la ruta turística.
 * @references ruta_turistica
 * @restriction RR-108, RR-109, RR-110
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_turistica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a usa.
 * ON DELETE CASCADE: Elimina las filas dependientes de usa al eliminar la fila
 * referenciada.
 */
ALTER TABLE usa
    ADD CONSTRAINT fk_usa_ruta_turistica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula crea con la especialización de ruta dinámica.
 * @references ruta_dinamica
 * @restriction RR-36
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_dinamica (nombre_estado, nombre_municipio,
 * nombre_ruta).
 * La referencia al subtipo evita asignar un creador mediante esta relación a una ruta
 * exclusivamente fija.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a crea.
 * ON DELETE CASCADE: Elimina las filas dependientes de crea al eliminar la fila
 * referenciada.
 */
ALTER TABLE crea
    ADD CONSTRAINT fk_crea_ruta_dinamica
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_dinamica (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula usa con la parada de transporte.
 * @references parada_transporte
 *
 * @details La clave foránea (codigo_terminal) exige una referencia existente en
 * parada_transporte (codigo_terminal).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a usa.
 * ON DELETE RESTRICT: Impide eliminar la fila de parada_transporte mientras usa la
 * referencie.
 * @note HU-16.4, criterio 2: una parada que forma parte de una ruta no se elimina.
 */
ALTER TABLE usa
    ADD CONSTRAINT fk_usa_parada_transporte
    FOREIGN KEY (codigo_terminal)
    REFERENCES parada_transporte (codigo_terminal)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula conforma con el hito patrimonial.
 * @references hito
 * @restriction RR-34, RR-111
 *
 * @details La clave foránea compuesta (estado_hito, municipio_hito, parroquia_hito,
 * nombre_hito) exige una referencia existente en hito (nombre_estado, nombre_municipio,
 * nombre_parroquia, nombre_hito).
 * La cascada de actualización preserva la secuencia cuando cambia la clave del hito. La
 * coherencia municipal del origen se comprueba de forma diferida.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a conforma.
 * ON DELETE RESTRICT: Impide eliminar la fila de hito mientras conforma la referencie.
 * @note Eliminar hito (patrimonio-hitos), criterio 2: un hito que forma parte de una
 * ruta no se elimina. Renombrar el hito o su municipio llega a la secuencia (HU-10.3,
 * HU-33.3); RR-111 lo ve consistente al confirmar.
 */
ALTER TABLE conforma
    ADD CONSTRAINT fk_conforma_hito
    FOREIGN KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula crea con el visitante.
 * @references visitante
 * @restriction RR-22, RR-36
 *
 * @details La clave foránea (cedula_pasaporte) exige una referencia existente en
 * visitante (cedula_pasaporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a crea.
 * ON DELETE RESTRICT: Impide eliminar la fila de visitante mientras crea la referencie.
 * @note Eliminar visitante (actores-identidades), criterio 2: un visitante con rutas
 * propias no se elimina. Acción explícita ON DELETE RESTRICT.
 */
ALTER TABLE crea
    ADD CONSTRAINT fk_crea_visitante
    FOREIGN KEY (cedula_pasaporte)
    REFERENCES visitante (cedula_pasaporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
