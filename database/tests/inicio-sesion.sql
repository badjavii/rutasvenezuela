-- ============================================================
/**
 * @file database/tests/inicio-sesion.sql
 *
 * @author Sebastián Armas
 *
 * @brief Verifica la autenticación de cuentas y el ciclo de vida de las
 * sesiones de HU-08.
 *
 * @spec SDD-AC-01, SDD-SEG
 *
 * @test Verifica la autenticación de cuentas y el ciclo de vida de las
 * sesiones de HU-08.
 *
 * @scenario Prepara cuentas con identificadores compartidos entre tipos
 * de actor y entre licencias de guía. Prueba credenciales válidas,
 * rechazo genérico, expiración de treinta minutos, cierre independiente
 * y privilegios. Simula una sesión vencida y otra cuya asociación de
 * actor se elimina.
 *
 * @expected Las cuentas correctas devuelven su rol, identificador de
 * sesión y vencimiento; los rechazos no distinguen la causa. Cerrar una
 * sesión no invalida las demás; las sesiones vencidas, inexistentes o
 * sin asociación no son válidas.
 *
 * @restriction RR-61
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. La sesión de prueba debe poder cambiar SESSION
 * AUTHORIZATION y asumir los roles indicados.
 *
 * @details Los casos negativos se aíslan mediante bloques EXCEPTION. Se
 * comprueba el tipo de error, su mensaje o la restricción según el
 * manejador original; una excepción de ensayo indica que una operación
 * indebida no fue rechazada.
 *
 * @transaction Los bloques BEGIN y ROLLBACK delimitan el ensayo. SET
 * CONSTRAINTS ALL IMMEDIATE comprueba las restricciones diferidas en
 * los puntos explícitos; ROLLBACK no equivale a confirmar la
 * transacción.
 *
 * @security Los datos de ensayo son ficticios. La preparación directa
 * bajo rv_owner y las llamadas bajo roles funcionales, cuando existen,
 * son contextos distintos; no se conceden permisos permanentes.
 *
 * @note El coste bcrypt 4 se usa solo para el fixture. Los casos de
 * login usan app_rv_auth mediante SESSION AUTHORIZATION, sin comprobar
 * contraseñas de conexión, cookies ni dispositivos reales. El ensayo
 * altera los datos de sesión directamente para simular tiempo y pérdida
 * de asociación.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see docs/development/security.md
 *
 * @see database/03_reglas/inicio-sesion.sql
 *
 * @see database/04_seguridad/inicio-sesion.sql
 *
 * @see database/test.sql
 */
-- ============================================================


/**
 * @brief Iniciar la transacción de ensayo.
 *
 * @details Delimita el contexto de prueba y permite revertirlo al final
 * sin confirmar los cambios.
 */
BEGIN;

/**
 * @brief Adoptar el rol propietario de la base de datos.
 *
 * @security La preparación e inspección inicial se realizan con
 * rv_owner, no con los privilegios de los actores de aplicación.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Configurar la resolución de nombres del ensayo.
 *
 * @details Prioriza rutasvzla y conserva el orden de los demás esquemas
 * de la sentencia. El ajuste LOCAL termina con la transacción.
 *
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de
 * confianza.
 */
SET LOCAL search_path TO rutasvzla, pg_catalog;

/**
 * @brief Crear una cuenta con hash de ensayo.
 *
 * @details La función inserta la contraseña procesada por crypt con sal
 * bcrypt de coste 4 y retorna el identificador generado. El coste
 * reducido solo se usa en el fixture.
 *
 * @expected Identificador de cuenta disponible para asociar un actor.
 *
 * @param p_clave Contraseña ficticia (TEXT).
 *
 * @return INTEGER, id_cuenta generado por INSERT RETURNING.
 *
 * @security No se utiliza esta función para crear cuentas operativas.
 */
CREATE FUNCTION pg_temp.cuenta(p_clave text) RETURNS integer
LANGUAGE sql AS $$
    INSERT INTO rutasvzla.cuenta (contrasena)
    VALUES (extensions.crypt(p_clave, extensions.gen_salt('bf', 4))) RETURNING id_cuenta;
$$;

/**
 * @brief Preparar una persona con dos tipos de actor.
 *
 * @details La misma cédula X-SES se usa para visitante y funcionario,
 * con cuentas y contraseñas distintas. Los identificadores generados se
 * guardan mediante \gset.
 */
