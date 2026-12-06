-- ============================================================
/**
 * @file database/04_seguridad/rls-selectivo.sql
 * @brief Configura el aislamiento de lectura de incidencias y RP-1.
 * @spec SDD-SEG
 * @role rv_owner, rv_reader
 * @policy competencia_lectura, incidencia_lectura
 * @details Separa el propietario de tablas del propietario de funciones de lectura.
 * @security Los actores invocan las rutinas concedidas por firma; el rol interno
 * de lectura carece de LOGIN y BYPASSRLS. El dueño de tablas no está sujeto a FORCE RLS.
 */
-- ============================================================

-- RLS selectivo para lecturas de gestión de incidencias y RP-1.
-- Se ejecuta como rv_owner; no se fuerza RLS al dueño de tablas.
/**
 * @brief Resuelve los objetos de seguridad en rutasvzla y pg_catalog.
 * @pre Se ejecuta como rv_owner dentro de la construcción autorizada.
 */
SET search_path TO rutasvzla, pg_catalog;

-- Resolver la institución por las asociaciones de cuenta, sin exponerlas a rv_reader.
/**
 * @brief Determina si la cuenta actual representa al ente indicado o a un funcionario
 * adscrito.
 * @spec SDD-SEG
 * @param p_rif RIF de la institución que se comprueba.
 * @return boolean. Verdadero cuando la cuenta pertenece al ente o a un funcionario de ese
 * ente.
 * @security SECURITY DEFINER permite consultar las relaciones de identidad sin conceder su
 * lectura a rv_reader. fn_cuenta_actual obtiene la identidad transaccional; search_path
 * queda fijado.
 * @see fn_cuenta_actual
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

-- El dueño consulta competencia sin recursión en las políticas.
/**
 * @brief Determina si la incidencia afecta un municipio de competencia de la institución de
 * la cuenta actual.
 * @spec SDD-SEG
 * @param p_reporte Número de reporte de la incidencia.
 * @return boolean. Verdadero cuando existe una coincidencia territorial autorizada.
 * @details Relaciona competencia con fn_territorio_incidencia y comprueba la institución
 * mediante fn_rls_institucion.
 * @security La función del propietario consulta competencia sin recursión de la política; no
 * concede acceso directo al actor.
 * @see fn_rls_institucion
 * @see fn_territorio_incidencia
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
 * @brief Activa RLS en competencia.
 * @policy competencia_lectura
 * @security ENABLE RLS no equivale a FORCE RLS: el propietario de tabla conserva su
 * excepción ordinaria.
 */
ALTER TABLE competencia ENABLE ROW LEVEL SECURITY;
/**
 * @brief Activa RLS en incidencia.
 * @policy incidencia_lectura
 * @security La lectura bajo rv_reader queda sujeta a las políticas aplicables; las
 * escrituras conservan sus comprobaciones en las rutinas.
 */
ALTER TABLE incidencia ENABLE ROW LEVEL SECURITY;
/**
 * @brief Limita la lectura de competencias a las instituciones representadas por la cuenta
 * actual.
 * @policy competencia_lectura
 * @role rv_reader
 * @privilege SELECT
 * @details USING evalúa fn_rls_institucion para cada fila candidata.
 * @security La política no concede SELECT por sí sola y no se aplica a escrituras.
 * @see fn_rls_institucion
 */
CREATE POLICY competencia_lectura ON competencia FOR SELECT TO rv_reader
    USING (fn_rls_institucion(rif_institucional));
/**
 * @brief Restringe las incidencias visibles según la competencia territorial de la
 * institución.
 * @policy incidencia_lectura
 * @role rv_reader
 * @privilege SELECT
 * @details USING evalúa fn_rls_incidencia sobre el número de reporte.
 * @security rv_reader no tiene LOGIN ni BYPASSRLS; no se concede a las cuentas técnicas como
 * membresía.
 * @see fn_rls_incidencia
 */
CREATE POLICY incidencia_lectura ON incidencia FOR SELECT TO rv_reader
    USING (fn_rls_incidencia(numero_reporte));

/**
 * @brief Permite resolver objetos del esquema a rv_reader.
 * @role rv_reader
 * @privilege USAGE
 * @security No implica SELECT, EXECUTE ni CREATE sobre los objetos.
 */
