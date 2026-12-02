-- La identidad genérica permanece interna; no se concede a PUBLIC.
-- La resolución administrativa puede invocarse desde su propio rol.
REVOKE ALL ON FUNCTION fn_cuenta_actual() FROM PUBLIC;
REVOKE ALL ON FUNCTION fn_administrador_actual() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_administrador_actual() TO rol_administrador;
