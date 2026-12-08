-- ============================================================
/**
 * @file database/tests/datos-actores-v18.sql
 *
 * @brief Verifica la disponibilidad de actores con asociaciones para
 * V18.
 *
 * @spec SDD-AC-01, SDD-AC-02
 *
 * @test Inspección de los datos persistentes de demostración, sin
 * insertar filas de ensayo.
 *
 * @scenario Cuenta visitantes con cuenta, funcionarios con cuenta y
 * adscripción, y RIF distintos de comercios con cuenta, ubicación y
 * disponibilidad.
 *
 * @expected Cada uno de los tres recuentos debe superar diez; en caso
 * contrario se lanza una excepción.
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo no deben
 * estar ocupados.
 *
 * @details Las comprobaciones inspeccionan los resultados y señalan las
 * discrepancias mediante ASSERT o RAISE EXCEPTION.
 *
 * @transaction BEGIN y ROLLBACK delimitan la prueba. Las comprobaciones
 * diferidas solo se fuerzan donde el script utiliza SET CONSTRAINTS ALL
 * IMMEDIATE; ROLLBACK no las ejecuta como si fuera COMMIT.
 *
 * @security La comprobación requiere el contexto autorizado de pruebas;
 * no concede acceso permanente a cuentas de la aplicación.
 *
 * @note El archivo comprueba una condición necesaria para la segunda
 * página, no ejecuta la paginación ni verifica ordenamiento o filtros
 * de la interfaz. El comentario original atribuye el escenario a
 * Valeria Loreto, sin declarar @author.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/05_datos/actores-v18.sql
 *
 * @see database/05_datos/instituciones-entes.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Las operaciones permanecen en la misma transacción hasta
 * ROLLBACK; no se confirma la preparación.
 */
BEGIN;

/**
 * @brief Configurar la resolución de nombres de la prueba.
 *
 * @details Prioriza rutasvzla y conserva los demás esquemas de la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Los esquemas de búsqueda deben pertenecer a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Contar los actores completos para la segunda página.
 *
 * @details Los JOIN internos excluyen visitantes sin cuenta y
 * funcionarios sin cuenta o adscripción. Para comercios, DISTINCT evita
 * multiplicar un RIF por sus franjas de disponibilidad. La condición OR
 * falla si cualquiera de las tres cantidades es menor o igual a diez.
 *
 * @expected Más de diez registros en cada categoría; de lo contrario,
 * RAISE EXCEPTION.
 */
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

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;