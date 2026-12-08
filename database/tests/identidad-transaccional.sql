-- ============================================================
/**
 * @file database/tests/identidad-transaccional.sql
 *
 * @author Valeria Loreto
 *
 * @brief Verifica la resolución de identidad desde app.id_cuenta y la
 * autorización por tipo de actor.
 *
 * @spec SDD-SEG
 *
 * @test Verifica la resolución de identidad desde app.id_cuenta y la
 * autorización por tipo de actor.
 *
 * @scenario Crea una cuenta administrativa y una visitante. Prueba
 * ausencia de contexto, valores inválidos y discordancia entre cuenta y
 * tipo de actor. Construye una función SECURITY DEFINER de ensayo y
 * contrasta los permisos de administrador y visitante.
 *
 * @expected Las identidades incorrectas producen
 * insufficient_privilege; la cuenta administrativa resuelve
 * ADMIN-SESION. Solo el administrador puede ejecutar la función de
 * ensayo entre los roles comparados.
 *
 * @restriction RR-61
 *
 * @pre Ejecutar mediante psql después de build.sql en una base de
 * pruebas autorizada, con ON_ERROR_STOP habilitado y
 * plpgsql.check_asserts activo. Los identificadores de ensayo deben
 * estar libres. No debe existir un contexto de identidad válido previo.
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
 * @note La prueba supone que la sesión no trae un contexto
 * app.id_cuenta válido previo. No verifica cookies firmadas, pools ni
 * la autenticidad del contexto establecido por el servidor de
 * aplicación.
 *
 * @post ROLLBACK revierte las modificaciones transaccionales y ajustes
 * locales. No restaura los valores consumidos de secuencias ni elimina
 * las variables de psql.
 *
 * @see database/03_reglas/actores-identidades.sql
 *
 * @see docs/development/security.md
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
SET LOCAL search_path = rutasvzla, pg_temp;
DO $$
DECLARE
    cuenta_admin integer;
    cuenta_visitante_prueba integer;
    contexto text;
BEGIN

    /**
     * @brief Preparar dos cuentas con asociaciones excluyentes.
     *
     * @details Se crea ADMIN-SESION y VIS-SESION, cada uno con su
     * cuenta. Se validan las restricciones antes de probar los
     * contextos.
     */
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO cuenta_admin;
    INSERT INTO administrador VALUES ('ADMIN-SESION', 'admin@example.test');
    INSERT INTO cuenta_administrador VALUES ('ADMIN-SESION', cuenta_admin);
    INSERT INTO cuenta (contrasena) VALUES ('hash-fixture') RETURNING id_cuenta INTO cuenta_visitante_prueba;
    INSERT INTO visitante VALUES ('VIS-SESION','Ana','Gil','Venezuela','Español','000','O+','Ninguna');
    INSERT INTO cuenta_visitante VALUES ('VIS-SESION', cuenta_visitante_prueba);
    SET CONSTRAINTS ALL IMMEDIATE;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una sesión ausente».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_cuenta_actual();
        RAISE EXCEPTION 'Se aceptó una sesión ausente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Probar valores inválidos de identidad transaccional.
     *
     * @details Se asignan cadena vacía, texto no numérico, número fuera
     * del rango de INTEGER y un identificador negativo. set_config con
     * true limita el cambio al contexto transaccional.
     *
     * @expected insufficient_privilege en cada intento.
     */
    FOREACH contexto IN ARRAY ARRAY['', 'abc', '123456789012345', '-1'] LOOP
        PERFORM set_config('app.id_cuenta', contexto, true);

        /**
         * @brief Caso negativo de integridad o autorización.
         *
         * @scenario El caso falla si se alcanza el mensaje de ensayo:
         * «Se aceptó un contexto inválido».
         *
         * @expected insufficient_privilege.
         *
         * @details El manejador acepta el error indicado; si no ocurre,
         * RAISE EXCEPTION hace fallar el caso. Las operaciones del
         * subbloque con excepción se revierten.
         */
        BEGIN
            PERFORM fn_cuenta_actual();
            RAISE EXCEPTION 'Se aceptó un contexto inválido';
        EXCEPTION WHEN insufficient_privilege THEN NULL;
        END;
    END LOOP;

    /**
     * @brief Rechazar una cuenta de visitante como administrador.
     *
     * @details La cuenta existe pero su asociación no corresponde al
     * tipo solicitado.
     *
     * @expected insufficient_privilege.
     */
    PERFORM set_config('app.id_cuenta', cuenta_visitante_prueba::text, true);

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta de visitante como administrador».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_administrador_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta de visitante como administrador';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Contrastar la exclusividad del tipo de actor.
     *
     * @details Se fija la cuenta administrativa y se intenta resolverla
     * como visitante, comercio, funcionario, ente y guía.
     *
     * @expected insufficient_privilege en todos los tipos ajenos.
     */
    PERFORM set_config('app.id_cuenta', cuenta_admin::text, true);

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta ajena al tipo visitante».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_visitante_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo visitante';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta ajena al tipo comercio».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_comercio_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo comercio';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta ajena al tipo funcionario».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_funcionario_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo funcionario';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta ajena al tipo ente».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_ente_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo ente';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Caso negativo de integridad o autorización.
     *
     * @scenario El caso falla si se alcanza el mensaje de ensayo: «Se
     * aceptó una cuenta ajena al tipo guia».
     *
     * @expected insufficient_privilege.
     *
     * @details El manejador acepta el error indicado; si no ocurre,
     * RAISE EXCEPTION hace fallar el caso. Las operaciones del
     * subbloque con excepción se revierten.
     */
    BEGIN
        PERFORM fn_guia_actual();
        RAISE EXCEPTION 'Se aceptó una cuenta ajena al tipo guia';
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;

    /**
     * @brief Verificar el caso positivo de identidad.
     *
     * @details IS DISTINCT FROM permite detectar discrepancias incluso
     * si alguna función devuelve NULL.
     *
     * @expected Coinciden la cuenta administrativa y ADMIN-SESION.
     */
    IF fn_cuenta_actual() IS DISTINCT FROM cuenta_admin OR
       fn_administrador_actual() IS DISTINCT FROM 'ADMIN-SESION' THEN
        RAISE EXCEPTION 'La identidad no coincide con la sesión';
    END IF;
