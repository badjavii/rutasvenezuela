-- ============================================================
/**
 * @file database/04_seguridad/rls-selectivo.sql
 *
 * @brief Configura el aislamiento selectivo de las consultas de incidencias y
 * del reporte de conservación RP-1.
 *
 * @spec SDD-SEG
 *
 * @role rv_owner, rv_reader
 *
 * @functions
 * 1. fn_rls_institucion
 * 2. fn_rls_incidencia
 *
 * @policy
 * 1. competencia_lectura: SELECT sobre competencia.
 * 2. incidencia_lectura: SELECT sobre incidencia.
 *
 * @privileges
 * rv_reader:
 * 1. USAGE sobre rutasvzla.
 * 2. SELECT sobre competencia, incidencia, afecta_hito y afecta_tramo.
 * 3. SELECT por columna sobre prorroga, pertenece_a y hito.
 * 4. EXECUTE sobre seis funciones auxiliares.
 * 5. CREATE temporal sobre rutasvzla, revocado al finalizar.
 *
 * @pre Las relaciones, las funciones de identidad, las rutinas de incidencias
 * y RP-1 y los roles rv_owner y rv_reader deben existir. La construcción debe
 * ejecutarse en una transacción, inicialmente como rv_owner, con un usuario
 * autorizado para transferir la propiedad y asumir los roles necesarios.
 *
 * @details Separa la propiedad de las tablas de la propiedad de las cuatro
 * funciones de lectura sujetas a RLS. Las tablas permanecen bajo rv_owner y
 * las funciones de consulta pasan a rv_reader. Las funciones auxiliares que
 * resuelven la institución y su competencia conservan el propietario
 * original, evitando la recursión de las políticas.
 *
 * @security rv_reader es un rol interno sin LOGIN ni BYPASSRLS. No se concede
 * como membresía a las cuentas técnicas de aplicación. SECURITY DEFINER
 * cambia el usuario efectivo durante la ejecución, pero no sustituye la
 * identidad transaccional obtenida mediante fn_cuenta_actual().
 *
 * @note ENABLE ROW LEVEL SECURITY no equivale a FORCE ROW LEVEL SECURITY. El
 * propietario de las tablas conserva su excepción ordinaria a RLS; las
 * escrituras continúan autorizándose en las rutinas y mediante las
 * restricciones del gestor.
 *
 * @post Las cuatro funciones de consulta tienen como propietario a rv_reader,
 * las políticas están habilitadas y se retira la concesión temporal de
 * CREATE. Se recupera rv_owner para continuar la construcción.
 *
 * @see docs/development/security.md
 *
 * @see docs/development/rls-selectivo.md
 *
 * @see database/04_seguridad/incidencias-gestion.sql
 *
 * @see database/04_seguridad/reportes-conservacion.sql
 */
-- ============================================================

/**
 * @brief Configura la resolución de nombres de los objetos de seguridad.
 *
 * @pre El rol efectivo al ingresar en este archivo debe ser rv_owner.
 *
 * @details Prioriza rutasvzla para resolver tablas y funciones no
 * calificadas. No altera el search_path de las funciones que declaran su
 * propia configuración.
 */
SET search_path TO rutasvzla, pg_catalog;

-- Qué hace: Política RLS: dice si la sesión es ese ente o un funcionario suyo.
/**
 * @brief Determina si la cuenta transaccional representa a una institución,
 * directamente o mediante la adscripción de un funcionario.
 *
 * @spec SDD-SEG
 *
 * @param p_rif RIF institucional cuya relación con la cuenta actual se
 * comprueba (varchar).
 *
 * @return boolean. true si existe una asociación directa de la cuenta con el
 * ente o si la cuenta corresponde a un funcionario adscrito al ente; false en
 * ausencia de ambas asociaciones.
 *
 * @pre La identidad transaccional debe poder resolverse mediante
 * fn_cuenta_actual().
 *
 * @details Recupera el identificador de cuenta desde el contexto de la
 * transacción, no desde un parámetro de identidad suministrado por el
 * cliente. El primer EXISTS consulta cuenta_ente_publico; el segundo
 * relaciona cuenta_funcionario con pertenece_a mediante cedula_funcionario.
 * OR permite cualquiera de las dos formas de representación.
 *
 * @security SECURITY DEFINER ejecuta bajo rv_owner y fija search_path a
 * rutasvzla, pg_temp. De esta manera rv_reader puede comprobar el vínculo
 * institucional sin recibir SELECT sobre las relaciones de cuentas. La
 * función comprueba asociaciones, no reemplaza la validación del rol
 * funcional efectuada por las consultas de entrada.
 *
 * @see fn_cuenta_actual
 *
 * @see fn_rls_incidencia
 *
 * @see competencia_lectura
 */
