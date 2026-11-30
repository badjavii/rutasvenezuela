<!-- BRANCH_TRACE_README -->
<div align="center">

<img src="assets/rutasvenezuela-logo.svg" alt="RutasVenezuela" width="620">

*RutasVenezuela: trazabilidad del workflow de la rama*

Documento de seguimiento exclusivo de esta rama. El README institucional se conserva en `develop` y `main`.

</div>

## Identificación de la rama

| Campo | Valor |
|---|---|
| Rama | `javier(feat/database)-territory-tables` |
| Responsable | Javier Otero |
| Tipo de cambio | `feat` |
| Capa | `database` |
| Fecha de creación | 2026-11-24 |
| Rama de origen | `develop` |
| Destino de integración | `develop` |
| Pull request | [PR #9](https://github.com/badjavii/rutasvenezuela/pull/9) |
| Estado | Integrado en `develop` |
| Merge (UTC) | 2026-11-28 |

## Propósito y alcance

Catálogo territorial

## Cambios realizados

Tablas estado, municipio y parroquia; claves naturales y acciones referenciales.

## Verificación

RED `ef17348` y GREEN `fff4984` en PostgreSQL 17. [Pruebas SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/45542953133).

## Integración y referencias

[Constitución SDD](specs/constitution.md) · [Git workflow](docs/development/git-workflow.md)

El trabajo se integró mediante el PR indicado. Este README registra la trazabilidad histórica y no debe fusionarse con el README institucional.
