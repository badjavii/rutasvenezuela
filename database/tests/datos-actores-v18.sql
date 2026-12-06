-- ============================================================
/**
 * @file database/tests/datos-actores-v18.sql
 * @brief Disponibilidad de datos de actores para V18.
 * @spec SDD-AC-01, SDD-AC-02
 * @test Disponibilidad de datos de actores para V18.
 * @scenario Inspecciona los registros existentes después de cargar el conjunto de
 * demostración.
 * @expected Los datos cargados satisfacen las cantidades y condiciones comprobadas por el
 * script.
 * @pre Ejecutar mediante psql después de build.sql en un entorno de pruebas autorizado.
 * @note 0 apariciones de ASSERT en el archivo; las excepciones y otras verificaciones
 * también forman parte de los casos.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */
-- ============================================================

-- Valeria Loreto · Datos persistentes para recorrer una segunda página en Actores.
BEGIN;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN
    IF (SELECT count(*) FROM visitante JOIN cuenta_visitante USING (cedula_pasaporte)) <= 10
       OR (SELECT count(*) FROM funcionario JOIN cuenta_funcionario USING (cedula_funcionario)
               JOIN pertenece_a USING (cedula_funcionario)) <= 10
       OR (SELECT count(DISTINCT rif_juridico) FROM comercio JOIN cuenta_comercio USING (rif_juridico)
               JOIN ubicado USING (rif_juridico) JOIN disponible USING (rif_juridico)) <= 10 THEN
        RAISE EXCEPTION 'V18 necesita una segunda página de visitantes, funcionarios y comercios con sus asociaciones';
    END IF;
END;
$$;
ROLLBACK;