CREATE FUNCTION fn_rls_institucion(p_rif varchar) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
DECLARE
    v_cuenta integer := fn_cuenta_actual();
BEGIN
    RETURN EXISTS (SELECT 1 FROM cuenta_ente_publico
                   WHERE id_cuenta=v_cuenta AND rif_institucional=p_rif)
        OR EXISTS (SELECT 1 FROM cuenta_funcionario cf JOIN pertenece_a pa USING(cedula_funcionario)
                   WHERE cf.id_cuenta=v_cuenta AND pa.rif_institucional=p_rif);
END;
$$;

-- Qué hace: Política RLS: dice si la incidencia toca un municipio de competencia del ente de la sesión.
/**
 * @brief Comprueba si una incidencia afecta al menos un municipio de
 * competencia de la institución representada por la cuenta.
 *
 * @spec SDD-SEG
 *
 * @param p_reporte Número identificador del reporte de incidencia (integer).
 *
 * @return boolean. true cuando existe al menos una coincidencia territorial
 * cuya institución está vinculada a la cuenta actual; false si no existe.
 *
 * @details Obtiene los municipios afectados mediante
 * fn_territorio_incidencia() y los relaciona con competencia por
 * nombre_estado y nombre_municipio. Para cada coincidencia verifica la
 * representación institucional mediante fn_rls_institucion(). EXISTS
 * comprueba la existencia de una coincidencia, sin multiplicar el resultado
 * por la cantidad de municipios afectados.
 *
 * @security Ejecuta con SECURITY DEFINER bajo rv_owner y fija search_path.
 * Como competencia pertenece a rv_owner y no se configura FORCE RLS, su
 * lectura interna no vuelve a aplicar competencia_lectura, evitando una
 * dependencia recursiva de las políticas. No concede acceso directo a los
 * actores funcionales.
 *
 * @see fn_rls_institucion
 *
 * @see fn_territorio_incidencia
 *
 * @see incidencia_lectura
 */
CREATE FUNCTION fn_rls_incidencia(p_reporte integer) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    RETURN EXISTS (SELECT 1 FROM competencia c
                   JOIN fn_territorio_incidencia(p_reporte) t USING(nombre_estado,nombre_municipio)
                   WHERE fn_rls_institucion(c.rif_institucional));
END;
$$;

/**
 * @brief Habilita la seguridad por fila en competencia.
 *
 * @policy competencia_lectura
 *
 * @details Activa la evaluación de políticas para roles sujetos a RLS. Si no
 * existe una política aplicable, el acceso por fila queda denegado por
 * defecto.
 *
 * @security No se utiliza FORCE ROW LEVEL SECURITY; el propietario de
 * competencia conserva su excepción ordinaria.
 */
ALTER TABLE competencia ENABLE ROW LEVEL SECURITY;

/**
 * @brief Habilita la seguridad por fila en incidencia.
 *
 * @policy incidencia_lectura
 *
 * @details Las consultas bajo rv_reader quedan sujetas a las políticas
 * aplicables. La activación no crea por sí misma una concesión SELECT ni
 * autoriza escrituras.
 *
 * @security El modelo conserva las comprobaciones de identidad, competencia y
 * transición de estado en las rutinas de escritura.
 */
ALTER TABLE incidencia ENABLE ROW LEVEL SECURITY;

/**
 * @brief Restringe la lectura de competencias a la institución representada
 * por la cuenta transaccional.
 *
 * @policy competencia_lectura
 *
 * @role rv_reader
 *
 * @privilege SELECT
 *
 * @details USING evalúa fn_rls_institucion() con el RIF de cada fila
 * candidata. Solo se consideran visibles las filas para las que el predicado
 * resulta verdadero.
 *
 * @security La política se limita a SELECT para rv_reader; no concede el
 * privilegio de tabla requerido ni define WITH CHECK para escrituras.
 *
 * @see fn_rls_institucion
 */
CREATE POLICY competencia_lectura ON competencia FOR SELECT TO rv_reader
    USING (fn_rls_institucion(rif_institucional));

/**
 * @brief Restringe las incidencias consultables según la competencia
 * territorial.
 *
 * @policy incidencia_lectura
 *
 * @role rv_reader
 *
 * @privilege SELECT
 *
 * @details USING evalúa fn_rls_incidencia() para el número de reporte de cada
 * fila candidata. Basta una coincidencia territorial autorizada para que la
 * incidencia sea visible según esta política.
 *
 * @security No otorga SELECT por sí misma. Las rutinas de consulta pueden
 * aplicar filtros adicionales; el predicado no sustituye las comprobaciones
 * de rol e identidad en ellas.
 *
 * @see fn_rls_incidencia
 */
