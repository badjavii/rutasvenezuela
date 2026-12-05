-- ============================================================
/**
 * @file database/02_claves/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Integridad referencial de promociones experiencias.
 * @note Plantilla pendiente; no constituye implementación.
 */
-- ============================================================

-- 02_claves/promociones-experiencias.sql · Responsable: Valeria Loreto
-- Tablas: experiencia_turistica, promueve, dirige, transcurre, incluye, incluye_comercio
-- Spec: specs/actors-commerce/promociones-experiencias/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-18.4 C2: al retirar la experiencia se eliminan sus cinco tipos de vínculos.
-- Los comercios, el guía, la ruta y los hitos conservan su existencia independiente.

ALTER TABLE promueve
    ADD CONSTRAINT fk_promueve_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_promueve_comercio FOREIGN KEY (rif_juridico)
        REFERENCES comercio (rif_juridico) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE dirige
    ADD CONSTRAINT fk_dirige_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_dirige_guia FOREIGN KEY (rtn, codigo_licencia)
        REFERENCES guia (rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE transcurre
    ADD CONSTRAINT fk_transcurre_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_transcurre_ruta_turistica FOREIGN KEY (nombre_estado, nombre_municipio, nombre_ruta)
        REFERENCES ruta_turistica (nombre_estado, nombre_municipio, nombre_ruta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE incluye
    ADD CONSTRAINT fk_incluye_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_incluye_hito FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
        REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE incluye_comercio
    ADD CONSTRAINT fk_incluye_comercio_experiencia FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_turistica (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_incluye_comercio_comercio FOREIGN KEY (rif_juridico)
        REFERENCES comercio (rif_juridico) ON UPDATE CASCADE ON DELETE RESTRICT;
