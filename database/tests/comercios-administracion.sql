-- ============================================================
/**
 * @file database/tests/comercios-administracion.sql
 *
 * @brief Verifica el contrato administrativo de comercios de HU-30.
 *
 * @spec SDD-AC-02
 *
 * @test Alta, edición, autenticación con RIF modificado, eliminación y
 * protección de reservas.
 *
 * @scenario Usa el fixture de experiencias, una identidad
 * administrativa y una reserva de comercio. Ejecuta el contrato a
 * través de app_rv_admin y contrasta la autenticación mediante
 * app_rv_auth. Comprueba unicidad, franjas, precisión temporal,
 * continuidad de referencias y rechazo de identidades indebidas.
 *
 * @expected La edición conserva la cuenta, las operaciones inválidas no
 * destruyen los datos previos, y los comercios con reservas o
 * referencias de validación no se eliminan.
 *
 * @fixture fixtures/experiencias-prueba.sql
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo no deben
 * estar ocupados. La sesión debe disponer de autoridad para los cambios
 * de SESSION AUTHORIZATION y los roles utilizados.
 *
 * @details Los bloques con EXCEPTION crean subtransacciones: si se
 * detecta una infracción, se revierten las operaciones del bloque y se
 * comprueba el error esperado. RAISE EXCEPTION señala un caso negativo
 * que no fue rechazado.
 *
 * @transaction BEGIN y ROLLBACK delimitan la prueba. Las comprobaciones
 * diferidas solo se fuerzan donde el script utiliza SET CONSTRAINTS ALL
 * IMMEDIATE; ROLLBACK no las ejecuta como si fuera COMMIT.
 *
 * @security Las cuentas de ensayo son ficticias y no se deben
 * reutilizar en producción. Los cambios de rol y de app.id_cuenta
 * reproducen los contextos de autorización del contrato SQL.
 *
 * @note C-30 conserva la fecha fija del 8 de diciembre de 2026. El
 * alcance de la comprobación de reservas depende de las condiciones
 * temporales que aplique la rutina. No se reemplaza por una fecha
 * relativa.
 *
 * @post ROLLBACK revierte los cambios transaccionales, pero no recupera
 * valores de secuencias consumidos ni elimina variables de psql. El
 * mensaje OK, cuando existe, no sustituye la ejecución con parada ante
 * errores.
 *
 * @see database/03_reglas/comercios-administracion.sql
 *
 * @see database/04_seguridad/comercios-administracion.sql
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
 * @brief Adoptar el rol propietario para preparar la prueba.
 *
 * @security La preparación directa se ejecuta con privilegios de
 * rv_owner, no con los permisos de un actor funcional.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres de la prueba.
 *
 * @details Prioriza rutasvzla y conserva los demás esquemas de la
 * sentencia. LOCAL limita el ajuste a la transacción.
 *
 * @warning Los esquemas de búsqueda deben pertenecer a roles de
 * confianza.
 */
SET LOCAL search_path = rutasvzla, pg_temp;

/**
 * @brief Preparar actores y destinos.
 *
 * @details El fixture crea V-1, V-2, un guía, un comercio y una ruta
 * con hitos. Se agrega una cuenta administrativa y la reserva C-30 del
 * comercio J-EXP.
 *
 * @expected El contexto permite contrastar alta, edición y eliminación
 * con dependencias.
 */
\ir fixtures/experiencias-prueba.sql
INSERT INTO cuenta(contrasena) VALUES ('hash-prueba') RETURNING id_cuenta AS admin_id \gset
INSERT INTO administrador VALUES ('ADMIN-30','admin@example.test');
INSERT INTO cuenta_administrador VALUES ('ADMIN-30',:admin_id);
INSERT INTO credencial_digital VALUES ('C-30',timestamp '2026-12-08 10:00',10,2,'emitido');
INSERT INTO adquiere VALUES ('C-30','V-1');
INSERT INTO reserva_comercio VALUES ('C-30','J-EXP');
INSERT INTO valida VALUES ('C-30',:comercio_id);
RESET ROLE;

/**
 * @brief Simular el contexto administrativo.
 *
 * @details Se adopta la identidad técnica y rol_administrador; se fija
 * app.id_cuenta para el administrador preparado. La autorización de
 * sesión no equivale a abrir una conexión real.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;
SELECT set_config('app.id_cuenta', :'admin_id', true);

/**
 * @brief Generar la clave de ensayo y registrar un comercio.
 *
 * @details El metacomando \gset captura la clave y posteriormente el
 * identificador nuevo. El contrato recibe ubicación, permiso, cuenta
 * bancaria y franjas en JSON.
 */
