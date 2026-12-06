-- ============================================================
/**
 * @file database/02_claves/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Establece la integridad referencial de guías, zonas, adscripciones y
 * contrataciones.
 * @spec SDD-MR-01
 *
 * @tables
 * 1. cuenta_guia
 * 2. guia_idioma
 * 3. guia_especialidad
 * 4. trabaja
 * 5. sirve
 * 6. contrata_visitante
 * 7. contrata_guia
 * 8. contrata_ruta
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
 * @brief Vincula cuenta_guia con el guía identificado por RTN y licencia.
 * @references guia
 *
 * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
 * existente en guia (rtn, codigo_licencia).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_guia.
 * ON DELETE CASCADE: Elimina las filas dependientes de cuenta_guia al eliminar la fila
 * referenciada.
 * @note HU-29.4, criterio 1: eliminar un guía elimina su cuenta, idiomas,
 * especialidades y zonas (sección 8 de la spec).
 */
ALTER TABLE cuenta_guia
    ADD CONSTRAINT fk_cuenta_guia_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula guia_idioma con el guía identificado por RTN y licencia.
 * @references guia
 * @restriction RR-38
 *
 * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
 * existente en guia (rtn, codigo_licencia).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a guia_idioma.
 * ON DELETE CASCADE: Elimina las filas dependientes de guia_idioma al eliminar la fila
 * referenciada.
 */
ALTER TABLE guia_idioma
    ADD CONSTRAINT fk_guia_idioma_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula guia_especialidad con el guía identificado por RTN y licencia.
 * @references guia
 * @restriction RR-39
 *
 * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
 * existente en guia (rtn, codigo_licencia).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a guia_especialidad.
 * ON DELETE CASCADE: Elimina las filas dependientes de guia_especialidad al eliminar la
 * fila referenciada.
 */
ALTER TABLE guia_especialidad
    ADD CONSTRAINT fk_guia_especialidad_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula trabaja con el guía identificado por RTN y licencia.
 * @references guia
 *
 * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
 * existente en guia (rtn, codigo_licencia).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a trabaja.
 * ON DELETE CASCADE: Elimina las filas dependientes de trabaja al eliminar la fila
 * referenciada.
 */
ALTER TABLE trabaja
    ADD CONSTRAINT fk_trabaja_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula trabaja con el municipio identificado por estado y nombre.
 * @references municipio
 * @restriction RR-40, RR-117
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio) exige una
 * referencia existente en municipio (nombre_estado, nombre_municipio).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a trabaja.
 * ON DELETE RESTRICT: Impide eliminar la fila de municipio mientras trabaja la
 * referencie.
 * @note Un municipio con zonas de guías no se elimina: acción explícita RESTRICT.
 */
ALTER TABLE trabaja
    ADD CONSTRAINT fk_trabaja_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula sirve con el guía identificado por RTN y licencia.
 * @references guia
 *
 * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
 * existente en guia (rtn, codigo_licencia).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a sirve.
 * ON DELETE RESTRICT: Impide eliminar la fila de guia mientras sirve la referencie.
 * @note HU-29.4, criterio 2: un guía adscrito a una ruta no se elimina.
 */
ALTER TABLE sirve
    ADD CONSTRAINT fk_sirve_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula sirve con la especialización de ruta fija.
 * @references ruta_fija
 * @restriction RR-117, RR-118
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_fija (nombre_estado, nombre_municipio,
 * nombre_ruta).
 * La referencia a ruta_fija, no a ruta_turistica, limita la adscripción a la
 * especialización fija. La competencia del guía requiere otra comprobación.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a sirve.
 * ON DELETE CASCADE: Elimina las filas dependientes de sirve al eliminar la fila
 * referenciada.
 * @note HU-17.4, criterio 1: eliminar una ruta fija elimina sus adscripciones de guías
 * (sección 8 de rutas-gestion). Solo se adscriben guías a rutas fijas (HU-28).
 */