SELECT pg_temp.cuenta('clave-visitante') AS visitante_id \gset
INSERT INTO visitante VALUES ('X-SES', 'Ana', 'Prueba', 'Venezuela', 'español', '000', 'O+', 'ninguna');
INSERT INTO cuenta_visitante VALUES ('X-SES', :visitante_id);
SELECT pg_temp.cuenta('clave-funcionario') AS funcionario_id \gset
INSERT INTO funcionario VALUES ('X-SES', 'Ana Prueba', 'Inspectora');
INSERT INTO cuenta_funcionario VALUES ('X-SES', :funcionario_id);

/**
 * @brief Preparar guías con el mismo RTN y contraseñas distintas.
 *
 * @details RTN-SES tiene las licencias LIC-1 y LIC-2 y una cuenta
 * independiente por licencia.
 */
SELECT pg_temp.cuenta('clave-licencia-1') AS guia1_id \gset
SELECT pg_temp.cuenta('clave-licencia-2') AS guia2_id \gset
INSERT INTO guia VALUES ('RTN-SES', 'LIC-1', 'Guía de prueba', 3, 10), ('RTN-SES', 'LIC-2', 'Guía de prueba', 3, 10);
INSERT INTO cuenta_guia VALUES ('RTN-SES', 'LIC-1', :guia1_id), ('RTN-SES', 'LIC-2', :guia2_id);

/**
 * @brief Preparar licencias con contraseña coincidente.
 *
 * @details RTN-DOBLE tiene dos licencias y dos cuentas con la misma
 * contraseña de ensayo. El caso comprueba que la licencia también
 * identifica la cuenta.
 */
SELECT pg_temp.cuenta('clave-repetida') AS guia3_id \gset
SELECT pg_temp.cuenta('clave-repetida') AS guia4_id \gset
INSERT INTO guia VALUES ('RTN-DOBLE', 'LIC-A', 'Guía de prueba', 3, 10), ('RTN-DOBLE', 'LIC-B', 'Guía de prueba', 3, 10);
INSERT INTO cuenta_guia VALUES ('RTN-DOBLE', 'LIC-A', :guia3_id), ('RTN-DOBLE', 'LIC-B', :guia4_id);
SELECT pg_temp.cuenta('clave-admin') AS admin_id \gset
INSERT INTO administrador VALUES ('A-SES', 'sesiones@example.org');
INSERT INTO cuenta_administrador VALUES ('A-SES', :admin_id);

/**
 * @brief Comprobar un rechazo de autenticación uniforme.
 *
 * @details Invoca fn_iniciar_sesion y falla si la llamada retorna sin
 * error. El manejador solo acepta invalid_password con el mensaje
 * genérico exacto, evitando revelar qué dato no coincide.
 *
 * @expected invalid_password con el mensaje esperado.
 *
 * @param p_tipo Tipo de actor (TEXT).
 *
 * @param p_identificador Identificador del actor (TEXT).
 *
 * @param p_clave Contraseña de ensayo (TEXT).
 *
 * @param p_caso Etiqueta diagnóstica del caso (TEXT).
 *
 * @param p_licencia Licencia de guía (VARCHAR); NULL por defecto.
 *
 * @see fn_iniciar_sesion
 */
CREATE PROCEDURE pg_temp.rechaza(p_tipo text, p_identificador text, p_clave text, p_caso text, p_licencia varchar DEFAULT NULL)
LANGUAGE plpgsql AS $$

/**
 * @brief Caso negativo de integridad o autorización.
 *
 * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
 * aceptó la entrada: %».
 *
 * @expected invalid_password.
 *
 * @details El manejador acepta el error indicado; si no ocurre, RAISE
 * EXCEPTION hace fallar el caso. Las operaciones del subbloque con
 * excepción se revierten.
 */
BEGIN
    PERFORM * FROM rutasvzla.fn_iniciar_sesion(p_tipo, p_identificador, p_clave, p_licencia);
    RAISE EXCEPTION 'Se aceptó la entrada: %', p_caso;
EXCEPTION WHEN invalid_password THEN
    IF SQLERRM <> 'El identificador o la contraseña no coinciden.' THEN
        RAISE EXCEPTION 'El rechazo de «%» revela información: %', p_caso, SQLERRM;
    END IF;
END;
$$;

