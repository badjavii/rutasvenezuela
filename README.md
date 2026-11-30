<!-- BRANCH_TRACE_README -->
<div align="center">

<img src="assets/rutasvenezuela-logo.svg" alt="RutasVenezuela" width="620">

*RutasVenezuela: trazabilidad del workflow de la rama*

Documento de seguimiento exclusivo de esta rama. El README institucional se conserva en `develop` y `main`.

</div>

## Identificación de la rama

| Campo | Valor |
|---|---|
| Rama | `sebastian(docs/database)-ratify-types-and-fk-actions` |
| Responsable | Sebastián Armas |
| Tipo de cambio | `docs` |
| Capa | `database` |
| Fecha de creación | 2026-11-27 |
| Rama de origen | `develop` |
| Destino de integración | `develop` |
| Pull request | [PR #12](https://github.com/badjavii/rutasvenezuela/pull/12) |
| Estado | Integrado en `develop` |
| Merge (UTC) | 2026-11-28 |

## Propósito y alcance

Tipos SQL y acciones referenciales

## Cambios realizados

Ratificar tipos comunes, ON UPDATE CASCADE, ON DELETE RESTRICT por defecto y CASCADE cuando el criterio lo exige.

## Verificación

[CI documental](https://github.com/badjavii/rutasvenezuela/actions/runs/46095753995) y [SQL](https://github.com/badjavii/rutasvenezuela/actions/runs/46095754004).

## Integración y referencias

[Constitución SDD](specs/constitution.md) · [Git workflow](docs/development/git-workflow.md)

El trabajo se integró mediante el PR indicado. Este README registra la trazabilidad histórica y no debe fusionarse con el README institucional.
