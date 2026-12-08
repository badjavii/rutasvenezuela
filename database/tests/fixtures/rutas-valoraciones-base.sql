-- ============================================================
/**
 * @file database/tests/fixtures/rutas-valoraciones-base.sql
 *
 * @brief Prepara una ruta pública y actores para consultar valoraciones
 * sin confundir autoría y visibilidad.
 *
 * @spec SDD-MR-04, SDD-AC-05
 *
 * @fixture Dos visitantes, dos hitos, una ruta dinámica pública y un
 * comercio.
 *
 * @scenario V-2 consulta la ruta de V-1 sin ser su creador; el comercio
 * permite contrastar una identidad no visitante.
 *
 * @expected La ruta y los hitos quedan disponibles para los recorridos
 * y valoraciones de prueba. comercio_id identifica la cuenta comercial.
 *
 * @dependencies hitos-prueba.sql y visitantes-prueba.sql.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner. Los nombres no calificados
 * requieren que el script consumidor resuelva las tablas en rutasvzla.
 *
 * @details El fixture prepara Test EXP / M / P con H1 y H2. La
 * secuencia de Ruta tiene dos posiciones, la visibilidad es pública y
 * el creador es V-1. La carga no crea recorridos ni valoraciones; esas
 * operaciones corresponden a los fixtures y pruebas que consumen esta
 * base.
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
 * @see database/tests/fixtures/hitos-prueba.sql
 *
 * @see database/tests/fixtures/visitantes-prueba.sql
 *
 * @see database/tests/fixtures/valoraciones-ruta-prueba.sql
 *
 * @see database/03_reglas/evaluaciones-consulta.sql
 */
-- ============================================================

/**
 * @brief Incorporar los auxiliares patrimoniales y las identidades de
 * visitante.
 *
 * @details Las inclusiones son relativas al archivo actual. El primer
 * archivo crea el constructor de hitos y sus referencias compartidas;
 * el segundo prepara las cuentas de V-1 y V-2.
 *
 * @see pg_temp.crear_hitos
 */
\ir hitos-prueba.sql
\ir visitantes-prueba.sql

/**
 * @brief Construir el territorio y los hitos de la ruta.
 *
 * @details La creación de estado y municipio precede a la llamada al
 * constructor. La parroquia P y los dos hitos quedan relacionados con
 * las claves del territorio de prueba.
 *
 * @see hitos-prueba.sql
 */
INSERT INTO estado VALUES ('Test EXP');
INSERT INTO municipio VALUES ('Test EXP', 'M');
SELECT pg_temp.crear_hitos('Test EXP', 'M', 'P', 'H1', 'H2');

/**
 * @brief Definir la ruta pública y la secuencia que deben cubrir los
 * recorridos.
 *
 * @details La ruta general conserva duración 50, horario 09:00 y
 * dificultad baja. La especialización dinámica fija visibilidad pública
 * y preferencia a pie. crea registra V-1 como autor; conforma define H1
 * en orden 1 y H2 en orden 2. El consumidor puede contrastar acceso por
 * otro visitante sin modificar la autoría.
 *
 * @see crea
 *
 * @see conforma
 */
INSERT INTO ruta_turistica VALUES ('Test EXP', 'M', 'Ruta', 50, '09:00', 'baja');
INSERT INTO ruta_dinamica VALUES ('Test EXP', 'M', 'Ruta', 'pública', 'a pie');
INSERT INTO crea VALUES ('Test EXP', 'M', 'Ruta', 'V-1');
INSERT INTO conforma VALUES ('Test EXP', 'M', 'Ruta', 'Test EXP', 'M', 'P', 'H1', 1),
                            ('Test EXP', 'M', 'Ruta', 'Test EXP', 'M', 'P', 'H2', 2);

/**
 * @brief Preparar una identidad comercial para las pruebas de
 * autorización negativa.
 *
 * @details Se captura la clave de cuenta en comercio_id y se vincula
 * con J-EXP. La ubicación (0,0,0) procede del fixture patrimonial. El
 * horario de lunes de 08:00 a 18:00 se reutiliza si existe y se asocia
 * al comercio mediante disponible.
 *
 * @security La cuenta comercial no adquiere identidad de visitante por
 * disponer de una clave de cuenta. La prueba consumidora debe comprobar
 * la restricción correspondiente.
 *
 * @see cuenta_comercio
 */
INSERT INTO cuenta (contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS comercio_id \gset
INSERT INTO comercio VALUES ('J-EXP', 'Comercio de prueba', 'gastronómico', 10, 'PS-EXP', '0102-0000-00-0000000000');
INSERT INTO cuenta_comercio VALUES ('J-EXP', :comercio_id);
INSERT INTO ubicado VALUES ('J-EXP', 0, 0, 0);
INSERT INTO horario VALUES ('lunes', '08:00', '18:00') ON CONFLICT DO NOTHING;
INSERT INTO disponible VALUES ('J-EXP', 'lunes', '08:00', '18:00');