/**
 * @brief Verificar casos positivos y negativos de HU-08.
 *
 * @details Contrasta los roles derivados de las cuentas y las
 * licencias, los UUID de sesión y el vencimiento del visitante a now()
 * más treinta minutos. Ejecuta rechazos de identificadores,
 * contraseñas, tipos y licencias incorrectos.
 *
 * @expected Las cuentas válidas coinciden con sus identificadores; los
 * demás casos se rechazan uniformemente.
 *
 * @param p_visitante Cuenta del visitante (INTEGER).
 *
 * @param p_funcionario Cuenta del funcionario (INTEGER).
 *
 * @param p_guia1 Cuenta de LIC-1 (INTEGER); parámetro conservado aunque
 * el procedimiento no lo compara directamente.
 *
 * @param p_guia2 Cuenta de LIC-2 (INTEGER).
 *
 * @param p_admin Cuenta administrativa (INTEGER).
 *
 * @param p_guia3 Cuenta de LIC-A (INTEGER).
 *
 * @param p_guia4 Cuenta de LIC-B (INTEGER).
 *
 * @pre Ejecutar con rol_autenticacion.
 */
CREATE PROCEDURE pg_temp.test_iniciar_sesion(p_visitante integer, p_funcionario integer, p_guia1 integer,
                                             p_guia2 integer, p_admin integer, p_guia3 integer, p_guia4 integer)
LANGUAGE plpgsql AS $$
DECLARE
    v_fila RECORD;
BEGIN

    /**
     * @brief HU-08, criterio 1: entra con su identificador y su
     * contraseña; el rol sale de la cuenta encontrada, y la sesión dura
     * 30 minutos.
     */
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante');
    IF v_fila.id_cuenta <> p_visitante OR v_fila.rol <> 'rol_visitante' OR v_fila.id_sesion IS NULL
       OR v_fila.expira <> now() + interval '30 minutes' THEN
        RAISE EXCEPTION 'HU-08: la sesión del visitante no es la esperada: %', v_fila;
    END IF;
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('administrador', 'A-SES', 'clave-admin');
    IF v_fila.id_cuenta <> p_admin OR v_fila.rol <> 'rol_administrador' THEN
        RAISE EXCEPTION 'HU-08: la sesión del administrador no es la esperada';
    END IF;

    /**
     * @brief Criterio 3: la persona con dos roles entra con el rol de
     * la cuenta que usa.
     */
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('funcionario', 'X-SES', 'clave-funcionario');
    IF v_fila.id_cuenta <> p_funcionario OR v_fila.rol <> 'rol_funcionario' THEN
        RAISE EXCEPTION 'HU-08: la misma cédula no abrió la cuenta de funcionario';
    END IF;
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('guia', 'RTN-SES', 'clave-licencia-2', 'LIC-2');
    IF v_fila.id_cuenta <> p_guia2 OR v_fila.rol <> 'rol_guia' THEN
        RAISE EXCEPTION 'HU-08: el guía no entró con la cuenta de su licencia';
    END IF;

    /**
     * @brief Criterio 2: rechazos, todos iguales.
     */
    CALL pg_temp.rechaza('visitante', 'X-SES', 'otra', 'contraseña incorrecta');
    CALL pg_temp.rechaza('visitante', 'NO-EXISTE', 'clave-visitante', 'identificador inexistente');
    CALL pg_temp.rechaza('funcionario', 'X-SES', 'clave-visitante', 'contraseña de otra cuenta de la persona');
    CALL pg_temp.rechaza('administrador', 'X-SES', 'clave-visitante', 'tipo que no es de la cuenta');
    CALL pg_temp.rechaza('guia', 'RTN-SES', 'clave-licencia-2', 'licencia omitida');
    CALL pg_temp.rechaza('guia', 'RTN-SES', 'clave-licencia-2', 'licencia vacía', '');
    CALL pg_temp.rechaza('guia', 'RTN-SES', 'clave-licencia-2', 'contraseña de otra licencia', 'LIC-1');
    CALL pg_temp.rechaza('guia', 'RTN-DOBLE', 'clave-repetida', 'licencia ajena al RTN', 'LIC-2');
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('guia', 'RTN-DOBLE', 'clave-repetida', 'LIC-A');
    ASSERT v_fila.id_cuenta = p_guia3 AND v_fila.rol = 'rol_guia';
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_iniciar_sesion('guia', 'RTN-DOBLE', 'clave-repetida', 'LIC-B');
    ASSERT v_fila.id_cuenta = p_guia4 AND v_fila.rol = 'rol_guia';
    CALL pg_temp.rechaza('superusuario', 'X-SES', 'clave-visitante', 'tipo desconocido');
    CALL pg_temp.rechaza('visitante', NULL, 'clave-visitante', 'identificador vacío');
