# RLS selectivo

Alcance: HU-20/36/37, RP-1. Las cuatro consultas acordadas deben pertenecer a rv_reader (NOLOGIN, NOBYPASSRLS), no a rv_owner. Políticas SELECT en incidencia y competencia, con identidad transaccional y competencia. Mantener las escrituras y reglas bajo rv_owner; no FORCE RLS. No conceder tablas a actores ni membresía de rv_reader a cuentas técnicas. Verificar dos cuentas del mismo rol con territorios distintos, contexto ausente, permisos efectivos y regresión de escrituras. Los objetivos de evaluación de recorridos quedan fuera de este cambio hasta coordinar con Sebastián.

Pruebas: database/tests/rls-selectivo.sql. Primero agregar el contrato RED; después implementar. No se declara ejecución exitosa hasta obtener CI.

## Implementación

`fn_rls_institucion` y `fn_rls_incidencia` son auxiliares de rv_owner con search_path fijo; consultan asociaciones y competencia sin exponer cuenta ni generar recursión. Las políticas se aplican únicamente al lector interno; las cuatro consultas conservan sus predicados explícitos y sus permisos por firma. La autoridad de escritura y los triggers permanecen en rv_owner. `rv_reader` recibe SELECT sobre las relaciones y columnas necesarias, sin CREATE permanente ni permisos de modificación. La política de incidencia conserva la semántica de al menos un municipio competente. RLS no protege contra SQL arbitrario en una conexión técnica comprometida: app.id_cuenta es contexto confiado del servidor. Pendiente verificar RED/GREEN y aceptación, no se ha desplegado.
