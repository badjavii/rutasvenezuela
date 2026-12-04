-- ============================================================
/**
 * @file database/tests/fixtures/cuentas-rutinas.sql
 * @brief Prepara las cuentas ficticias para pruebas de rutinas protegidas.
 * @note Fixtures de prueba; distinguir preparación, invocación y aserciones.
 */
-- ============================================================

-- Cuentas para probar rutinas protegidas: un administrador (A-RUT) y un visitante
-- (V-RUT), cada uno con su cuenta, como exigen RR-61 y RR-62. Deja sus identificadores
-- en las variables de psql :admin_id y :visit_id, para fijar app.id_cuenta.
-- Las tablas de identidad son de actores-identidades (Valeria).
-- Se incluye con \ir dentro de una transacción que ya hizo SET LOCAL ROLE rv_owner;
-- el ROLLBACK de esa transacción las elimina.

INSERT INTO rutasvzla.cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS admin_id \gset
INSERT INTO rutasvzla.administrador VALUES ('A-RUT', 'rutinas@example.org');
INSERT INTO rutasvzla.cuenta_administrador VALUES ('A-RUT', :admin_id);

INSERT INTO rutasvzla.cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS visit_id \gset
INSERT INTO rutasvzla.visitante VALUES ('V-RUT', 'Nombre', 'Apellido', 'Venezuela', 'español',
                                        '000', 'O+', 'ninguna');
INSERT INTO rutasvzla.cuenta_visitante VALUES ('V-RUT', :visit_id);