GRANT USAGE ON SCHEMA rutasvzla TO rv_reader;
/**
 * @brief Concede la lectura de las relaciones necesarias para localizar incidencias y
 * afectados.
 * @role rv_reader
 * @privilege SELECT
 * @security RLS filtra competencia e incidencia; afecta_hito y afecta_tramo tienen este
 * permiso interno de lectura sin una política propia en este archivo.
 */
GRANT SELECT ON competencia, incidencia, afecta_hito, afecta_tramo TO rv_reader;
/**
 * @brief Limita la lectura de prórrogas a los campos que determinan vigencia.
 * @role rv_reader
 * @privilege SELECT por columna
 * @security No concede lectura de las restantes columnas de prorroga.
 */
GRANT SELECT (numero_reporte,nueva_fecha) ON prorroga TO rv_reader;
/**
 * @brief Permite identificar la adscripción institucional del funcionario.
 * @role rv_reader
 * @privilege SELECT por columna
 * @security Se limita a cédula y RIF institucional.
 */
GRANT SELECT (cedula_funcionario,rif_institucional) ON pertenece_a TO rv_reader;
/**
 * @brief Permite agregar los estados operativos de hitos por territorio en RP-1.
 * @role rv_reader
 * @privilege SELECT por columna
 * @security No concede lectura de la ficha patrimonial completa.
 */
GRANT SELECT (nombre_estado,nombre_municipio,estado_operativo) ON hito TO rv_reader;
/**
 * @brief Habilita únicamente las funciones auxiliares enumeradas para las consultas
 * internas.
 * @role rv_reader
 * @privilege EXECUTE
 * @security La concesión no se extiende al conjunto completo de rutinas del esquema.
 */
GRANT EXECUTE ON FUNCTION fn_rls_institucion(varchar), fn_rls_incidencia(integer),
    fn_funcionario_actual(), fn_ente_actual(), fn_territorio_incidencia(integer),
    fn_estado_incidencia_vigente(integer,varchar,date) TO rv_reader;
-- CREATE es temporal y necesario para el cambio de propietario.
/**
 * @brief Habilita temporalmente CREATE para transferir propiedad de funciones.
 * @role rv_reader
 * @privilege CREATE
 * @warning No debe conservarse al terminar la configuración; se revoca en este mismo
 * archivo.
 */
GRANT CREATE ON SCHEMA rutasvzla TO rv_reader;

-- El constructor tiene membresía de ambos roles; el lector nunca se concede a app_rv.
/**
 * @brief Restablece el rol de construcción con membresías suficientes para cambiar
 * propietarios.
 * @pre El usuario de construcción puede asumir los roles requeridos.
 */
RESET ROLE;
/**
 * @brief Transfiere la consulta de incidencias al propietario de lectura restringida.
 * @role rv_reader
 * @security SECURITY DEFINER pasa a ejecutar bajo rv_reader y las políticas RLS aplicables.
 */
ALTER FUNCTION rutasvzla.fn_consultar_incidencias() OWNER TO rv_reader;
/**
 * @brief Transfiere la consulta de detalle de gestión al propietario de lectura restringida.
 * @role rv_reader
 * @security Las lecturas de incidencia y competencia respetan las políticas del rol.
 */
ALTER FUNCTION rutasvzla.fn_detalle_incidencias_gestion() OWNER TO rv_reader;
/**
 * @brief Transfiere el reporte RP-1 al propietario de lectura restringida.
 * @role rv_reader
 * @security Las agregaciones deben leer las filas permitidas por RLS; no se modifica la
 * firma.
 */
ALTER FUNCTION rutasvzla.fn_reporte_conservacion(varchar,varchar) OWNER TO rv_reader;
/**
 * @brief Transfiere el catálogo territorial de RP-1 al propietario de lectura restringida.
 * @role rv_reader
 * @security Restringe la lectura de competencia mediante su política.
 */
ALTER FUNCTION rutasvzla.fn_consultar_territorio_conservacion() OWNER TO rv_reader;
/**
 * @brief Recupera el rol propietario para continuar la fase de construcción.
 */
SET LOCAL ROLE rv_owner;
/**
 * @brief Retira el permiso temporal de creación del rol lector.
 * @role rv_reader
 * @privilege CREATE
 * @post Finaliza la configuración sin esta concesión de CREATE a rv_reader.
 */
REVOKE CREATE ON SCHEMA rutasvzla FROM rv_reader;
