/**
 * @file database/tests/fixtures/funcionarios-incidencias-prueba.sql
 * @brief Prepara funcionarios y relaciones de apoyo a incidencias.
 * @spec SDD-TP-02, SDD-TP-03
 * @fixture Prepara funcionarios y relaciones de apoyo a incidencias.
 * @scenario Preparación compartida por los scripts que incluyen este archivo.
 * @expected Los actores y sus vínculos quedan disponibles para los escenarios de
 * incidencias.
 * @pre Ejecutar en el contexto del script consumidor, respetando su rol y transacción.
 */

-- Incidencias del visitante V-1 y del funcionario emisor sobre el hito H1.
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS verificador \gset
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS cierre \gset
INSERT INTO cuenta(contrasena) VALUES ('hash-ensayo') RETURNING id_cuenta AS emisor \gset
INSERT INTO funcionario VALUES ('F-VER','Funcionario verificador','Inspector'),
    ('F-CIE','Funcionario de cierre','Inspector'),('F-EMI','Funcionario emisor','Inspector');
INSERT INTO cuenta_funcionario VALUES ('F-VER',:verificador),('F-CIE',:cierre),('F-EMI',:emisor);
INSERT INTO pertenece_a VALUES ('F-VER','G-26A'),('F-CIE','G-26A'),('F-EMI','G-26A');
INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion,fecha_cierre)
    VALUES (CURRENT_DATE,'medio','Prueba de cierre','resuelta',CURRENT_DATE+1,CURRENT_DATE)
    RETURNING numero_reporte AS incidencia_cerrada \gset
INSERT INTO genera SELECT :incidencia_cerrada,id_cuenta FROM cuenta_visitante WHERE cedula_pasaporte='V-1';
INSERT INTO afecta_hito VALUES (:incidencia_cerrada,'Test EXP','M','P','H1');
INSERT INTO verifica VALUES (:incidencia_cerrada,'F-VER');
INSERT INTO cierra VALUES (:incidencia_cerrada,'F-CIE');
INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
    VALUES (CURRENT_DATE,'medio','Prueba de autoría','activa',CURRENT_DATE+1)
    RETURNING numero_reporte AS incidencia_generada \gset
INSERT INTO genera VALUES (:incidencia_generada,:emisor);
INSERT INTO afecta_hito VALUES (:incidencia_generada,'Test EXP','M','P','H1');