CREATE POLICY incidencia_lectura ON incidencia FOR SELECT TO rv_reader
    USING (fn_rls_incidencia(numero_reporte));

/**
 * @brief Permite resolver objetos de rutasvzla al rol interno de lectura.
 *
 * @role rv_reader
 *
 * @privilege USAGE
 *
 * @security USAGE permite utilizar el esquema para localizar objetos, pero
 * cada objeto requiere sus privilegios propios. No concede CREATE.
 */
GRANT USAGE ON SCHEMA rutasvzla TO rv_reader;

/**
 * @brief Autoriza la lectura de competencias, incidencias y sus objetivos
 * afectados.
 *
 * @role rv_reader
 *
 * @privilege SELECT
 *
 * @details competencia e incidencia proporcionan los datos sujetos a las
 * políticas. afecta_hito y afecta_tramo permiten recuperar los objetivos
 * relacionados con los reportes.
 *
 * @security Las dos primeras tablas están sujetas a RLS; afecta_hito y
 * afecta_tramo reciben SELECT interno sin políticas propias en este archivo.
 * Su exposición a los actores depende de las funciones autorizadas.
 */
GRANT SELECT ON competencia, incidencia, afecta_hito, afecta_tramo TO rv_reader;

/**
 * @brief Autoriza los campos necesarios para determinar el límite temporal de
 * una incidencia.
 *
 * @role rv_reader
 *
 * @privilege SELECT por columna
 *
 * @details numero_reporte permite relacionar la prórroga con la incidencia;
 * nueva_fecha permite determinar la extensión vigente.
 *
 * @security Esta concesión no incluye justificaciones ni otras columnas de
 * prorroga.
 */
GRANT SELECT (numero_reporte,nueva_fecha) ON prorroga TO rv_reader;

/**
 * @brief Autoriza las columnas necesarias para identificar la adscripción
 * institucional.
 *
 * @role rv_reader
 *
 * @privilege SELECT por columna
 *
 * @details La consulta de incidencias utiliza cedula_funcionario y
 * rif_institucional para comprobar el ámbito territorial del funcionario.
 *
 * @security La concesión se limita a las columnas enumeradas.
 */
GRANT SELECT (cedula_funcionario,rif_institucional) ON pertenece_a TO rv_reader;

/**
 * @brief Autoriza los atributos requeridos por los indicadores patrimoniales
 * de RP-1.
 *
 * @role rv_reader
 *
 * @privilege SELECT por columna
 *
 * @details Los nombres de estado y municipio permiten relacionar los hitos
 * con competencia. estado_operativo permite calcular los conteos de
 * conservación.
 *
 * @security La concesión no incluye la ficha patrimonial completa ni permite
 * modificar el estado de los hitos.
 */
GRANT SELECT (nombre_estado,nombre_municipio,estado_operativo) ON hito TO rv_reader;

/**
 * @brief Autoriza las funciones auxiliares requeridas por las políticas y las
 * consultas restringidas.
 *
 * @role rv_reader
 *
 * @privilege EXECUTE
 *
 * @details Las funciones concedidas cumplen las siguientes tareas:
 *
 * - fn_rls_institucion: comprueba la representación institucional.
 * - fn_rls_incidencia: comprueba la competencia territorial.
 * - fn_funcionario_actual y fn_ente_actual: resuelven identidad.
 * - fn_territorio_incidencia: identifica municipios afectados.
 * - fn_estado_incidencia_vigente: calcula el estado efectivo.
 *
 * @security La concesión se limita a las firmas enumeradas. No concede
 * EXECUTE general sobre las rutinas del esquema ni transfiere sus
 * propietarios.
 */
GRANT EXECUTE ON FUNCTION fn_rls_institucion(varchar), fn_rls_incidencia(integer),
    fn_funcionario_actual(), fn_ente_actual(), fn_territorio_incidencia(integer),
    fn_estado_incidencia_vigente(integer,varchar,date) TO rv_reader;

/**
 * @brief Concede temporalmente CREATE al nuevo propietario de las funciones
 * de consulta.
 *
 * @role rv_reader
 *
 * @privilege CREATE
 *
 * @details PostgreSQL requiere que el nuevo propietario de una función tenga
 * CREATE en el esquema correspondiente para la transferencia de propiedad
 * realizada por un usuario no superusuario.
 *
 * @warning Este permiso solo se necesita durante la construcción. Se revoca
 * después de transferir la propiedad de las cuatro funciones. No se concede a
 * los actores de aplicación.
 */
