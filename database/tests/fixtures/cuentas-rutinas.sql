-- ============================================================
/**
 * @file database/tests/fixtures/cuentas-rutinas.sql
 *
 * @brief Prepara identidades de administrador y visitante para probar
 * rutinas protegidas.
 *
 * @spec SDD-AC-01
 *
 * @fixture Dos cuentas independientes asociadas a A-RUT y V-RUT.
 *
 * @scenario Ejecutar operaciones con una identidad administrativa y
 * contrastarlas con una identidad de visitante.
 *
 * @expected Las asociaciones quedan disponibles y psql conserva
 * admin_id y visit_id con los identificadores generados.
 *
 * @restriction RR-61, RR-62
 *
 * @dependencies Tablas de cuenta, administrador, visitante y
 * asociaciones de identidad.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner.
 *
 * @details Las inserciones usan nombres de esquema explícitos.
 * RETURNING id_cuenta recupera la clave asignada y \gset la almacena en
 * el cliente con el alias indicado. Los consumidores pueden utilizar
 * esos identificadores al establecer app.id_cuenta; aquí no se
 * establece esa configuración.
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
 * @see SDD-SEG
 */
-- ============================================================

/**
 * @brief Crear la identidad administrativa de prueba.
 *
 * @details RETURNING recupera la única clave generada por la inserción
 * de cuenta. El metacomando \gset ejecuta la consulta y asigna su
 * resultado a admin_id. La sustitución :admin_id en la tercera
 * sentencia vincula la cuenta con A-RUT.
 *
 * @post La cuenta queda asociada al administrador; el correo pertenece
 * al dominio reservado example.org.
 *
 * @see cuenta_administrador
 */
INSERT INTO rutasvzla.cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS admin_id \gset
INSERT INTO rutasvzla.administrador VALUES ('A-RUT', 'rutinas@example.org');
INSERT INTO rutasvzla.cuenta_administrador VALUES ('A-RUT', :admin_id);

/**
 * @brief Crear la identidad de visitante para el contraste de
 * autorización.
 *
 * @details Se genera otra cuenta y se guarda su identificador en
 * visit_id. La relación cuenta_visitante conecta ese identificador con
 * V-RUT sin reutilizar la cuenta de A-RUT. Los atributos personales son
 * ficticios.
 *
 * @post El consumidor dispone de dos identidades distintas para fijar
 * app.id_cuenta y ejecutar sus propias comprobaciones.
 *
 * @see cuenta_visitante
 */
INSERT INTO rutasvzla.cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS visit_id \gset
INSERT INTO rutasvzla.visitante VALUES ('V-RUT', 'Nombre', 'Apellido', 'Venezuela', 'español',
                                        '000', 'O+', 'ninguna');
INSERT INTO rutasvzla.cuenta_visitante VALUES ('V-RUT', :visit_id);