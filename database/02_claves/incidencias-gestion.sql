-- 02_claves/incidencias-gestion.sql · Responsable: Javier Otero
-- Tablas: incidencia, genera, afecta_hito, afecta_tramo, verifica, prorroga, cierra
-- Spec: specs/territory-heritage/incidencias-gestion/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

ALTER TABLE genera
    ADD CONSTRAINT fk_genera_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE afecta_hito
    ADD CONSTRAINT fk_afecta_hito_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE afecta_tramo
    ADD CONSTRAINT fk_afecta_tramo_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE verifica
    ADD CONSTRAINT fk_verifica_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE prorroga
    ADD CONSTRAINT fk_prorroga_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE cierra
    ADD CONSTRAINT fk_cierra_incidencia
    FOREIGN KEY (numero_reporte)
    REFERENCES incidencia (numero_reporte)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE afecta_hito
    ADD CONSTRAINT fk_afecta_hito_hito
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    REFERENCES hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE afecta_tramo
    ADD CONSTRAINT fk_afecta_tramo_tramo
    FOREIGN KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    REFERENCES tramo (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE genera
    ADD CONSTRAINT fk_genera_cuenta
    FOREIGN KEY (id_cuenta) REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE verifica
    ADD CONSTRAINT fk_verifica_funcionario
    FOREIGN KEY (cedula_funcionario) REFERENCES funcionario (cedula_funcionario)
    ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE cierra
    ADD CONSTRAINT fk_cierra_funcionario
    FOREIGN KEY (cedula_funcionario) REFERENCES funcionario (cedula_funcionario)
    ON UPDATE CASCADE ON DELETE RESTRICT;

