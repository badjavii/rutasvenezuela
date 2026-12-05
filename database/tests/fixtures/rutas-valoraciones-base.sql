-- ============================================================
/**
 * @file database/tests/fixtures/rutas-valoraciones-base.sql
 * @brief Prepara la ruta, los visitantes y el comercio que usa la prueba de HU-06.
 * @note Fixtures de prueba; distinguir preparación, invocación y aserciones.
 */
-- ============================================================

-- Ruta dinámica pública 'Ruta' de V-1 en Test EXP / M, con los hitos H1 y H2 de la
-- parroquia P. V-2 la consulta sin ser su autor. El comercio deja :comercio_id para
-- probar una cuenta que no es de visitante.
-- Se incluye con \ir dentro de una transacción que ya hizo SET LOCAL ROLE rv_owner;
-- el ROLLBACK de esa transacción elimina los datos.

\ir hitos-prueba.sql
\ir visitantes-prueba.sql

INSERT INTO estado VALUES ('Test EXP');
INSERT INTO municipio VALUES ('Test EXP', 'M');
SELECT pg_temp.crear_hitos('Test EXP', 'M', 'P', 'H1', 'H2');
INSERT INTO ruta_turistica VALUES ('Test EXP', 'M', 'Ruta', 50, '09:00', 'baja');
INSERT INTO ruta_dinamica VALUES ('Test EXP', 'M', 'Ruta', 'pública', 'a pie');
INSERT INTO crea VALUES ('Test EXP', 'M', 'Ruta', 'V-1');
INSERT INTO conforma VALUES ('Test EXP', 'M', 'Ruta', 'Test EXP', 'M', 'P', 'H1', 1),
                            ('Test EXP', 'M', 'Ruta', 'Test EXP', 'M', 'P', 'H2', 2);

INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS comercio_id \gset
INSERT INTO comercio VALUES ('J-EXP', 'Comercio de prueba', 'gastronómico', 10, 'PS-EXP', '0102-0000-00-0000000000');
INSERT INTO cuenta_comercio VALUES ('J-EXP', :comercio_id);
INSERT INTO ubicado VALUES ('J-EXP', 0, 0, 0);
INSERT INTO horario VALUES ('lunes', '08:00', '18:00') ON CONFLICT DO NOTHING;
INSERT INTO disponible VALUES ('J-EXP', 'lunes', '08:00', '18:00');
