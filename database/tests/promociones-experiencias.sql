-- ============================================================
/**
 * @file database/tests/promociones-experiencias.sql
 *
 * @brief Comprueba la integridad relacional de las experiencias
 * turísticas.
 *
 * @spec SDD-AC-04
 *
 * @test Comprueba la integridad relacional de las experiencias
 * turísticas.
 *
 * @scenario Construye Paseo con promotor, guía, ruta pública y hito.
 * Ejecuta dieciséis ensayos negativos mediante un auxiliar temporal;
 * convierte la ruta a fija y sustituye el hito por un comercio.
 *
 * @expected Cada rechazo coincide con el SQLSTATE esperado y, cuando se
 * exige, con la regla o restricción indicada. El cambio de clave
 * conserva los vínculos y la eliminación elimina la promoción.
 *
 * @fixture fixtures/experiencias-prueba.sql
 *
 * @restriction RR-69, RR-70, RR-71, RR-124, RR-125, RR-126
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres.
 *
 * @details Los casos negativos emplean subbloques EXCEPTION para
 * revertir los cambios del intento rechazado. Los manejadores verifican
 * el tipo de error y, cuando se indica, el mensaje o la restricción
 * específica. Las condiciones IF y las aserciones del script definen
 * las comprobaciones efectivas.
 *
 * @security El ensayo estructural se ejecuta bajo rv_owner y no
 * pretende comprobar la autorización de las rutinas de aplicación.
 *
 * @transaction Las transacciones se revierten. SET CONSTRAINTS ALL
 * IMMEDIATE adelanta la comprobación de las restricciones diferidas
 * pendientes en los puntos expresos; ROLLBACK no sustituye esa
 * comprobación.
 *
 * @note Los comandos negativos operan sobre tablas sin filtro en varios
 * casos; requieren una base desechable y se revierten mediante
 * subtransacciones.
 *
 * @post ROLLBACK descarta los cambios transaccionales y los ajustes
 * locales. No restaura valores consumidos de secuencias ni elimina
 * variables de psql.
 *
 * @see specs/actors-commerce/promociones-experiencias/spec.md
 *
 * @see database/03_reglas/promociones-experiencias.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar una transacción de ensayo.
 *
 * @details Delimita los datos y ajustes de la prueba para revertirlos
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario para la preparación.
 *
 * @security Las escrituras directas de fixtures no representan los
 * permisos concedidos a los actores.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y mantiene el orden indicado en la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Reservar CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path = rutasvzla, pg_temp;

/**
 * @brief Incluir fixtures/experiencias-prueba.sql.
 *
 * @details psql resuelve la ruta respecto al archivo consumidor y
 * ejecuta el fixture en la sesión y transacción actuales.
 */
\ir fixtures/experiencias-prueba.sql
INSERT INTO experiencia_turistica VALUES ('Paseo', CURRENT_DATE,'Recorrido cultural',10,4,0,CURRENT_DATE+1,NULL);
INSERT INTO promueve VALUES ('Paseo',CURRENT_DATE,'J-EXP');
INSERT INTO dirige VALUES ('Paseo',CURRENT_DATE,'RTN-EXP','LIC-EXP');
INSERT INTO transcurre VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','Ruta');
INSERT INTO incluye VALUES ('Paseo',CURRENT_DATE,'Test EXP','M','P','H1');

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;

/**
 * @brief Ejecutar una sentencia que debe ser rechazada.
 *
 * @param sentencia SQL del caso negativo (text).
 *
 * @param estado SQLSTATE esperado (text).
 *
 * @param regla Fragmento del mensaje o nombre de restricción esperado;
 * vacío omite ese filtro (text).
 *
 * @return void. Retorna si el error coincide; de otro modo propaga la
 * excepción o señala la aceptación indebida.
 *
 * @details EXECUTE y SET CONSTRAINTS ALL IMMEDIATE se ejecutan en un
 * subbloque protegido. GET STACKED DIAGNOSTICS recupera
 * CONSTRAINT_NAME.
 *
 * @security Auxiliar temporal con privilegios del invocador; solo
 * recibe sentencias controladas por este ensayo.
 */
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

/**
 * @brief Cambiar la especialización sin invalidar la promoción.
 *
 * @details Se elimina la asociación de autor y la especialización
 * dinámica y se incorpora la fija antes de comprobar las restricciones
 * diferidas.
 */
DELETE FROM crea WHERE nombre_ruta='Ruta';
DELETE FROM ruta_dinamica WHERE nombre_ruta='Ruta';
INSERT INTO ruta_fija VALUES ('Test EXP','M','Ruta');

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;

/**
 * @brief Restablecer la comprobación diferida.
 *
 * @details Permite preparar relaciones sujetas a restricciones
 * diferibles antes de la próxima verificación explícita.
 */
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO incluye_comercio VALUES ('Paseo',CURRENT_DATE,'J-EXP');
DELETE FROM incluye WHERE titulo='Paseo';
UPDATE experiencia_turistica SET titulo='Paseo nuevo', porcentaje_descuento=100 WHERE titulo='Paseo';

/**
 * @brief Adelantar las comprobaciones diferidas pendientes.
 *
 * @details Si una restricción no se satisface, la sentencia falla antes
 * de continuar con el ensayo.
 */
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM incluye_comercio WHERE titulo='Paseo nuevo');
END $$;
DELETE FROM experiencia_turistica WHERE titulo='Paseo nuevo';
DO $$ BEGIN ASSERT NOT EXISTS (SELECT FROM promueve WHERE titulo='Paseo nuevo'); END $$;

/**
 * @brief Revertir los cambios del ensayo.
 *
 * @post Los datos y objetos transaccionales se descartan; los valores
 * consumidos de secuencia y las variables del cliente no se restauran.
 */
ROLLBACK;
\echo 'OK: experiencias promocionales, vínculos, dominios e integridad de la ruta'