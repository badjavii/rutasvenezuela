-- ============================================================
/**
 * @file database/tests/fixtures/hitos-prueba.sql
 * @brief Prepara los hitos ficticios compartidos por las pruebas.
 * @note Fixtures de prueba; distinguir preparación, invocación y aserciones.
 */
-- ============================================================

-- Hitos de prueba completos según las reglas de patrimonio-hitos: cada hito tiene una
-- categoría (RR-13) y su ubicación (RR-14), y es de libre acceso, así que no lleva
-- horario (RR-75). Uso, dentro de un bloque DO:
--   PERFORM pg_temp.crear_hitos('Estado', 'Municipio', 'Parroquia', 'Hito 1', 'Hito 2');
-- La parroquia se crea si no existe; el municipio lo crea la prueba.
-- Se incluye con \ir dentro de una transacción que ya hizo SET LOCAL ROLE rv_owner;
-- el ROLLBACK de esa transacción elimina los datos y la función temporal.

INSERT INTO rutasvzla.categoria VALUES ('Categoría de prueba') ON CONFLICT DO NOTHING;
INSERT INTO rutasvzla.ubicacion_geografica VALUES (0, 0, 0) ON CONFLICT DO NOTHING;

CREATE FUNCTION pg_temp.crear_hitos(p_estado text, p_municipio text, p_parroquia text,
                                    VARIADIC p_hitos text[]) RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
    v_hito text;
BEGIN
    INSERT INTO rutasvzla.parroquia VALUES (p_estado, p_municipio, p_parroquia) ON CONFLICT DO NOTHING;
    FOREACH v_hito IN ARRAY p_hitos LOOP
        INSERT INTO rutasvzla.hito
            VALUES (p_estado, p_municipio, p_parroquia, v_hito, 'Hito de prueba', true, 'disponible', NULL);
        INSERT INTO rutasvzla.clasifica VALUES (p_estado, p_municipio, p_parroquia, v_hito, 'Categoría de prueba');
        INSERT INTO rutasvzla.registra VALUES (p_estado, p_municipio, p_parroquia, v_hito, 0, 0, 0);
    END LOOP;
END
$$;
