-- Identidades de actores · Valeria Loreto · issue #34
SET search_path = rutasvzla, pg_temp;

ALTER TABLE cuenta_visitante
    ADD CONSTRAINT fk_cuenta_visitante_visitante FOREIGN KEY (cedula_pasaporte)
        REFERENCES visitante (cedula_pasaporte) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cuenta_visitante_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE cuenta_funcionario
    ADD CONSTRAINT fk_cuenta_funcionario_funcionario FOREIGN KEY (cedula_funcionario)
        REFERENCES funcionario (cedula_funcionario) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cuenta_funcionario_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE cuenta_administrador
    ADD CONSTRAINT fk_cuenta_administrador_administrador FOREIGN KEY (cedula_admin)
        REFERENCES administrador (cedula_admin) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cuenta_administrador_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

ALTER TABLE pertenece_a
    ADD CONSTRAINT fk_pertenece_a_funcionario FOREIGN KEY (cedula_funcionario)
        REFERENCES funcionario (cedula_funcionario) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_pertenece_a_ente_publico FOREIGN KEY (rif_institucional)
        REFERENCES ente_publico (rif_institucional) ON UPDATE CASCADE ON DELETE RESTRICT;
