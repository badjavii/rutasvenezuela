-- V08. El visitante solo opera mediante rutinas que resuelven su propia identidad.
GRANT EXECUTE ON FUNCTION rutasvzla.fn_mis_credenciales(), rutasvzla.fn_opciones_credencial() TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_adquirir_credencial(timestamp,numeric,integer,jsonb,integer,jsonb) TO rol_visitante;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_cancelar_credencial(varchar) TO rol_visitante;

GRANT EXECUTE ON FUNCTION rutasvzla.fn_validar_credencial(varchar) TO rol_comercio, rol_guia;
GRANT EXECUTE ON PROCEDURE rutasvzla.sp_canjear_credencial(varchar) TO rol_comercio, rol_guia;
