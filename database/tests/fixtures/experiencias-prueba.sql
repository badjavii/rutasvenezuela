-- ============================================================
/**
 * @file database/tests/fixtures/experiencias-prueba.sql
 *
 * @brief Construye el contexto de actores, hitos y ruta para las
 * pruebas de experiencias.
 *
 * @spec SDD-AC-04
 *
 * @fixture Dos visitantes, tres hitos, una ruta dinámica pública, un
 * guía y un comercio.
 *
 * @scenario Preparar destinos y actores habilitados para escenarios de
 * gestión de experiencias y sus asociaciones.
 *
 * @expected Ruta con H1 y H2, H3 fuera de su secuencia, y cuentas de
 * guía y comercio accesibles mediante guia_id y comercio_id.
 *
 * @dependencies visitantes-prueba.sql, hitos-prueba.sql; tablas de
 * rutas, actores y horarios.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner. Los nombres no calificados
 * requieren que el script consumidor resuelva las tablas en rutasvzla.
 *
 * @details El fixture establece un territorio artificial Test EXP / M /
 * P y reutiliza el constructor de hitos de pg_temp. La ruta pertenece a
 * V-1. La tercera referencia patrimonial queda disponible para
 * contrastar un hito que no integra la ruta. Se crean guía y comercio
 * con identidades y relaciones propias; no se insertan experiencias
 * turísticas en este archivo.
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
 * @see database/tests/fixtures/visitantes-prueba.sql
 *
 * @see database/tests/fixtures/hitos-prueba.sql
 *
 * @see database/03_reglas/promociones-experiencias.sql
 */
-- ============================================================

/**
 * @brief Incluir los constructores y actores reutilizables.
 *
 * @details \ir resuelve las rutas respecto al archivo que lo contiene,
 * no al directorio actual de la terminal. El primer fixture crea V-1 y
 * V-2; el segundo prepara la categoría, la ubicación y la función
 * pg_temp.crear_hitos().
 *
 * @see visitantes-prueba.sql
 *
 * @see hitos-prueba.sql
 */
\ir visitantes-prueba.sql
\ir hitos-prueba.sql

/**
 * @brief Construir el territorio y los tres hitos de prueba.
 *
 * @details Se crean las claves de estado y municipio antes de invocar
 * la función variádica. La función crea la parroquia P y cada hito con
 * su categoría y ubicación. H3 no se incorpora a la ruta en el bloque
 * siguiente.
 *
 * @see pg_temp.crear_hitos
 */
INSERT INTO estado VALUES ('Test EXP');
INSERT INTO municipio VALUES ('Test EXP','M');
SELECT pg_temp.crear_hitos('Test EXP','M','P','H1','H2','H3');

/**
 * @brief Preparar la ruta dinámica pública de V-1.
 *
 * @details La clave natural Test EXP / M / Ruta identifica el registro
 * general y su especialización dinámica. Se conserva la duración de 90,
 * el horario de 08:00 y la dificultad baja. crea identifica al autor y
 * conforma establece el orden H1, H2.
 *
 * @see ruta_dinamica
 *
 * @see conforma
 */
INSERT INTO ruta_turistica VALUES ('Test EXP','M','Ruta',90,'08:00','baja');
INSERT INTO ruta_dinamica VALUES ('Test EXP','M','Ruta','pública','a pie');
INSERT INTO crea VALUES ('Test EXP','M','Ruta','V-1');
INSERT INTO conforma VALUES ('Test EXP','M','Ruta','Test EXP','M','P','H1',1),
    ('Test EXP','M','Ruta','Test EXP','M','P','H2',2);

/**
 * @brief Preparar la identidad y las relaciones del guía.
 *
 * @details El guía se identifica por RTN y licencia. La clave de su
 * cuenta se captura en guia_id mediante RETURNING y \gset. Se le
 * asignan un idioma, una especialidad y una zona de trabajo coincidente
 * con el municipio de prueba. No se crea una adscripción a una ruta
 * fija.
 *
 * @see cuenta_guia
 *
 * @see trabaja
 */
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS guia_id \gset
INSERT INTO guia VALUES ('RTN-EXP','LIC-EXP','vigente',1,10);
INSERT INTO cuenta_guia VALUES ('RTN-EXP','LIC-EXP',:guia_id);
INSERT INTO guia_idioma VALUES ('RTN-EXP','LIC-EXP','español');
INSERT INTO guia_especialidad VALUES ('RTN-EXP','LIC-EXP','patrimonio');
INSERT INTO trabaja VALUES ('RTN-EXP','LIC-EXP','Test EXP','M');

/**
 * @brief Preparar el comercio asociado a su cuenta, ubicación y
 * horario.
 *
 * @details La cuenta queda referenciada en comercio_id. El comercio
 * gastronómico J-EXP utiliza la ubicación (0,0,0) del fixture de hitos.
 * El intervalo de martes de 09:00 a 12:00 se incorpora al catálogo
 * compartido si no existe y disponible lo asocia al comercio.
 *
 * @see cuenta_comercio
 *
 * @see disponible
 */
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS comercio_id \gset
INSERT INTO comercio VALUES ('J-EXP','Comercio EXP','gastronómico',12,'permiso','cuenta de prueba');
INSERT INTO cuenta_comercio VALUES ('J-EXP',:comercio_id);
INSERT INTO ubicado VALUES ('J-EXP',0,0,0);
INSERT INTO horario VALUES ('martes','09:00','12:00') ON CONFLICT DO NOTHING;
INSERT INTO disponible VALUES ('J-EXP','martes','09:00','12:00');