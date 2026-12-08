# Tareas: evaluaciones consulta

HU-06 se verificó en PostgreSQL y en Chrome en el entorno local.

## T-01. Capa de datos

- [x] Consultar las evaluaciones mediante `evalua_ruta`, `evaluacion_experiencia`, `respaldada_por`, `realiza` y `visitante`. El catálogo de V04 determina las rutas disponibles.
- [x] Comprobar que la prueba falla antes de crear la función y pasa tras implementarla.
- [x] Otorgar a `rol_visitante` la ejecución de `fn_valoraciones_ruta(varchar,varchar,varchar)`.
- [x] Cargar dos recorridos del mismo visitante y la evaluación de un hito en una transacción desechable con `database/tests/fixtures/valoraciones-ruta-prueba.sql`.

## T-02. Capa de aplicación

- [x] Consultar desde el componente de servidor con la sesión verificada y `withActor`.
- [x] Probar el rechazo de un rol sin permiso y de una cuenta de comercio bajo el rol de visitante.

## T-03. Capa de presentación

- [x] Conectar la pestaña Valoraciones del detalle de ruta y mostrar los estados con opiniones, sin opiniones y sin coincidencias en la búsqueda.

## T-04. Integración y regresión

- [x] Verificar HU-06.1–4, dos municipios con rutas homónimas y la exclusión de reseñas de hitos y de rutas privadas ajenas.
- [x] Comprobar en Chrome el acceso desde V01, búsqueda, orden y paginación con once reseñas. Ejecutar la suite SQL, las pruebas unitarias web, ESLint y la compilación.
