<!-- BRANCH_TRACE_README -->
<div align="center">

<img src="assets/rutasvenezuela-logo.svg" alt="RutasVenezuela" width="620">

*RutasVenezuela: trazabilidad del workflow de la rama*

Documento de seguimiento exclusivo de esta rama. El README institucional se conserva en `develop` y `main`.

</div>

## Identificación de la rama

| Campo | Valor |
|---|---|
| Rama | `sebastian(fix/database)-auth-role-and-extensions` |
| Responsable | Sebastián Armas |
| Tipo de cambio | `fix` |
| Capa | `database` |
| Fecha de creación | 2026-11-26 |
| Rama de origen | `develop` |
| Destino de integración | `develop` |
| Pull request | [PR #10](https://github.com/badjavii/rutasvenezuela/pull/10) |
| Estado | Integrado en `develop` |
| Merge (UTC) | 2026-11-28 |

## Propósito y alcance

Infraestructura de autenticación

## Cambios realizados

Rol técnico rol_autenticacion, pgcrypto en extensions, membresías explícitas de app_rv y pruebas de privilegios.

## Verificación

Pruebas de infraestructura, no inicio de sesión completo. [CI SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/45865672330).

## Integración y referencias

[Constitución SDD](specs/constitution.md) · [Git workflow](docs/development/git-workflow.md)

El trabajo se integró mediante el PR indicado. Este README registra la trazabilidad histórica y no debe fusionarse con el README institucional.
