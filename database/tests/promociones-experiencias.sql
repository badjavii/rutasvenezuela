/**
 * @file database/tests/promociones-experiencias.sql
 * @brief Restricciones relacionales de experiencias y promociones.
 * @spec SDD-AC-04
 * @test Restricciones relacionales de experiencias y promociones.
 * @scenario Ejecuta los casos descritos en los comentarios y aserciones del archivo.
 * @expected Las relaciones válidas se aceptan y las infracciones previstas se rechazan.
 * @fixture fixtures/experiencias-prueba.sql
 * @restriction RR-69, RR-70, RR-71, RR-124, RR-125, RR-126
 * @pre Ejecutar mediante psql después de build.sql en una base de pruebas autorizada.
 * @post ROLLBACK descarta los cambios transaccionales; las secuencias pueden avanzar.
 */

-- Integridad de las seis relaciones de experiencias turísticas.
BEGIN;
SET LOCAL ROLE rv_owner;
SET LOCAL search_path = rutasvzla, pg_temp;
\ir fixtures/experiencias-prueba.sql

INSERT INTO experiencia_turistica VALUES ('Paseo', CURRENT_DATE,'Recorrido cultural',10,4,0,CURRENT_DATE+1,NULL);
INSERT INTO promueve VALUES ('Paseo',CURRENT_DATE,'J-EXP');
INSERT INTO dirige VALUES ('Paseo',CURRENT_DATE,'RTN-EXP','LIC-EXP');
INSERT INTO transcurre VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','Ruta');
INSERT INTO incluye VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','P','H1');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- Cada ensayo usa una subtransacción para mantener los datos válidos.
CREATE FUNCTION pg_temp.rechaza(sentencia text, estado text, regla text) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE detalle text;
BEGIN
    BEGIN
        EXECUTE sentencia;
        SET CONSTRAINTS ALL IMMEDIATE;
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS detalle = CONSTRAINT_NAME;
        IF SQLSTATE = estado AND (regla = '' OR strpos(SQLERRM,regla) > 0 OR detalle = regla) THEN RETURN; END IF;
        RAISE;
    END;
    RAISE EXCEPTION 'Se aceptó una operación inválida: %', sentencia;
END $$;

SELECT pg_temp.rechaza('DELETE FROM promueve','23514','RR-69');
SELECT pg_temp.rechaza('DELETE FROM dirige','23514','RR-70');
SELECT pg_temp.rechaza('DELETE FROM transcurre','23514','RR-71');
SELECT pg_temp.rechaza('DELETE FROM incluye','23514','RR-124');
SELECT pg_temp.rechaza('UPDATE incluye SET nombre_hito=''H3'' WHERE titulo=''Paseo''','23514','RR-125');
SELECT pg_temp.rechaza('UPDATE conforma SET nombre_hito=''H3'' WHERE nombre_hito=''H1''','23514','RR-125');
SELECT pg_temp.rechaza('UPDATE ruta_dinamica SET visibilidad=''privada''','23514','RR-126');
SELECT pg_temp.rechaza('UPDATE experiencia_turistica SET fecha_vencimiento=fecha_activacion','23514','ck_experiencia_fechas');
SELECT pg_temp.rechaza('UPDATE experiencia_turistica SET cupo_maximo=0','23514','ck_experiencia_cupo');
SELECT pg_temp.rechaza('UPDATE experiencia_turistica SET precio_total=0','23514','ck_experiencia_precio');
SELECT pg_temp.rechaza('UPDATE experiencia_turistica SET porcentaje_descuento=101','23514','ck_experiencia_descuento');
SELECT pg_temp.rechaza('UPDATE promueve SET rif_juridico=NULL','23502','');
SELECT pg_temp.rechaza('UPDATE dirige SET rtn=NULL','23502','');
SELECT pg_temp.rechaza('UPDATE transcurre SET nombre_ruta=NULL','23502','');
SELECT pg_temp.rechaza('UPDATE dirige SET codigo_licencia=''ausente''','23503','');
SELECT pg_temp.rechaza('INSERT INTO experiencia_turistica SELECT * FROM experiencia_turistica','23505','');
-- Cambiar en una sola transacción de ruta dinámica pública a ruta fija es válido.
DELETE FROM crea WHERE nombre_ruta='Ruta';
DELETE FROM ruta_dinamica WHERE nombre_ruta='Ruta';
INSERT INTO ruta_fija VALUES ('Test EXP','M','Ruta');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
-- Puede incluir solo un comercio. Cambiar su clave conserva todos los vínculos.
INSERT INTO incluye_comercio VALUES ('Paseo',CURRENT_DATE,'J-EXP');
DELETE FROM incluye WHERE titulo='Paseo';
UPDATE experiencia_turistica SET titulo='Paseo nuevo', porcentaje_descuento=100 WHERE titulo='Paseo';
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM incluye_comercio WHERE titulo='Paseo nuevo');
END $$;
DELETE FROM experiencia_turistica WHERE titulo='Paseo nuevo';
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM promueve WHERE titulo='Paseo nuevo'); END $$;
ROLLBACK;
\echo 'OK: experiencias promocionales, vínculos, dominios e integridad de la ruta'
