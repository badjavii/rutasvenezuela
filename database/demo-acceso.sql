-- ============================================================
/**
 * @file database/demo-acceso.sql
 *
 * @author Sebastián Armas
 *
 * @brief Aprovisiona una contraseña común exclusivamente para las
 * cuentas ficticias seleccionadas por los prefijos de demostración.
 *
 * @spec SDD-AC-01
 *
 * @param demo_clave Variable del cliente psql que contiene la
 * contraseña de ensayo. Debe tener al menos 12 caracteres según
 * length().
 *
 * @dependencies psql, esquema rutasvzla construido con datos de
 * demostración, relaciones de identidad y pgcrypto instalado en
 * extensions.
 *
 * @pre Conexión administrativa local autorizada, con permisos efectivos
 * para actualizar cuenta, consultar sus seis asociaciones y ejecutar
 * las funciones criptográficas. No usar app_rv ni las otras cuentas
 * técnicas.
 *
 * @details Se conserva el identificador de cada cuenta y su asociación
 * con el actor. Se seleccionan los identificadores mediante UNION ALL
 * de las seis relaciones y se reemplaza contrasena con crypt y una sal
 * bcrypt de coste 10 generada por gen_salt. El IN limita las filas por
 * identificador aunque la unión contenga duplicados.
 *
 * @security La contraseña de los actores ficticios no es la contraseña
 * de los logins PostgreSQL. No se modifica ningún rol, membresía ni
 * privilegio. El secreto se obtiene de psql y se fija en rv.demo_clave
 * con alcance transaccional; gset captura el valor en el cliente y
 * evita mostrar el resultado de SELECT, pero no elimina las copias en
 * variables del cliente ni garantiza que no se registre la sentencia.
 *
 * @transaction BEGIN contiene la fijación del contexto, la comprobación
 * de longitud y la actualización. COMMIT confirma los hashes; los
 * errores previos impiden confirmar el conjunto en una ejecución no
 * interactiva con ON_ERROR_STOP.
 *
 * @warning Usar solo una base ficticia y verificar que los prefijos
 * seleccionan únicamente las cuentas de ensayo. No guardar el secreto
 * en Git, historial, argumentos visibles ni logs; no compartirlo fuera
 * del entorno autorizado. El script no comprueba cuántas cuentas fueron
 * seleccionadas.
 *
 * @note El uso original es psql "$ADMIN_DATABASE_URL" -v
 * demo_clave="<contraseña de al menos 12 caracteres>" -f
 * database/demo-acceso.sql. Preferir suministrar la variable en una
 * sesión privada de psql para evitar escribir el secreto en el comando
 * de shell. El guía de ejemplo se identifica por RTN-DEMO-001 y
 * LIC-CCS-101, además de la contraseña.
 *
 * @post Si COMMIT concluye, los hashes de las cuentas seleccionadas
 * quedan actualizados. No se revocan las sesiones web emitidas ni se
 * eliminan las variables psql demo_clave y clave_fijada.
 *
 * @see specs/actors-commerce/actores-identidades/spec.md
 *
 * @see database/00_esquema.sql
 *
 * @see database/build.sql
 *
 * @see database/03_reglas/inicio-sesion.sql
 *
 * @see database/README.md
 */
-- ============================================================


/**
 * @brief Interrumpir la ejecución ante un error no controlado.
 *
 * @details ON_ERROR_STOP es una variable de psql, no una configuración
 * del gestor.
 */
\set ON_ERROR_STOP on

/**
 * @brief Comprobar que existe la variable demo_clave.
 *
 * @details La expresión :{?demo_clave} comprueba existencia, no
 * contenido. Si falta, se muestra el aviso y quit termina psql sin
 * ejecutar la actualización.
 *
 * @note La salida mediante quit no constituye por sí misma una señal de
 * fallo SQL.
 */
\if :{?demo_clave}
\else
\echo 'Falta -v demo_clave="..."'
\quit
\endif

/**
 * @brief Abrir la transacción de aprovisionamiento.
 *
 * @details Las operaciones posteriores de contexto, validación y
 * actualización pertenecen a esta transacción.
 */
BEGIN;

/**
 * @brief Fijar la contraseña de ensayo en el contexto transaccional.
 *
 * @details La sustitución :'demo_clave' produce un literal SQL citado
 * por psql. El tercer argumento true limita set_config a la
 * transacción. gset captura el resultado bajo clave_fijada sin
 * imprimirlo como fila.
 *
 * @security Ambas variables de psql pueden conservar el secreto después
 * de COMMIT. No habilitar trazas de consultas o variables que lo
 * expongan.
 */
SELECT set_config('rv.demo_clave', :'demo_clave', true) AS clave_fijada \gset

/**
 * @brief Validar la longitud mínima de la contraseña.
 *
 * @exception raise_exception (P0001) Si length devuelve un valor menor
 * que 12.
 *
 * @note Se mide longitud de texto, no entropía ni calidad criptográfica
 * de la contraseña.
 */
DO $$
BEGIN
    IF length(current_setting('rv.demo_clave')) < 12 THEN
        RAISE EXCEPTION 'La contraseña de demostración debe tener al menos 12 caracteres';
    END IF;
END
$$;

/**
 * @brief Sustituir los hashes de las cuentas ficticias seleccionadas.
 *
 * @details Los visitantes, entes, funcionarios y administradores se
 * seleccionan por DEMO-; los guías por RTN-DEMO- y los comercios por
 * J-DEMO-. Los patrones se aplican a sus identificadores de actor. Cada
 * fila actualizada recibe un hash mediante extensions.crypt y
 * extensions.gen_salt.
 *
 * @security No se actualizan asociaciones, identificadores ni
 * contraseñas de roles del clúster. La pertenencia al conjunto depende
 * de los prefijos, no de una marca de entorno.
 *
 * @see cuenta
 *
 * @see extensions.crypt
 *
 * @see extensions.gen_salt
 */
UPDATE rutasvzla.cuenta c
SET contrasena = extensions.crypt(current_setting('rv.demo_clave'), extensions.gen_salt('bf', 10))
WHERE c.id_cuenta IN (
    SELECT id_cuenta FROM rutasvzla.cuenta_visitante WHERE cedula_pasaporte LIKE 'DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_guia WHERE rtn LIKE 'RTN-DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_comercio WHERE rif_juridico LIKE 'J-DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_ente_publico WHERE rif_institucional LIKE 'DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_funcionario WHERE cedula_funcionario LIKE 'DEMO-%'
    UNION ALL SELECT id_cuenta FROM rutasvzla.cuenta_administrador WHERE cedula_admin LIKE 'DEMO-%');

/**
 * @brief Confirmar el aprovisionamiento de las cuentas de demostración.
 *
 * @post Se persiste el cambio de contraseña. El contexto local del
 * servidor finaliza; las variables del cliente y las sesiones
 * previamente emitidas no se limpian automáticamente.
 */
COMMIT;