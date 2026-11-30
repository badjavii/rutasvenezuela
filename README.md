<!-- BRANCH_TRACE_README -->
<div align="center">

<img src="assets/rutasvenezuela-logo.svg" alt="RutasVenezuela" width="620">

*RutasVenezuela: trazabilidad del workflow de la rama*

Documento de seguimiento exclusivo de esta rama. El README institucional se conserva en `develop` y `main`.

</div>

## Identificación de la rama

| Campo | Valor |
|---|---|
| Rama | `javier(feat/database)-remaining-relational-structures` |
| Responsable | Javier Otero |
| Tipo de cambio | `feat` |
| Capa | `database` |
| Fecha de creación | 2026-11-30 |
| Rama de origen | `develop` |
| Destino de integración | `develop` |
| Pull request | [PR #23](https://github.com/badjavii/rutasvenezuela/pull/23) |
| Estado | Integrado en `develop` |

## Propósito y alcance

Completar 18 relaciones restantes del módulo y verificar el contrato físico de sus 30 tablas.

## Cambios realizados

18 tablas adicionales, 21 FK disponibles, restricciones y triggers diferidos; auditoría de las 30 tablas y 33 FK. Regresiones de RR-85, RR-87/88 y RR-96–100. Pendientes: cuatro FK y reglas dependientes de actores, RR-91, concurrencia, ratificación del identificador de recurso, rutinas y permisos.

## Verificación

[CI SQL aprobado](https://github.com/badjavii/rutasvenezuela/actions/runs/46455734420) y [CI documental aprobado](https://github.com/badjavii/rutasvenezuela/actions/runs/46455734428). RED de regresión `b01955e`; GREEN `26f2eab`.

## Integración y referencias

[Constitución SDD](specs/constitution.md) · [Git workflow](docs/development/git-workflow.md)

El trabajo se integró mediante el PR indicado. Este README registra la trazabilidad histórica y no debe fusionarse con el README institucional.