END;
$$;

/**
 * @brief Verificar sesiones independientes y cierre idempotente.
 *
 * @details Inicia dos sesiones del visitante, comprueba que sus UUID
 * difieran y valida A. Cierra A, comprueba que B sigue vigente y repite
 * el cierre sobre A y un UUID aleatorio.
 *
 * @expected A deja de ser válida; B permanece vigente y los UUID
 * inexistentes no validan.
 *
 * @param p_visitante Identificador esperado de la cuenta (INTEGER).
 *
 * @pre Ejecutar con rol_autenticacion.
 *
 * @see fn_validar_sesion
 *
 * @see sp_cerrar_sesion
 */
CREATE PROCEDURE pg_temp.test_sesiones(p_visitante integer)
LANGUAGE plpgsql AS $$
DECLARE
    v_a uuid;
    v_b uuid;
    v_fila RECORD;
BEGIN

    /**
     * @brief Cada inicio de sesión es una sesión independiente (cierre
     * por dispositivo).
     */
    SELECT id_sesion INTO STRICT v_a FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante');
    SELECT id_sesion INTO STRICT v_b FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante');
    IF v_a = v_b THEN
        RAISE EXCEPTION 'Dos inicios de sesión dieron el mismo identificador';
    END IF;
    SELECT * INTO STRICT v_fila FROM rutasvzla.fn_validar_sesion(v_a);
    IF v_fila.id_cuenta <> p_visitante OR v_fila.rol <> 'rol_visitante' THEN
        RAISE EXCEPTION 'La sesión vigente no se validó';
    END IF;

    /**
     * @brief Cerrar A no cierra B.
     */
    CALL rutasvzla.sp_cerrar_sesion(v_a);
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(v_a)) THEN
        RAISE EXCEPTION 'La sesión cerrada sigue válida';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(v_b)) THEN
        RAISE EXCEPTION 'Cerrar una sesión cerró también la otra';
    END IF;

    /**
     * @brief Cerrar dos veces, o una sesión que no existe, no falla ni
     * revela nada.
     */
    CALL rutasvzla.sp_cerrar_sesion(v_a);
    CALL rutasvzla.sp_cerrar_sesion(gen_random_uuid());
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(gen_random_uuid())) THEN
        RAISE EXCEPTION 'Se validó una sesión inexistente';
    END IF;
END;
$$;

/**
 * @brief Conceder los auxiliares al rol de autenticación.
 *
 * @details Los procedimientos de ensayo se ejecutan como invocador y
 * comprueban las rutinas de autenticación con los permisos del actor
 * técnico previsto.
 */
GRANT EXECUTE ON PROCEDURE pg_temp.rechaza(text, text, text, text, varchar),
                           pg_temp.test_iniciar_sesion(integer, integer, integer, integer, integer, integer, integer),
                           pg_temp.test_sesiones(integer) TO rol_autenticacion;

/**
 * @brief Privilegios efectivos: solo rol_autenticacion ejecuta las tres
 * rutinas, y nadie lee la tabla de sesiones directamente.
 */
DO $$
DECLARE
    v_rutina text;
    v_rol text;
BEGIN

    /**
     * @brief Comprobar permisos de autenticación por firma.
     *
     * @details El bucle compara EXECUTE de las tres rutinas con los
     * siete roles; otro bucle inspecciona los permisos directos de tres
     * roles sobre sesion_web. pg_proc se consulta para detectar el
     * nombre contrasena entre los argumentos.
     *
     * @expected Solo rol_autenticacion entre los roles examinados tiene
     * EXECUTE; los roles inspeccionados no acceden directamente a
     * sesion_web.
     */
    FOREACH v_rutina IN ARRAY ARRAY['rutasvzla.fn_iniciar_sesion(varchar, varchar, text, varchar)',
                                    'rutasvzla.fn_validar_sesion(uuid)',
                                    'rutasvzla.sp_cerrar_sesion(uuid)'] LOOP
        FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_guia', 'rol_comercio', 'rol_ente',
                                     'rol_funcionario', 'rol_administrador', 'rol_autenticacion'] LOOP
            IF has_function_privilege(v_rol, v_rutina, 'EXECUTE') <> (v_rol = 'rol_autenticacion') THEN
                RAISE EXCEPTION 'Privilegio inesperado de % sobre %', v_rol, v_rutina;
            END IF;
        END LOOP;
    END LOOP;
    FOREACH v_rol IN ARRAY ARRAY['rol_visitante', 'rol_administrador', 'rol_autenticacion'] LOOP
        IF has_table_privilege(v_rol, 'rutasvzla.sesion_web', 'SELECT, INSERT, UPDATE, DELETE') THEN
            RAISE EXCEPTION '% accede directamente a sesion_web', v_rol;
        END IF;
    END LOOP;

    /**
     * @brief Nunca se devuelve el hash de la contraseña.
     */
    IF EXISTS (SELECT 1 FROM pg_proc p WHERE p.oid = 'rutasvzla.fn_iniciar_sesion(varchar, varchar, text, varchar)'::regprocedure
               AND 'contrasena' = ANY (p.proargnames)) THEN
        RAISE EXCEPTION 'fn_iniciar_sesion devuelve la contraseña';
    END IF;
