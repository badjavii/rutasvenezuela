-- RLS selectivo para lecturas de gestión de incidencias y RP-1.
-- Se ejecuta como rv_owner; no se fuerza RLS al dueño de tablas.
SET search_path TO rutasvzla, pg_catalog;

-- Resolver la institución por las asociaciones de cuenta, sin exponerlas a rv_reader.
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
CREATE FUNCTION fn_rls_incidencia(p_reporte integer) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = rutasvzla, pg_temp AS $$
BEGIN
    RETURN EXISTS (SELECT 1 FROM competencia c
                   JOIN fn_territorio_incidencia(p_reporte) t USING(nombre_estado,nombre_municipio)
                   WHERE fn_rls_institucion(c.rif_institucional));
END;
$$;

ALTER TABLE competencia ENABLE ROW LEVEL SECURITY;
ALTER TABLE incidencia ENABLE ROW LEVEL SECURITY;
CREATE POLICY competencia_lectura ON competencia FOR SELECT TO rv_reader
    USING (fn_rls_institucion(rif_institucional));
CREATE POLICY incidencia_lectura ON incidencia FOR SELECT TO rv_reader
    USING (fn_rls_incidencia(numero_reporte));

GRANT USAGE ON SCHEMA rutasvzla TO rv_reader;
GRANT SELECT ON competencia, incidencia, afecta_hito, afecta_tramo TO rv_reader;
GRANT SELECT (numero_reporte,nueva_fecha) ON prorroga TO rv_reader;
GRANT SELECT (cedula_funcionario,rif_institucional) ON pertenece_a TO rv_reader;
GRANT SELECT (nombre_estado,nombre_municipio,estado_operativo) ON hito TO rv_reader;
GRANT EXECUTE ON FUNCTION fn_rls_institucion(varchar), fn_rls_incidencia(integer),
    fn_funcionario_actual(), fn_ente_actual(), fn_territorio_incidencia(integer),
    fn_estado_incidencia_vigente(integer,varchar,date) TO rv_reader;
-- CREATE es temporal y necesario para el cambio de propietario.
GRANT CREATE ON SCHEMA rutasvzla TO rv_reader;

-- El constructor tiene membresía de ambos roles; el lector nunca se concede a app_rv.
RESET ROLE;
ALTER FUNCTION rutasvzla.fn_consultar_incidencias() OWNER TO rv_reader;
ALTER FUNCTION rutasvzla.fn_detalle_incidencias_gestion() OWNER TO rv_reader;
ALTER FUNCTION rutasvzla.fn_reporte_conservacion(varchar,varchar) OWNER TO rv_reader;
ALTER FUNCTION rutasvzla.fn_consultar_territorio_conservacion() OWNER TO rv_reader;
SET LOCAL ROLE rv_owner;
REVOKE CREATE ON SCHEMA rutasvzla FROM rv_reader;