SELECT gen_random_uuid()::text AS clave \gset
CALL sp_guardar_comercio(NULL,'J-30','Café Sur','gastronómico',20,'Permiso A','Banco A',
    10.123456,-66.654321,521.12,'[{"day":"martes","opens":"09:00","closes":"12:00"}]',:'clave');
SELECT id_cuenta AS nuevo FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-30' \gset

/**
 * @brief Comprobar alta y rechazos de edición.
 *
 * @details Se recupera el identificador mediante SELECT INTO STRICT. La
 * consulta debe devolver las coordenadas, elevación, permiso, cuenta
 * bancaria y un horario; los bloques negativos verifican duplicidad y
 * solapamiento.
 *
 * @expected unique_violation para RIF y razón social repetidos;
 * check_violation para franjas cruzadas.
 */
DO $$ DECLARE id integer;
BEGIN
    SELECT id_cuenta INTO STRICT id FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-30';
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(id) WHERE latitud=10.123456 AND elevacion=521.12
        AND permiso_sanitario='Permiso A' AND cuenta_bancaria='Banco A' AND jsonb_array_length(horarios)=1);
    BEGIN
        CALL sp_guardar_comercio(id,'J-EXP','Nombre libre','sanitario',10,'P','B',0,0,0,NULL,NULL);
        RAISE EXCEPTION 'Se admitió un RIF repetido';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_guardar_comercio(id,'J-30','Comercio EXP','sanitario',10,'P','B',0,0,0,NULL,NULL);
        RAISE EXCEPTION 'Se admitió una razón social repetida';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        CALL sp_guardar_comercio(id,'J-30','Otro','sanitario',10,'P','B',0,0,0,
          '[{"day":"lunes","opens":"08:00","closes":"10:00"},{"day":"lunes","opens":"09:00","closes":"11:00"}]',NULL);
        RAISE EXCEPTION 'Se admitieron dos franjas cruzadas';
    EXCEPTION WHEN check_violation THEN NULL; END;
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(id) WHERE razon_social='Café Sur' AND elevacion=521.12);
END $$;

/**
 * @brief Editar el comercio manteniendo su cuenta.
 *
 * @details Se sustituye el RIF, se cambia la categoría y se usan
 * franjas adyacentes. NULL en la clave permite comprobar la continuidad
 * de acceso con la clave original.
 */
CALL sp_guardar_comercio(:nuevo,'J-30A','Café Norte','alquiler de equipos',28,'Permiso B','Banco B',0,0,0,
    '[{"day":"lunes","opens":"09:00","closes":"12:00"},{"day":"lunes","opens":"12:00","closes":"15:00"}]',NULL);
RESET SESSION AUTHORIZATION;

/**
 * @brief Comprobar el acceso mediante el RIF actualizado.
 *
 * @details El login de autenticación invoca fn_iniciar_sesion y \gset
 * guarda el booleano acceso. La condición de psql exige que el
 * id_cuenta coincida con nuevo.
 *
 * @expected La misma cuenta se autentica con J-30A.
 */
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT EXISTS (SELECT FROM fn_iniciar_sesion('comercio','J-30A',:'clave') WHERE id_cuenta=:nuevo) AS acceso \gset
\if :acceso
\else
    DO $$ BEGIN RAISE EXCEPTION 'El RIF actualizado no abre la misma cuenta'; END $$;
\endif
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;

/**
 * @brief Eliminar el comercio sin reservas y preparar otro validador.
 *
 * @details Se elimina el primero y se crea J-VALIDA con una franja que
 * incluye precisión de microsegundos y cierre a las 24:00.
 *
 * @expected La consulta conserva 08:01:02.123456 y 24:00:00.
 */
CALL sp_eliminar_comercio(:nuevo);
CALL sp_guardar_comercio(NULL,'J-VALIDA','Aliado de prueba','sanitario',10,'P','B',0,0,0,
    '[{"day":"domingo","opens":"08:01:02.123456","closes":"24:00"}]',:'clave');
SELECT id_cuenta AS validador FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-VALIDA' \gset
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-VALIDA'
        AND horarios->0->>'opens'='08:01:02.123456' AND horarios->0->>'closes'='24:00:00');
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Preparar una dependencia de validación.
 *
 * @details La nueva credencial reserva H1, pero valida referencia la
 * cuenta del comercio J-VALIDA. Se prueba una dependencia diferente de
 * reserva_comercio.
 */
INSERT INTO credencial_digital VALUES ('C-30-H',CURRENT_DATE+1,10,2,'emitido');
INSERT INTO adquiere VALUES ('C-30-H','V-1');
INSERT INTO reserva_hito VALUES ('C-30-H','Test EXP','M','P','H1');
INSERT INTO valida VALUES ('C-30-H',:validador);
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;

