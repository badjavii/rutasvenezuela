-- 02_claves/actores-comercios.sql · Responsable: Valeria Loreto
-- Tablas: comercio, cuenta_comercio, ubicado, disponible
-- Spec: specs/actors-commerce/actores-comercios/spec.md (sección 5)
-- ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY de las tablas de esta capacidad.
-- Cada restricción que implementa una RR lleva su comentario -- RR-n.

SET search_path TO rutasvzla, public, extensions;

-- HU-30.4, criterio 1: eliminar un comercio sin experiencias ni credenciales
-- elimina también su cuenta asociada, ubicación y horarios.
ALTER TABLE cuenta_comercio
    ADD CONSTRAINT fk_cuenta_comercio_comercio
    FOREIGN KEY (rif_juridico)
    REFERENCES comercio (rif_juridico)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

ALTER TABLE cuenta_comercio
    ADD CONSTRAINT fk_cuenta_comercio_cuenta
    FOREIGN KEY (id_cuenta)
    REFERENCES cuenta (id_cuenta)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE ubicado
    ADD CONSTRAINT fk_ubicado_comercio
    FOREIGN KEY (rif_juridico)
    REFERENCES comercio (rif_juridico)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- Catálogo compartido: una ubicación en uso por un comercio no se elimina.
ALTER TABLE ubicado
    ADD CONSTRAINT fk_ubicado_ubicacion_geografica
    FOREIGN KEY (latitud, longitud, elevacion)
    REFERENCES ubicacion_geografica (latitud, longitud, elevacion)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE disponible
    ADD CONSTRAINT fk_disponible_comercio
    FOREIGN KEY (rif_juridico)
    REFERENCES comercio (rif_juridico)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- Catálogo compartido: un horario en uso por un comercio no se elimina.
ALTER TABLE disponible
    ADD CONSTRAINT fk_disponible_horario
    FOREIGN KEY (dia_semana, hora_apertura, hora_cierre)
    REFERENCES horario (dia_semana, hora_apertura, hora_cierre)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