ALTER TABLE sirve
    ADD CONSTRAINT fk_sirve_ruta_fija
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_fija (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

/**
 * @brief Vincula contrata_visitante con la contratación.
 * @references contratacion
 *
 * @details La clave foránea (nro_contratacion) exige una referencia existente en
 * contratacion (nro_contratacion).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a contrata_visitante.
 * ON DELETE RESTRICT: Impide eliminar la fila de contratacion mientras
 * contrata_visitante la referencie.
 * @note No hay rutinas para eliminar contrataciones: acción explícita RESTRICT.
 */
ALTER TABLE contrata_visitante
    ADD CONSTRAINT fk_contrata_visitante_contratacion
    FOREIGN KEY (nro_contratacion)
    REFERENCES contratacion (nro_contratacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula contrata_guia con la contratación.
 * @references contratacion
 *
 * @details La clave foránea (nro_contratacion) exige una referencia existente en
 * contratacion (nro_contratacion).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a contrata_guia.
 * ON DELETE RESTRICT: Impide eliminar la fila de contratacion mientras contrata_guia la
 * referencie.
 */
ALTER TABLE contrata_guia
    ADD CONSTRAINT fk_contrata_guia_contratacion
    FOREIGN KEY (nro_contratacion)
    REFERENCES contratacion (nro_contratacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula contrata_ruta con la contratación.
 * @references contratacion
 *
 * @details La clave foránea (nro_contratacion) exige una referencia existente en
 * contratacion (nro_contratacion).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a contrata_ruta.
 * ON DELETE RESTRICT: Impide eliminar la fila de contratacion mientras contrata_ruta la
 * referencie.
 */
ALTER TABLE contrata_ruta
    ADD CONSTRAINT fk_contrata_ruta_contratacion
    FOREIGN KEY (nro_contratacion)
    REFERENCES contratacion (nro_contratacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula contrata_guia con el guía identificado por RTN y licencia.
 * @references guia
 * @restriction RR-25, RR-42, RR-118
 *
 * @details La clave foránea compuesta (rtn, codigo_licencia) exige una referencia
 * existente en guia (rtn, codigo_licencia).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a contrata_guia.
 * ON DELETE RESTRICT: Impide eliminar la fila de guia mientras contrata_guia la
 * referencie.
 * @note HU-29.4, criterio 2: un guía con contrataciones no se elimina.
 */
ALTER TABLE contrata_guia
    ADD CONSTRAINT fk_contrata_guia_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula contrata_ruta con la especialización de ruta fija.
 * @references ruta_fija
 * @restriction RR-26, RR-43, RR-118
 *
 * @details La clave foránea compuesta (nombre_estado, nombre_municipio, nombre_ruta)
 * exige una referencia existente en ruta_fija (nombre_estado, nombre_municipio,
 * nombre_ruta).
 * La referencia exige una ruta fija y conserva las contrataciones existentes al impedir
 * eliminar la ruta referenciada.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a contrata_ruta.
 * ON DELETE RESTRICT: Impide eliminar la fila de ruta_fija mientras contrata_ruta la
 * referencie.
 * @note HU-17.4, criterio 2: una ruta fija con contrataciones de guía no se elimina.
 * VA-3: solo se contratan guías para rutas fijas.
 */
ALTER TABLE contrata_ruta
    ADD CONSTRAINT fk_contrata_ruta_ruta_fija
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_fija (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula cuenta_guia con la cuenta lógica.
 * @references cuenta
 * @restriction RR-23, RR-37, RR-61
 *
 * @details La clave foránea (id_cuenta) exige una referencia existente en cuenta
 * (id_cuenta).
 * Eliminar el guía puede borrar su asociación, pero no borra por sí solo la cuenta
 * lógica. La rutina de eliminación gestiona esa cuenta por separado.
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a cuenta_guia.
 * ON DELETE RESTRICT: Impide eliminar la fila de cuenta mientras cuenta_guia la
 * referencie.
 * @note RR-23: la cuenta del guía es una cuenta registrada. No se elimina mientras sea
 * la de un guía: la rutina de eliminar guía quita primero el guía (y con él su
 */
ALTER TABLE cuenta_guia
    ADD CONSTRAINT fk_cuenta_guia_cuenta
    FOREIGN KEY (id_cuenta)
    REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

/**
 * @brief Vincula contrata_visitante con el visitante.
 * @references visitante
 * @restriction RR-24, RR-41
 *
 * @details La clave foránea (cedula_pasaporte) exige una referencia existente en
 * visitante (cedula_pasaporte).
 *
 * @referential
 * ON UPDATE CASCADE: Propaga los cambios de la clave referenciada a contrata_visitante.
 * ON DELETE RESTRICT: Impide eliminar la fila de visitante mientras contrata_visitante
 * la referencie.
 * @note Eliminar visitante (actores-identidades), criterio 2: un visitante con
 * contrataciones de guía no se elimina. acción explícita ON DELETE RESTRICT.
 */
ALTER TABLE contrata_visitante
    ADD CONSTRAINT fk_contrata_visitante_visitante
    FOREIGN KEY (cedula_pasaporte)
    REFERENCES visitante (cedula_pasaporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
