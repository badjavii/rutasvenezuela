-- Territorio, actores y ruta de prueba para experiencias. Requiere rv_owner y una transacción.
\ir visitantes-prueba.sql
\ir hitos-prueba.sql
INSERT INTO estado VALUES ('Test EXP');
INSERT INTO municipio VALUES ('Test EXP','M');
SELECT pg_temp.crear_hitos('Test EXP','M','P','H1','H2','H3');
INSERT INTO ruta_turistica VALUES ('Test EXP','M','Ruta',90,'08:00','baja');
INSERT INTO ruta_dinamica VALUES ('Test EXP','M','Ruta','pública','a pie');
INSERT INTO crea VALUES ('Test EXP','M','Ruta','V-1');
INSERT INTO conforma VALUES ('Test EXP','M','Ruta','Test EXP','M','P','H1',1),
    ('Test EXP','M','Ruta','Test EXP','M','P','H2',2);
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS guia_id \gset
INSERT INTO guia VALUES ('RTN-EXP','LIC-EXP','vigente',1,10);
INSERT INTO cuenta_guia VALUES ('RTN-EXP','LIC-EXP',:guia_id);
INSERT INTO guia_idioma VALUES ('RTN-EXP','LIC-EXP','español');
INSERT INTO guia_especialidad VALUES ('RTN-EXP','LIC-EXP','patrimonio');
INSERT INTO trabaja VALUES ('RTN-EXP','LIC-EXP','Test EXP','M');
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS comercio_id \gset
INSERT INTO comercio VALUES ('J-EXP','Comercio EXP','gastronómico',12,'permiso','cuenta de prueba');
INSERT INTO cuenta_comercio VALUES ('J-EXP',:comercio_id);
INSERT INTO ubicado VALUES ('J-EXP',0,0,0);
INSERT INTO horario VALUES ('martes','09:00','12:00') ON CONFLICT DO NOTHING;
INSERT INTO disponible VALUES ('J-EXP','martes','09:00','12:00');

