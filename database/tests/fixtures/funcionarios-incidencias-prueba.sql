-- ============================================================
/**
 * @file database/tests/fixtures/funcionarios-incidencias-prueba.sql
 *
 * @brief Prepara funcionarios e incidencias para contrastar autoría,
 * verificación y cierre.
 *
 * @spec SDD-TP-02, SDD-TP-03
 *
 * @fixture Tres funcionarios con cuentas distintas, una incidencia
 * resuelta y una activa.
 *
 * @scenario Separar los actores que generan, verifican y cierran
 * reportes sobre H1.
 *
 * @expected Las variables verificador, cierre, emisor,
 * incidencia_cerrada e incidencia_generada quedan disponibles en psql.
 *
 * @dependencies Ente G-26A, visitante V-1 y hito Test EXP / M / P / H1,
 * creados previamente por el consumidor o sus fixtures.
 *
 * @pre Incluir mediante \ir desde psql en una transacción de prueba que
 * haya ejecutado SET LOCAL ROLE rv_owner. Los nombres no calificados
 * requieren que el script consumidor resuelva las tablas en rutasvzla.
 *
 * @details Los tres funcionarios se adscriben a G-26A. La incidencia
 * resuelta se atribuye al visitante, con F-VER como verificador y F-CIE
 * como responsable del cierre. La activa se atribuye a F-EMI y no
 * incorpora relaciones de verificación ni cierre. Las fechas se
 * calculan con CURRENT_DATE de la sesión, no con una conversión
 * explícita a America/Caracas.
 *
 * @security hash-ensayo es un marcador de prueba. La preparación
 * directa no simula autenticación ni concede acceso a los roles de la
 * aplicación.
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
 * @see database/03_reglas/incidencias-gestion.sql
 *
 * @see database/03_reglas/instituciones-entes.sql
 *
 * @see database/tests/fixtures/visitantes-prueba.sql
 *
 * @see database/tests/fixtures/hitos-prueba.sql
 */
-- ============================================================

/**
 * @brief Crear las tres identidades institucionales independientes.
 *
 * @details Cada INSERT de cuenta devuelve un identificador que \gset
 * asigna a una variable distinta. Las asociaciones cuenta_funcionario
 * vinculan cada cuenta a su funcionario, y pertenece_a establece la
 * adscripción común. La existencia y competencia territorial del ente
 * deben prepararse previamente cuando las reglas del escenario lo
 * requieran.
 *
 * @see cuenta_funcionario
 *
 * @see pertenece_a
 */
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS verificador \gset
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS cierre \gset
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS emisor \gset
INSERT INTO funcionario VALUES ('F-VER','Funcionario verificador','Inspector'),
    ('F-CIE','Funcionario de cierre','Inspector'),('F-EMI','Funcionario emisor','Inspector');
INSERT INTO cuenta_funcionario VALUES ('F-VER',:verificador),('F-CIE',:cierre),('F-EMI',:emisor);
INSERT INTO pertenece_a VALUES ('F-VER','G-26A'),('F-CIE','G-26A'),('F-EMI','G-26A');

/**
 * @brief Preparar un reporte resuelto con autores de verificación y
 * cierre distintos.
 *
 * @details Se captura numero_reporte como incidencia_cerrada. INSERT
 * SELECT obtiene la cuenta del visitante V-1, mientras afecta_hito
 * identifica H1 por su clave territorial completa. verifica y cierra
 * conservan los funcionarios que participaron en cada operación. La
 * fecha de detección y cierre corresponde a CURRENT_DATE, con
 * estimación para el día siguiente.
 *
 * @see genera
 *
 * @see verifica
 *
 * @see cierra
 */
INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion,fecha_cierre)
    VALUES (CURRENT_DATE,'medio','Prueba de cierre','resuelta',CURRENT_DATE+1,CURRENT_DATE)
    RETURNING numero_reporte AS incidencia_cerrada \gset
INSERT INTO genera SELECT :incidencia_cerrada,id_cuenta FROM cuenta_visitante WHERE cedula_pasaporte='V-1';
INSERT INTO afecta_hito VALUES (:incidencia_cerrada,'Test EXP','M','P','H1');
INSERT INTO verifica VALUES (:incidencia_cerrada,'F-VER');
INSERT INTO cierra VALUES (:incidencia_cerrada,'F-CIE');

/**
 * @brief Preparar una incidencia activa de origen institucional.
 *
 * @details La segunda incidencia utiliza la cuenta emisor como
 * generadora y el mismo hito afectado. No se registra fecha de cierre,
 * verificación ni cierre. Su número queda disponible en
 * incidencia_generada para que el consumidor evalúe la autoría.
 *
 * @see genera
 *
 * @see afecta_hito
 */
INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
    VALUES (CURRENT_DATE,'medio','Prueba de autoría','activa',CURRENT_DATE+1)
    RETURNING numero_reporte AS incidencia_generada \gset
INSERT INTO genera VALUES (:incidencia_generada,:emisor);
INSERT INTO afecta_hito VALUES (:incidencia_generada,'Test EXP','M','P','H1');