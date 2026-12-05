-- ============================================================
/**
 * @file database/02_claves/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Integridad referencial de credenciales gestion.
 * @note Plantilla pendiente; no constituye implementación.
 */
-- ============================================================

-- 02_claves/credenciales-gestion.sql · Responsable: Valeria Loreto
-- Tablas: credencial_digital, adquiere, ampara, reserva_hito, reserva_comercio, valida
-- Spec: specs/actors-commerce/credenciales-gestion/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

ALTER TABLE adquiere
    ADD CONSTRAINT fk_adquiere_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_adquiere_visitante FOREIGN KEY (cedula_pasaporte)
        REFERENCES visitante ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE ampara
    ADD CONSTRAINT fk_ampara_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_ampara_experiencia FOREIGN KEY (titulo,fecha_activacion)
        REFERENCES experiencia_turistica ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE reserva_hito
    ADD CONSTRAINT fk_reserva_hito_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_reserva_hito_hito FOREIGN KEY (nombre_estado,nombre_municipio,nombre_parroquia,nombre_hito)
        REFERENCES hito ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE reserva_comercio
    ADD CONSTRAINT fk_reserva_comercio_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_reserva_comercio_comercio FOREIGN KEY (rif_juridico)
        REFERENCES comercio ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE valida
    ADD CONSTRAINT fk_valida_credencial FOREIGN KEY (codigo_credencial)
        REFERENCES credencial_digital ON UPDATE CASCADE ON DELETE CASCADE,
    ADD CONSTRAINT fk_valida_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta ON UPDATE CASCADE ON DELETE RESTRICT;