/**
 * @brief Impedir eliminar al validador de una reserva patrimonial.
 *
 * @details GET STACKED DIAGNOSTICS recupera CONSTRAINT_NAME tras
 * foreign_key_violation y se comprueba que el comercio sigue
 * disponible.
 *
 * @expected fk_valida_cuenta.
 */
DO $$ DECLARE id integer; fallo text; BEGIN
    SELECT id_cuenta INTO STRICT id FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-VALIDA';
    BEGIN CALL sp_eliminar_comercio(id); RAISE EXCEPTION 'Se borró al validador de una credencial de hito';
    EXCEPTION WHEN foreign_key_violation THEN
        GET STACKED DIAGNOSTICS fallo=CONSTRAINT_NAME;
        ASSERT fallo='fk_valida_cuenta';
    END;
    ASSERT EXISTS (SELECT FROM fn_comercios_admin(id) WHERE rif_juridico='J-VALIDA');
END $$;

/**
 * @brief Renombrar el comercio con reserva existente.
 *
 * @details Se conserva el identificador de cuenta. Los casos negativos
 * intentan desplazar el inicio del horario a las 11:00 y eliminar el
 * comercio reservado.
 *
 * @expected check_violation con mensaje de reserva;
 * foreign_key_violation para eliminación.
 */
CALL sp_guardar_comercio(:comercio_id,'J-REN','Comercio EXP','gastronómico',12,'Permiso','Banco',0,0,0,NULL,NULL);
DO $$ DECLARE id integer;
BEGIN
    SELECT id_cuenta INTO STRICT id FROM fn_comercios_admin(NULL) WHERE rif_juridico='J-REN';
    BEGIN
        CALL sp_guardar_comercio(id,'J-REN','Comercio EXP','gastronómico',12,'P','B',0,0,0,
            '[{"day":"martes","opens":"11:00","closes":"14:00"}]',NULL);
        RAISE EXCEPTION 'Se perdió el horario de una reserva';
    EXCEPTION WHEN check_violation THEN ASSERT SQLERRM LIKE '%reserva%'; END;
    BEGIN CALL sp_eliminar_comercio(id); RAISE EXCEPTION 'Se eliminó un comercio reservado';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;
END $$;
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;

/**
 * @brief Comprobar las relaciones y la eliminación de cuenta.
 *
 * @details El propietario verifica que la cuenta del comercio eliminado
 * no existe, que C-30 referencia J-REN, que se conserva la apertura a
 * las 09:00 y que la ubicación compartida permanece en registra.
 */
SELECT NOT EXISTS (SELECT FROM cuenta WHERE id_cuenta=:nuevo) AS borrada \gset
\if :borrada
\else
    DO $$ BEGIN RAISE EXCEPTION 'Quedó la cuenta sin comercio'; END $$;
\endif
DO $$ BEGIN
    ASSERT EXISTS (SELECT FROM reserva_comercio WHERE codigo_credencial='C-30' AND rif_juridico='J-REN');
    ASSERT EXISTS (SELECT FROM disponible WHERE rif_juridico='J-REN' AND hora_apertura='09:00');
    ASSERT EXISTS (SELECT FROM registra WHERE (latitud,longitud,elevacion)=(0,0,0));
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
RESET ROLE;

/**
 * @brief Contrastar privilegios de un comercio.
 *
 * @details El rol comercio no debe disponer de EXECUTE sobre
 * fn_comercios_admin(integer). Se diferencia el permiso por firma de la
 * identidad concreta.
 */
SET LOCAL SESSION AUTHORIZATION app_rv;
SET LOCAL ROLE rol_comercio;
DO $$ BEGIN ASSERT NOT has_function_privilege(current_user,'fn_comercios_admin(integer)','EXECUTE'); END $$;
RESET SESSION AUTHORIZATION;
SET LOCAL SESSION AUTHORIZATION app_rv_admin;
SET LOCAL ROLE rol_administrador;

/**
 * @brief Rechazar una identidad comercial bajo rol administrador.
 *
 * @details La sesión adopta el rol administrativo, pero el
 * identificador corresponde a la cuenta del comercio. Se verifica la
 * comprobación interna de identidad.
 *
 * @expected insufficient_privilege.
 */
SELECT set_config('app.id_cuenta', :'comercio_id', true);
DO $$ BEGIN
    BEGIN PERFORM * FROM fn_comercios_admin(NULL); RAISE EXCEPTION 'La cuenta de comercio pudo consultar los datos administrativos';
    EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;

/**
 * @brief Revertir la prueba.
 *
 * @post Se descartan las modificaciones transaccionales y los ajustes
 * locales. Las secuencias y variables del cliente no se restauran por
 * esta operación.
 */
ROLLBACK;