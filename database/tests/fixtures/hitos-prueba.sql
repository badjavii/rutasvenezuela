-- ============================================================
/**
 * @file database/tests/fixtures/hitos-prueba.sql
 *
 * @brief Prepara un constructor temporal de hitos completos para los
 * escenarios de prueba.
 *
 * @spec SDD-TP-06
 *
 * @fixture Una categoría compartida, una ubicación de prueba y la
 * función pg_temp.crear_hitos().
 *
 * @scenario Construir conjuntos de hitos sin repetir la preparación de
 * sus relaciones obligatorias en cada prueba.
 *
 * @expected El consumidor puede crear los hitos solicitados en una
 * parroquia con clasificación y ubicación, sin horarios por ser de
 * libre acceso.
 *
 * @restriction RR-13, RR-14, RR-75
 *
 * @dependencies Tablas territoriales y patrimoniales de las fases 01 y
 * 02 y reglas de fase 03.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner. El municipio de destino debe
 * existir antes de llamar al constructor.
 *
 * @details Se reutilizan la categoría Categoría de prueba y la
 * ubicación (0,0,0). La función recibe una lista variable de nombres,
 * crea la parroquia si hace falta e inserta un hito y sus asociaciones
 * por cada elemento. Su definición pertenece al esquema temporal de la
 * sesión; no incorpora una rutina pública al esquema rutasvzla.
 *
 * @security La función no declara SECURITY DEFINER: opera con los
 * privilegios efectivos del llamador. Las tablas se identifican con
 * rutasvzla explícitamente. No se conceden permisos sobre el
 * constructor a los roles funcionales.
 *
 * @transaction Las operaciones pertenecen a la transacción del script
 * consumidor. El fixture no abre ni confirma una transacción propia.
 * ROLLBACK revierte las filas y el DDL transaccional creados en ella,
 * pero no restaura los valores consumidos de las secuencias ni elimina
 * las variables del cliente psql.
 *
 * @note No es una carga de 05_datos ni un caso de prueba autónomo. Las
 * aserciones corresponden al script que incluye este archivo. No debe
 * reutilizarse sobre registros de prueba ya existentes sin preparar de
 * nuevo el contexto.
 *
 * @see database/03_reglas/patrimonio-hitos.sql
 *
 * @see database/01_tablas/patrimonio-hitos.sql
 *
 * @see database/tests/fixtures/experiencias-prueba.sql
 *
 * @see database/tests/fixtures/rutas-valoraciones-base.sql
 */
-- ============================================================

/**
 * @brief Preparar las referencias compartidas por los hitos.
 *
 * @details Se insertan una categoría y una ubicación de coordenadas
 * nulas en sentido numérico (cero en los tres componentes), no valores
 * SQL NULL. ON CONFLICT DO NOTHING permite conservar las claves si ya
 * existen; no modifica filas previas.
 *
 * @see categoria
 *
 * @see ubicacion_geografica
 */
INSERT INTO rutasvzla.categoria VALUES ('Categoría de prueba') ON CONFLICT DO NOTHING;
INSERT INTO rutasvzla.ubicacion_geografica VALUES (0, 0, 0) ON CONFLICT DO NOTHING;

/**
 * @brief Construir los hitos solicitados y sus asociaciones
 * patrimoniales.
 *
 * @param p_estado Nombre del estado (TEXT).
 *
 * @param p_municipio Nombre del municipio (TEXT).
 *
 * @param p_parroquia Nombre de la parroquia (TEXT).
 *
 * @param p_hitos Lista variádica de nombres de hitos (TEXT[]). Cada
 * argumento adicional se incorpora al arreglo que recorre FOREACH.
 *
 * @return VOID. La función produce efectos de inserción, no devuelve
 * las filas creadas.
 *
 * @pre El municipio, la categoría y la ubicación compartida deben
 * existir. Los nombres de hitos no deben duplicar una clave ya
 * registrada en la parroquia.
 *
 * @details Primero se inserta la parroquia, omitiendo conflictos.
 * FOREACH recorre los nombres e inserta el hito disponible, de libre
 * acceso y sin altura dentro de estructura. clasifica satisface la
 * asociación de categoría de RR-13 y registra la ubicación de RR-14. No
 * se insertan filas en abre, en coherencia con RR-75.
 *
 * @exception unique_violation (23505) Si se intenta insertar un hito
 * cuya clave ya existe. Las restricciones del modelo permanecen
 * aplicables.
 *
 * @security SECURITY INVOKER por defecto. Debe ejecutarse en la sesión
 * que creó la función temporal y con permisos suficientes sobre las
 * relaciones calificadas.
 *
 * @note Desde SQL se invoca mediante SELECT pg_temp.crear_hitos(...);
 * dentro de PL/pgSQL puede utilizarse PERFORM. La función no crea
 * estado ni municipio.
 *
 * @see clasifica
 *
 * @see registra
 */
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