-- ============================================================
/**
 * @file database/02_claves/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Integridad referencial de guias contrataciones.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- 02_claves/guias-contrataciones.sql · Responsable: Sebastián Armas
-- Tablas: guia, cuenta_guia, guia_idioma, guia_especialidad, trabaja, sirve, contratacion, contrata_visitante, contrata_guia, contrata_ruta
-- Spec: specs/mobility-routes/guias-contrataciones/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-29.4, criterio 1: eliminar un guía elimina su cuenta, idiomas, especialidades
-- y zonas (sección 8 de la spec).
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_guia.
 * @details Exige claves existentes en guia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE cuenta_guia
    ADD CONSTRAINT fk_cuenta_guia_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de guia_idioma.
 * @details Exige claves existentes en guia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE guia_idioma
    ADD CONSTRAINT fk_guia_idioma_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de guia_especialidad.
 * @details Exige claves existentes en guia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE guia_especialidad
    ADD CONSTRAINT fk_guia_especialidad_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de trabaja.
 * @details Exige claves existentes en guia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE trabaja
    ADD CONSTRAINT fk_trabaja_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- Un municipio con zonas de guías no se elimina: acción por defecto.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de trabaja.
 * @details Exige claves existentes en municipio.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE trabaja
    ADD CONSTRAINT fk_trabaja_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-29.4, criterio 2: un guía adscrito a una ruta no se elimina.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de sirve.
 * @details Exige claves existentes en guia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE sirve
    ADD CONSTRAINT fk_sirve_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-17.4, criterio 1: eliminar una ruta fija elimina sus adscripciones de guías
-- (sección 8 de rutas-gestion). Solo se adscriben guías a rutas fijas (HU-28).
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de sirve.
 * @details Exige claves existentes en ruta_fija.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE CASCADE.
 */
ALTER TABLE sirve
    ADD CONSTRAINT fk_sirve_ruta_fija
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_fija (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- No hay rutinas para eliminar contrataciones: acción por defecto.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de contrata_visitante.
 * @details Exige claves existentes en contratacion.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE contrata_visitante
    ADD CONSTRAINT fk_contrata_visitante_contratacion
    FOREIGN KEY (nro_contratacion)
    REFERENCES contratacion (nro_contratacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de contrata_guia.
 * @details Exige claves existentes en contratacion.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE contrata_guia
    ADD CONSTRAINT fk_contrata_guia_contratacion
    FOREIGN KEY (nro_contratacion)
    REFERENCES contratacion (nro_contratacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de contrata_ruta.
 * @details Exige claves existentes en contratacion.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE contrata_ruta
    ADD CONSTRAINT fk_contrata_ruta_contratacion
    FOREIGN KEY (nro_contratacion)
    REFERENCES contratacion (nro_contratacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-29.4, criterio 2: un guía con contrataciones no se elimina.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de contrata_guia.
 * @details Exige claves existentes en guia.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE contrata_guia
    ADD CONSTRAINT fk_contrata_guia_guia
    FOREIGN KEY (rtn, codigo_licencia)
    REFERENCES guia (rtn, codigo_licencia)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- HU-17.4, criterio 2: una ruta fija con contrataciones de guía no se elimina.
-- VA-3: solo se contratan guías para rutas fijas.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de contrata_ruta.
 * @details Exige claves existentes en ruta_fija.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE contrata_ruta
    ADD CONSTRAINT fk_contrata_ruta_ruta_fija
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
    REFERENCES ruta_fija (nombre_estado, nombre_municipio, nombre_ruta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- RR-23: la cuenta del guía es una cuenta registrada. No se elimina mientras sea
-- la de un guía: la rutina de eliminar guía quita primero el guía (y con él su
-- cuenta_guia) y después la cuenta (sección 8). Igual que cuenta_visitante → cuenta.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_guia.
 * @details Exige claves existentes en cuenta.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cuenta_guia
    ADD CONSTRAINT fk_cuenta_guia_cuenta
    FOREIGN KEY (id_cuenta)
    REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

-- Eliminar visitante (actores-identidades), criterio 2: un visitante con contrataciones de guía no se
-- elimina. Acción por defecto, ON DELETE RESTRICT.
-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de contrata_visitante.
 * @details Exige claves existentes en visitante.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE contrata_visitante
    ADD CONSTRAINT fk_contrata_visitante_visitante
    FOREIGN KEY (cedula_pasaporte)
    REFERENCES visitante (cedula_pasaporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
