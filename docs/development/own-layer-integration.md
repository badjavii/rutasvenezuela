# Integración funcional de territorio y patrimonio (Javier)

Estado: implementación en PR #57; datos persistentes de demostración en PR #56. No es todavía aceptación integral ni habilitación de producción.

## Frontera de sesión

```mermaid
flowchart TD
    A[Navegador] --> B[Server Component o Server Action]
    B --> C[getVerifiedSession]
    C -->|Ausente o inválida| D[Denegar antes de consultar]
    C -->|Sesión verificada| E[Repositorio]
    E --> F[withActor]
    F --> G[PostgreSQL: función o procedimiento]
    G --> H[Resultado autorizado]
```

El proveedor `web/server/db/verified-session.ts` debe retornar `Session | null` por solicitud, después de verificar firma, expiración de 30 minutos, revocación por dispositivo y asociación actual. Actualmente devuelve null de forma deliberada. Valeria y Sebastián deben conectar su autenticación, sin modificar el contrato de las acciones ni aceptar accountId/role de FormData. Los repositorios validan en el gestor la pertenencia o competencia. No hay acceso directo a tablas desde las acciones. No se inventa un token, usuario ni login para superar esta dependencia. Los secretos no vuelven en FormState.

## Rutas y contratos

| Vista | Ruta real | Operación |
| --- | --- | --- |
| V03 | /hitos/[estado]/[municipio]/[parroquia]/[hito] | Ficha protegida |
| V04 | /rutas/[estado]/[municipio]/[nombre]/seguridad | VA-4; componente RouteSafetyServer para integración con el detalle de Sebastián |
| V05 | /realidad-aumentada | Búsqueda por posición confirmada, visor limitado |
| V06 | /mis-recorridos/evaluar | Objetivos y publicación |
| V09 | /incidencias/nueva | Reporte de visitante, guía o funcionario |
| V12 | /incidencias | Gestión competente |
| V13 | /admin/territorio | CRUD jerárquico |
| V14 | /admin/hitos | Hitos, categorías y eventos |
| V15 | /admin/realidad-aumentada | Anclajes y recursos |
| V18 | /admin/actores/instituciones | Instituciones y competencias |
| V19 | /reportes/conservacion-e-incidencias | RP-1 |

La ruta padre de V04 y las otras pestañas de V06/V18 corresponden a los compañeros. No se modifica su implementación. Los nombres de las rutas nuevas se derivan del menú existente; /hitos y /realidad-aumentada son convenciones de enlace propuestas para las vistas propias. Validar enlaces en el ensayo de defensa.

## Datos de demostración

El PR #56 incorpora instituciones, incidencias y evaluaciones tras el territorio y los hitos. Los fixtures DEMO-J-V, DEMO-J-F y DEMO-J Ruta patrimonial están aislados en demo-dependencias-javier.sql; son apoyos para nuestras pruebas, no entregables de otras capacidades. Los hashes se generan con contraseñas aleatorias no registradas; no permiten login con una contraseña publicada. La provisión de credenciales de defensa se acordará con el responsable de autenticación. No ejecutar build.sql sobre base compartida sin autorización: reconstruye el esquema. load_demo_data=false omite la carga.

## Límites y verificación

- RED de acciones: Web 47469980589. GREEN de acciones: Web 47470346679. SQL RED 47470632924 por rutina ausente y GREEN 47470691819.
- Las nuevas consultas devuelven claves públicas para reportar, reportes competentes sin identidad del generador y municipios propios del ente. No se añaden tablas ni reglas del modelo.
- Se conservan todos los horarios al editar hitos mediante un intervalo por línea (día | hora de apertura | hora de cierre). El gestor valida el conjunto. No confundir con el formulario de muestra de un intervalo.
- Los listados se filtran y paginan en memoria del servidor sobre datos ya autorizados. Optimizar consultas agregadas/paginación SQL; actualmente hay llamadas sucesivas para opciones y detalles.
- Faltan verificación de tokens, revocación, pools separados, RLS selectivo y auditoría. V05 requiere ratificar la referencia vertical y no implementa tracking espacial ni carga de formatos arbitrarios.
- Pruebas unitarias usan mocks exclusivamente en archivos test; la suite SQL usa roles reales en entorno desechable. No se ha probado aún un usuario autenticado en navegador ni la persistencia de operaciones desde interfaz.
