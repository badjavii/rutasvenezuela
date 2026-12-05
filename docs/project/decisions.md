# Decisiones técnicas del proyecto

Este registro recoge decisiones vigentes y asuntos abiertos. No sustituye al [informe original](../../references/first-delivery.md).

| Decisión | Estado | Alcance |
|---|---|---|
| PostgreSQL como SGBDR | Confirmado | OLTP, integridad, transacciones, restricciones y rutinas |
| Supabase | Confirmado | Alojamiento del gestor |
| Arquitectura web de tres capas | Confirmado | Presentación → aplicación → base de datos |
| Next.js | Adoptado (24/11/2026) | Capa de presentación y capa de aplicación |
| Supabase solo como PostgreSQL | Adoptado (24/11/2026) | Sin Supabase Auth ni API automática; RLS selectivo para consultas aprobado el 30/11/2026 |
| Autorización con roles de PostgreSQL | Adoptado (24/11/2026) | Un rol por actor, `GRANT`/`REVOKE` y `SET LOCAL ROLE` |
| Contrato transversal de seguridad | Adoptado por el equipo; PR #7 integrado | [Identidad, propiedad, competencia y sesiones](../development/security.md); mecanismos confirmados por correo el 30/11/2026; RLS selectivo aprobado |
| RLS para consultas | Aprobado por correo de la profesora (30/11/2026); implementación pendiente | Políticas SELECT selectivas, sin acceso directo de actores; escrituras autorizadas por rutinas |
| pg_cron | Aprobado por correo de la profesora (30/11/2026); implementación pendiente | RR-91: función PL/pgSQL y ejecución periódica dentro del gestor; verificar extensión y permisos antes de habilitar |
| Infraestructura de autenticación | Integrada (PR #10) | `rol_autenticacion`, membresías y `pgcrypto` en `extensions` |
| Tipos SQL y acciones referenciales | Vigentes (PR #12) | [Convenciones de base de datos](../development/database-conventions.md) |
| Legibilidad TypeScript | Integrada (PR #8) | [Guía de estilo](../development/typescript-style-guide.md) |
| Esquema `rutasvzla` y nombres snake_case | Adoptado (24/11/2026) | [Convenciones de base de datos](../development/database-conventions.md) |
| Modelo relacional de primera entrega | Aceptado, sin cambios solicitados | Fuente de verdad de relaciones, claves y RR |
| Branching: develop → main | Adoptado en documentación | `develop` integra; `main` publica tags |

Las decisiones pendientes no deben introducir dependencias irreversibles en las especificaciones del dominio. Los cambios deberán justificarse y quedar documentados en su PR.

## Acuerdos de autenticación del 02/12/2026

| Decisión | Estado | Alcance |
|---|---|---|
| Rol derivado de CUENTA y asociaciones | Acordado | Identificador y contraseña; nunca selección manual de privilegios |
| Identificador inequívoco | Pendiente de resolución | Colisiones entre actores y representación de RTN/licencia; conservar modelo aprobado |
| Duración de sesión | Acordado | 30 minutos; nueva autenticación al vencer |
| Logout por sesión/dispositivo | Acordado | Revocar solo la sesión actual, no todas las cuentas/sesiones; almacenamiento de revocación pendiente |

Ver [contrato de seguridad](../development/security.md).
