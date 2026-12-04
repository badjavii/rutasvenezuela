-- HU-32. La consulta requiere el rol y una cuenta de visitante.
GRANT EXECUTE ON FUNCTION rutasvzla.fn_experiencias_vigentes(varchar,varchar,varchar) TO rol_visitante;
GRANT EXECUTE ON FUNCTION rutasvzla.fn_rutas_para_promociones() TO rol_visitante;

GRANT EXECUTE ON FUNCTION rutasvzla.fn_opciones_experiencia(), rutasvzla.fn_mis_experiencias()
    TO rol_comercio, rol_guia;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_registrar_experiencia(varchar,date,date,text,numeric,integer,numeric,varchar,varchar,jsonb,jsonb,jsonb,jsonb)
    TO rol_comercio, rol_guia;

GRANT EXECUTE ON PROCEDURE rutasvzla.sp_modificar_experiencia(varchar,date,varchar,date,date,text,numeric,integer,numeric,varchar),
    rutasvzla.sp_eliminar_experiencia(varchar,date) TO rol_comercio, rol_guia;