GRANT CREATE ON SCHEMA rutasvzla TO rv_reader;

/**
 * @brief Recupera el usuario de sesión autorizado para transferir la
 * propiedad de las funciones.
 *
 * @pre El usuario de construcción debe disponer de la autoridad sobre las
 * funciones y de la capacidad de asumir rv_reader.
 *
 * @details RESET ROLE abandona el rol efectivo rv_owner utilizado para la
 * construcción y recupera la identidad de sesión. No finaliza la transacción.
 */
RESET ROLE;

/**
 * @brief Transfiere fn_consultar_incidencias al propietario de lectura
 * restringida.
 *
 * @role rv_reader
 *
 * @details La consulta identifica al funcionario, obtiene incidencias de su
 * competencia y calcula su estado vigente.
 *
 * @security La función conserva su firma y SECURITY DEFINER. Al ejecutarse
 * utiliza los privilegios de rv_reader, que no es dueño de las tablas
 * protegidas y carece de BYPASSRLS. El cambio de propiedad no entrega al
 * invocador membresía en el rol lector.
 *
 * @see fn_consultar_incidencias
 */
ALTER FUNCTION rutasvzla.fn_consultar_incidencias() OWNER TO rv_reader;

/**
 * @brief Transfiere fn_detalle_incidencias_gestion al propietario de lectura
 * restringida.
 *
 * @role rv_reader
 *
 * @details La consulta utiliza fn_consultar_incidencias() y reúne el detalle
 * de prórrogas y objetivos de los reportes visibles.
 *
 * @security La función conserva su firma y SECURITY DEFINER. Al ejecutarse
 * utiliza los privilegios de rv_reader, que no es dueño de las tablas
 * protegidas y carece de BYPASSRLS. El cambio de propiedad no entrega al
 * invocador membresía en el rol lector.
 *
 * @see fn_detalle_incidencias_gestion
 */
ALTER FUNCTION rutasvzla.fn_detalle_incidencias_gestion() OWNER TO rv_reader;

/**
 * @brief Transfiere fn_reporte_conservacion al propietario de lectura
 * restringida.
 *
 * @role rv_reader
 *
 * @details RP-1 agrega estados de hitos e incidencias según el territorio
 * autorizado. Las lecturas directas de competencia e incidencia quedan
 * sujetas a RLS.
 *
 * @security La función conserva su firma y SECURITY DEFINER. Al ejecutarse
 * utiliza los privilegios de rv_reader, que no es dueño de las tablas
 * protegidas y carece de BYPASSRLS. El cambio de propiedad no entrega al
 * invocador membresía en el rol lector.
 *
 * @see fn_reporte_conservacion
 */
ALTER FUNCTION rutasvzla.fn_reporte_conservacion(varchar,varchar) OWNER TO rv_reader;

/**
 * @brief Transfiere fn_consultar_territorio_conservacion al propietario de
 * lectura restringida.
 *
 * @role rv_reader
 *
 * @details El catálogo de filtros de RP-1 consulta los municipios asociados
 * al ente actual. La lectura de competencia queda sujeta a su política.
 *
 * @security La función conserva su firma y SECURITY DEFINER. Al ejecutarse
 * utiliza los privilegios de rv_reader, que no es dueño de las tablas
 * protegidas y carece de BYPASSRLS. El cambio de propiedad no entrega al
 * invocador membresía en el rol lector.
 *
 * @see fn_consultar_territorio_conservacion
 */
ALTER FUNCTION rutasvzla.fn_consultar_territorio_conservacion() OWNER TO rv_reader;

/**
 * @brief Restablece rv_owner para continuar la construcción.
 *
 * @pre La construcción permanece dentro de la transacción y el usuario de
 * sesión puede asumir rv_owner.
 *
 * @details SET LOCAL ROLE limita el cambio al contexto transaccional. Permite
 * efectuar la revocación final con la autoridad del propietario del esquema.
 */
SET LOCAL ROLE rv_owner;

/**
 * @brief Retira la concesión temporal de creación del rol lector.
 *
 * @role rv_reader
 *
 * @privilege CREATE
 *
 * @post Se retira el permiso CREATE concedido anteriormente en este archivo,
 * sin retirar USAGE ni los permisos internos de lectura y ejecución.
 *
 * @security Se conserva la propiedad de las cuatro funciones transferidas.
 * Esta revocación no elimina privilegios independientes que pudieran existir
 * fuera de la construcción; el aislamiento requiere mantener las membresías y
 * concesiones previstas.
 */
REVOKE CREATE ON SCHEMA rutasvzla FROM rv_reader;