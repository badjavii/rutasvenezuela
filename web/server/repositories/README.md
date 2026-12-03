# Repositorios administrativos

Los repositorios internos invocan exclusivamente las 21 rutinas SQL de territorio, eventos e instituciones. Todos usan `withActor`, parámetros enlazados y el rol de una sesión suministrada por la capa de aplicación después de verificar su autenticidad. No son server actions ni rutas públicas. La autenticación, validación de entradas de formulario y traducción segura de errores se integrarán al terminar el login de Valeria. No simular un administrador para activar vistas reales.

| Módulo | Operaciones | Vista |
|---|---:|---|
| territory.ts | 12 | V13 |
| events.ts | 4 | V14 (eventos de hitos) |
| institutions.ts | 5 | V18 (instituciones) |

Reutilizar AppShell, PageHeader, DataTable, Drawer, ConfirmDelete, TerritorySelects, FormFeedback y el sistema visual de Sebastián. Los listados SQL existentes no tienen todavía contratos de paginación/filtrado; no declarar completada la integración UI. Pruebas unitarias con withActor simulado; los permisos y reglas se verifican además con las pruebas SQL reales.
