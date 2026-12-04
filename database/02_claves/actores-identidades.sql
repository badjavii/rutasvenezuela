-- ============================================================
/**
 * @file database/02_claves/actores-identidades.sql
 * @author Valeria Loreto
 * @brief Integridad referencial de actores identidades.
 * @note Las tablas referenciadas deben existir antes de ejecutar esta fase.
 */
-- ============================================================

-- Identidades de actores · Valeria Loreto · issue #34
SET search_path = rutasvzla, pg_temp;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_visitante.
 * @details Exige claves existentes en visitante, cuenta.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cuenta_visitante
    ADD CONSTRAINT fk_cuenta_visitante_visitante FOREIGN KEY (cedula_pasaporte)
        REFERENCES visitante (cedula_pasaporte) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cuenta_visitante_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_funcionario.
 * @details Exige claves existentes en funcionario, cuenta.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cuenta_funcionario
    ADD CONSTRAINT fk_cuenta_funcionario_funcionario FOREIGN KEY (cedula_funcionario)
        REFERENCES funcionario (cedula_funcionario) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cuenta_funcionario_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de cuenta_administrador.
 * @details Exige claves existentes en administrador, cuenta.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE cuenta_administrador
    ADD CONSTRAINT fk_cuenta_administrador_administrador FOREIGN KEY (cedula_admin)
        REFERENCES administrador (cedula_admin) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cuenta_administrador_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE ON DELETE RESTRICT;

-- ------------------------------------------------------------
/**
 * @brief Integridad referencial de pertenece_a.
 * @details Exige claves existentes en funcionario, ente_publico.
 * @note Acciones declaradas: ON UPDATE CASCADE; ON DELETE RESTRICT.
 */
ALTER TABLE pertenece_a
    ADD CONSTRAINT fk_pertenece_a_funcionario FOREIGN KEY (cedula_funcionario)
        REFERENCES funcionario (cedula_funcionario) ON UPDATE CASCADE ON DELETE RESTRICT,
    ADD CONSTRAINT fk_pertenece_a_ente_publico FOREIGN KEY (rif_institucional)
        REFERENCES ente_publico (rif_institucional) ON UPDATE CASCADE ON DELETE RESTRICT;
