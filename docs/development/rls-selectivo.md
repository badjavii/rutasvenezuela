# RLS selectivo

Alcance: HU-20/36/37, RP-1. Las cuatro consultas acordadas deben pertenecer a rv_reader (NOLOGIN, NOBYPASSRLS), no a rv_owner. Políticas SELECT en incidencia y competencia, con identidad transaccional y competencia. Mantener las escrituras y reglas bajo rv_owner; no FORCE RLS. No conceder tablas a actores ni membresía de rv_reader a cuentas técnicas. Verificar dos cuentas del mismo rol con territorios distintos, contexto ausente, permisos efectivos y regresión de escrituras. Los objetivos de evaluación de recorridos quedan fuera de este cambio hasta coordinar con Sebastián.

Pruebas: database/tests/rls-selectivo.sql. Primero agregar el contrato RED; después implementar. No se declara ejecución exitosa hasta obtener CI.