END $$;

/**
 * @brief Crear una rutina protegida de ensayo.
 *
 * @details La función SQL delega en fn_administrador_actual y se
 * concede al rol administrador. El propietario es rv_owner y la ruta de
 * búsqueda queda fijada.
 *
 * @expected El administrador obtiene ADMIN-SESION sin SELECT sobre
 * cuenta ni EXECUTE directo sobre fn_cuenta_actual.
 *
 * @return VARCHAR con la identidad administrativa.
 *
 * @security SECURITY DEFINER ejecuta con los privilegios del
 * propietario. No altera app.id_cuenta.
 */
CREATE FUNCTION prueba_operacion_administrativa() RETURNS varchar
LANGUAGE sql SECURITY DEFINER SET search_path = rutasvzla, pg_temp
AS 'SELECT fn_administrador_actual()';
GRANT EXECUTE ON FUNCTION prueba_operacion_administrativa() TO rol_administrador;
SET LOCAL ROLE rol_administrador;
DO $$
BEGIN
    ASSERT prueba_operacion_administrativa() = 'ADMIN-SESION';
    ASSERT NOT has_function_privilege('fn_cuenta_actual()', 'EXECUTE');
    ASSERT NOT has_table_privilege('cuenta', 'SELECT');
END $$;

/**
 * @brief Comprobar la ausencia de permiso del visitante.
 *
 * @details La última aserción inspecciona EXECUTE sobre la función de
 * ensayo.
 *
 * @expected No se concede ejecución al visitante.
 */
SET LOCAL ROLE rol_visitante;
DO $$
BEGIN
    ASSERT NOT has_function_privilege('prueba_operacion_administrativa()', 'EXECUTE');
END $$;

/**
 * @brief Revertir la transacción de ensayo.
 *
 * @post Se descartan los cambios transaccionales; las variables del
 * cliente y los valores consumidos de secuencia no se restauran.
 */
ROLLBACK;