END
$$;

/**
 * @brief Ejecutar los casos como la aplicación.
 */
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;

/**
 * @brief Ejecutar los escenarios de autenticación.
 *
 * @details El script cambia la autorización de sesión a app_rv_auth y
 * adopta rol_autenticacion. Los argumentos de los auxiliares se
 * sustituyen con variables del cliente.
 */
CALL pg_temp.test_iniciar_sesion(:visitante_id, :funcionario_id, :guia1_id, :guia2_id, :admin_id, :guia3_id, :guia4_id);
CALL pg_temp.test_sesiones(:visitante_id);

/**
 * @brief rol_autenticacion no ejecuta rutinas de actor.
 */
DO $$

/**
 * @brief Caso negativo de integridad o autorización.
 *
 * @scenario El caso falla si se alcanza el mensaje de ensayo:
 * «rol_autenticacion ejecutó una rutina de actor».
 *
 * @expected insufficient_privilege.
 *
 * @details El manejador acepta el error indicado; si no ocurre, RAISE
 * EXCEPTION hace fallar el caso. Las operaciones del subbloque con
 * excepción se revierten.
 */
BEGIN
    PERFORM rutasvzla.fn_visitante_actual();
    RAISE EXCEPTION 'rol_autenticacion ejecutó una rutina de actor';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END
$$;

/**
 * @brief Preparar las sesiones para los casos de invalidación.
 *
 * @details Se generan dos UUID, uno de visitante y otro de funcionario.
 * El propietario retrocede las fechas de la primera sesión y elimina la
 * asociación cuenta_funcionario de la segunda; luego se vuelve al rol
 * de autenticación.
 *
 * @expected fn_validar_sesion no retorna filas para ninguno de los
 * UUID.
 */
SELECT id_sesion AS vencida FROM rutasvzla.fn_iniciar_sesion('visitante', 'X-SES', 'clave-visitante') \gset
SELECT id_sesion AS huerfana FROM rutasvzla.fn_iniciar_sesion('funcionario', 'X-SES', 'clave-funcionario') \gset
RESET ROLE;
RESET SESSION AUTHORIZATION;
SET LOCAL ROLE rv_owner;
UPDATE rutasvzla.sesion_web SET emitida = now() - interval '31 minutes', expira = now() - interval '1 minute' WHERE id_sesion = :'vencida';
DELETE FROM rutasvzla.cuenta_funcionario WHERE id_cuenta = :funcionario_id;
RESET ROLE;
SET LOCAL SESSION AUTHORIZATION app_rv_auth;
SET LOCAL ROLE rol_autenticacion;
SELECT set_config('rv.vencida', :'vencida', true), set_config('rv.huerfana', :'huerfana', true) \gset
DO $$
BEGIN

    /**
     * @brief Comprobar los dos escenarios de invalidación.
     *
     * @details Las variables de configuración rv.vencida y rv.huerfana
     * permiten transportar los UUID a un bloque DO sin interpolar
     * variables psql dentro del cuerpo dollar-quoted.
     *
     * @expected No hay sesión válida para la vencida ni para la cuenta
     * sin asociación.
     */
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(current_setting('rv.vencida')::uuid)) THEN
        RAISE EXCEPTION 'Una sesión vencida sigue válida';
    END IF;
    IF EXISTS (SELECT 1 FROM rutasvzla.fn_validar_sesion(current_setting('rv.huerfana')::uuid)) THEN
        RAISE EXCEPTION 'Sigue válida la sesión de una cuenta que ya no es de ese actor';
    END IF;
END
$$;
\echo OK: inicio de sesión (HU-08) y sesiones por dispositivo

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;