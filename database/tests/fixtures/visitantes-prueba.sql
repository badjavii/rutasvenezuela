-- ============================================================
/**
 * @file database/tests/fixtures/visitantes-prueba.sql
 * @brief Prepara visitantes ficticios para pruebas de identidad y operaciones.
 * @spec SDD-AC-01
 * @fixture Prepara visitantes ficticios para pruebas de identidad y operaciones.
 * @scenario Preparación compartida por los scripts que incluyen este archivo.
 * @expected Los visitantes y las asociaciones creadas quedan disponibles en la transacción.
 * @restriction RR-61, RR-62
 * @pre Ejecutar en el contexto del script consumidor, respetando su rol y transacción.
 */
-- ============================================================

-- Visitantes de prueba V-1 y V-2, cada uno con su cuenta, como exigen RR-61 (una
-- cuenta es de exactamente un actor) y RR-62 (todo visitante tiene su cuenta).
-- Se incluye con \ir dentro de una transacción que ya hizo SET LOCAL ROLE rv_owner;
-- el ROLLBACK de esa transacción los elimina.

DO $$
DECLARE
    v_cedula text;
    v_cuenta integer;
BEGIN
    FOREACH v_cedula IN ARRAY ARRAY['V-1', 'V-2'] LOOP
        INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta INTO v_cuenta;
        INSERT INTO visitante VALUES (v_cedula, 'Nombre', 'Apellido', 'Venezuela', 'español',
                                      '000', 'O+', 'ninguna');
        INSERT INTO cuenta_visitante VALUES (v_cedula, v_cuenta);
    END LOOP;
END
$$;
