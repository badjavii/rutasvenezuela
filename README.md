<!-- BRANCH_TRACE_README -->
<div align="center">

<img src="assets/rutasvenezuela-logo.svg" alt="RutasVenezuela" width="620">

*RutasVenezuela: trazabilidad del workflow de la rama*

Documento de seguimiento exclusivo de esta rama. El README institucional se conserva en `develop` y `main`.

</div>

## Identificación de la rama

| Campo | Valor |
|---|---|
| Rama | `sebastian(feat/database)-vias-y-tramos-tablas` |
| Responsable | Sebastián Armas |
| Tipo de cambio | `feat` |
| Capa | `database` |
| Fecha de creación | 2026-11-28 |
| Rama de origen | `develop` |
| Destino de integración | `develop` |
| Pull request | [PR #14](https://github.com/badjavii/rutasvenezuela/pull/14) |
| Estado | Integrado en `develop` |
| Merge (UTC) | 2026-11-28 |

## Propósito y alcance

Estructuras de vías y tramos

## Cambios realizados

Tablas via, via_modo, tramo y conecta; claves y RR-102/103.

## Verificación

RED `3e4ea47`, GREEN `be59af0` locales (PostgreSQL 18, según PR). [CI SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/46111997690).

## Integración y referencias

[Constitución SDD](specs/constitution.md) · [Git workflow](docs/development/git-workflow.md)

El trabajo se integró mediante el PR indicado. Este README registra la trazabilidad histórica y no debe fusionarse con el README institucional.
