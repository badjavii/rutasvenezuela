-- 02_claves/instituciones-entes.sql · Responsable: Javier Otero
-- Tablas: ente_publico, cuenta_ente_publico, competencia
-- Spec: specs/territory-heritage/instituciones-entes/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

ALTER TABLE cuenta_ente_publico
    ADD CONSTRAINT fk_cuenta_ente_publico_ente_publico
    FOREIGN KEY (rif_institucional)
    REFERENCES ente_publico (rif_institucional)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE competencia
    ADD CONSTRAINT fk_competencia_ente_publico
    FOREIGN KEY (rif_institucional)
    REFERENCES ente_publico (rif_institucional)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE competencia
    ADD CONSTRAINT fk_competencia_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE cuenta_ente_publico
    ADD CONSTRAINT fk_cuenta_ente_publico_cuenta
    FOREIGN KEY (id_cuenta) REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE ON DELETE RESTRICT;

