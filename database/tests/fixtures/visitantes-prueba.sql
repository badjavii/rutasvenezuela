-- ============================================================
/**
 * @file database/tests/fixtures/visitantes-prueba.sql
 *
 * @brief Prepara dos identidades independientes de visitante para las
 * pruebas consumidoras.
 *
 * @spec SDD-AC-01
 *
 * @fixture Visitantes V-1 y V-2 con una cuenta propia para cada uno.
 *
 * @scenario Contrastar operaciones del titular de un objeto con las de
 * otro visitante, utilizando el mismo rol funcional cuando corresponda.
 *
 * @expected Las filas de visitante, cuenta y cuenta_visitante quedan
 * disponibles en la transacción de prueba.
 *
 * @restriction RR-61, RR-62
 *
 * @dependencies Tablas y restricciones de actores-identidades.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner. Los nombres no calificados
 * requieren que el script consumidor resuelva las tablas en rutasvzla.
 *
 * @details El bloque recorre un arreglo de dos identificadores y genera
 * una nueva cuenta en cada iteración. Los atributos ficticios se
 * repiten intencionalmente; las claves de visitante y de cuenta
 * permiten distinguir ambas identidades. No se exportan identificadores
 * mediante \gset: el consumidor puede recuperarlos de cuenta_visitante.
 *
 * @security Los valores hash-prueba son marcadores ficticios
 * almacenados directamente, no contraseñas de acceso habilitadas. La
 * identidad de una cuenta se fija y comprueba en las pruebas
 * consumidoras; este fixture no cambia el rol funcional ni concede
 * privilegios.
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
 * @see database/01_tablas/actores-identidades.sql
 *
 * @see database/03_reglas/actores-identidades.sql
 *
 * @see database/tests/fixtures/experiencias-prueba.sql
 *
 * @see database/tests/fixtures/rutas-valoraciones-base.sql
 */
-- ============================================================

/**
 * @brief Crear cada visitante con su cuenta y asociación obligatoria.
 *
 * @details FOREACH asigna a v_cedula cada elemento del arreglo. INSERT
 * RETURNING INTO conserva en v_cuenta el identificador generado por
 * PostgreSQL. Se crea el visitante y se inserta su relación con la
 * cuenta recién obtenida antes de avanzar a la siguiente iteración.
 *
 * Los identificadores V-1 y V-2 son diferentes aunque los demás
 * atributos coincidan. La preparación respeta la asociación de cuenta
 * por actor de RR-61 y la cuenta obligatoria del visitante de RR-62.
 *
 * @expected Dos visitantes, dos cuentas y dos asociaciones, siempre que
 * sus claves no existieran en el contexto inicial.
 *
 * @see cuenta_visitante
 */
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