# Estado de especificaciones

Estado: implementación de la capa de datos en curso, con estructuras y reglas parciales verificadas mediante pruebas SQL.

Se conserva el modelo relacional aceptado de la primera entrega. Arquitectura adoptada el 24/11/2026: Next.js (presentación y aplicación) y PostgreSQL en Supabase (datos), con las reglas y la autorización en el gestor. Esquema `rutasvzla`.

Siguiente paso (fase 1): cada integrante crea las tablas de sus capacidades en `database/01_tablas/` y sus claves foráneas en `database/02_claves/`, según las [convenciones](../docs/development/database-conventions.md). Antes, cada responsable revisa y aprueba sus especificaciones.

El progreso individual se registra exclusivamente en el `tasks.md` de cada capacidad.

Para V01, la identidad del guía se resuelve mediante la pareja RTN y código de licencia. La contraseña autentica la cuenta asociada a esa pareja.

## Iteración territorial

PR #9: las pruebas estructurales de estado, municipio y parroquia verificaron RED (`ef17348`) y GREEN (`fff4984`) en PostgreSQL 17. Los tipos y acciones referenciales quedaron vigentes en el PR #12; las rutinas, permisos, datos de prueba persistentes y aplicación siguen pendientes. No se declara completada la capacidad.

## Iteración de vías y tramos

28/11/2026: las pruebas estructurales de `via`, `via_modo`, `tramo` y `conecta` verificaron RED (`3e4ea47`) y GREEN (`be59af0`) en PostgreSQL 18. RR-29 y RR-30 verificaron RED (`6f5dfce`) y GREEN (`e95b135`) con triggers de restricción diferidos. Las rutinas, los permisos y los datos de prueba siguen pendientes. No se declara completada la capacidad.

## Iteración de paradas

28/11/2026: tablas, claves y reglas de movilidad-paradas (RR-20, RR-21, RR-31, RR-32, RR-33, RR-101, RR-104, RR-105 y vía habilitada) verificaron RED (`51374d9`) y GREEN (`6fab451`) en PostgreSQL 18. `build.sql` y `test.sql` fijan `\encoding UTF8` (`bdc0f68`): sin eso, psql en Windows con la salida redirigida guardaba mal las tildes de los `CHECK`. Pendiente: las claves foráneas hacia `ubicacion_geografica`, `horario` e `hito`, los valores de `nivel_adecuacion` y `nivel_dificultad` (el informe no los define), las rutinas y los permisos.

## Iteración de rutas

28/11/2026: tablas, claves y reglas de rutas-gestion (RR-22, RR-34, RR-35, RR-36, RR-106 a RR-111) verificaron RED (`ff6f1d5`) y GREEN (`1925caf`) en PostgreSQL 18. La secuencia de cada ruta (RR-34, RR-108, RR-109, RR-110 y RR-111) se verifica al confirmar con `fn_verificar_secuencia_ruta`. RR-111 era un `CHECK` y pasó ahí (`4d004f4`): al renombrar un municipio, la cascada cambia el municipio de la ruta y el del hito en pasos distintos, y el `CHECK` lo rechazaba a mitad. Pendiente: claves hacia `hito` y `visitante`, rutinas y permisos.

## Iteración de recorridos

28/11/2026: tablas, claves y reglas de rutas-recorridos (RR-27, RR-28, RR-44, RR-45, RR-112 a RR-115) verificaron RED (`5929e31`) y GREEN (`a83eb99`) en PostgreSQL 18. Ningún trigger de recorridos está en las tablas de rutas, y los UPDATE de `realiza`, `sobre` y `transita` (que llegan por cascada al renombrar una ruta o un hito) no se revisan: cambiar la ruta después no invalida el historial (sección 8; `56ba4a3`). Pendiente: claves hacia `visitante` y `hito`, rutinas y permisos.

## Iteración de guías

28/11/2026: tablas, claves y reglas de guias-contrataciones (RR-23 a RR-26, RR-37 a RR-43, RR-116, RR-117 y RR-118) verificaron RED (`d4d9fcc`) y GREEN (`35b8c57`) en PostgreSQL 18. RR-117 se verifica al adscribir y al quitar la zona de una ruta adscrita; RR-118, solo al contratar, para que quitar la adscripción (HU-28, criterio 3) no invalide las contrataciones ya hechas (sección 8). Pendiente: claves hacia `cuenta` y `visitante`, rutinas y permisos.

## Reglas y privilegios del actor

01/12/2026: las 35 funciones de trigger de `03_reglas` (21 de Sebastián y 14 de Javier, 6 de ellas llegadas con el PR #25) pasan a `SECURITY DEFINER` con dueño `rv_owner`. En PostgreSQL 17 y anteriores, un trigger diferido corre al confirmar con el rol activo, que puede ser el de un actor sin `SELECT` sobre las tablas; con RLS vería solo sus filas. `tests/reglas-seguridad.sql` verificó RED (`826d0d8`: `permission denied for table via` y las 29 funciones listadas) y GREEN (`2c9c4a0`); tras integrar #25, la prueba listó sus 6 funciones nuevas y pasó al corregirlas (`268c481`). La profesora aprobó el 30/11/2026 RLS selectivo para las consultas: la arquitectura y las specs lo dicen ya; su diseño sigue pendiente en el [contrato de seguridad](../docs/development/security.md).

## Claves hacia identidades

01/12/2026: con las tablas de identidad integradas en #25, `crea`, `realiza` y `contrata_visitante` → `visitante` y `cuenta_guia` → `cuenta` verificaron RED (`a1035b7`) y GREEN (`3591917`), todas con `ON DELETE RESTRICT` (eliminar visitante, criterio 2). Las pruebas usan visitantes reales con su cuenta (`database/tests/fixtures/visitantes-prueba.sql`), porque RR-61 y RR-62 se verifican al confirmar. Siguen pendientes las claves de movilidad hacia `hito`, `horario` y `ubicacion_geografica`, que ya existen.

## Claves hacia patrimonio-hitos

01/12/2026: `conforma`, `transita` y `cercana` → `hito`, `se_localiza` → `ubicacion_geografica` y `funciona` → `horario` verificaron RED (`df5a7f1`) y GREEN (`324d86c`); los 10 mutantes (quitar cada clave o invertir su `ON DELETE`) mueren. `conforma` va con `RESTRICT` (Eliminar hito, criterio 2); `transita` y `cercana` con `CASCADE`, porque el criterio 1 elimina el hito sin contar recorridos ni paradas cercanas (Javier debe confirmarlo para `transita`, que borra pasos del historial). Las pruebas usan hitos completos de `database/tests/fixtures/hitos-prueba.sql`. Renombrar un municipio con rutas se prueba en `database/tests/renombrar-municipio.sql` con datos confirmados: con filas creadas en la misma transacción, PostgreSQL revisa `fk_conforma_hito` entre los dos caminos de la cascada y la rechaza; con datos confirmados no ocurre (comprobado en PostgreSQL 18).

## Base web (fase 2b)

01/12/2026: Sebastián inicializa `web/` (Next.js 16.4.6, React 19.3, Tailwind 4.3, Node 24) con ESLint según las convenciones TypeScript, `typecheck`, Vitest y el workflow `web.yml`. `withActor` implementa `conActor` del contrato de seguridad: RED (`8ec6c47`) y GREEN (`3042436`), 9 pruebas sin base y 5 contra PostgreSQL como `app_rv` (SEC-07, SEC-09, SEC-12, SEC-13, SEC-18 y SEC-20 en la capa de aplicación); los 5 mutantes probados mueren. Sin fuentes de Google: se descargan al compilar y la defensa puede ser sin conexión. Pendiente: inicio de sesión y cookie firmada, que esperan las funciones de identidad de Valeria y los acuerdos de sesión.

01/12/2026: base de presentación sobre la rama anterior. Tokens y fuentes del prototipo (Geist desde el paquete `geist`, sin descargas), marco por rol, tabla de listados con búsqueda, orden por lista blanca y paginación por URL, editor de horario semanal y páginas de error, inexistente y sin permiso. RED (`c4c7161`) y GREEN (`a7d8431`), 40 pruebas sin base; de 25 mutantes, 3 sobrevivieron en `lib/schedule.ts` y se cubrieron en `d6c2735`. El caso UI-V01-03 pasa de «Varios roles» a «Tipo de identificador», porque el prototipo ya no tiene ese estado: con RR-61 cada identificador abre la cuenta de un solo actor.

## Aprobación de specs

27/11/2026: Sebastián aprobó sus 8 especificaciones de `mobility-routes`. Sus 33 historias pasan a `ESPECIFICADO_APROBADO` en la [matriz](../docs/requirements/traceability-detailed.csv), y cada spec registra sus decisiones de implementación en la sección 8. Javier y Valeria aprueban las suyas del mismo modo.

## Contrato transversal de seguridad

El PR #7 está integrado y el diseño queda adoptado por el equipo. El PR #10 aporta la infraestructura de autenticación y membresías. Pendientes: implementación de sesiones, funciones de identidad, rutinas de autorización y verificación integral del catálogo de seguridad. No se registra una aprobación académica de seguridad sin confirmación.

## Revisión de especificaciones de territorio y patrimonio

30/11/2026: nueve capacidades, 45 historias y 133 criterios de Javier contrastados con el informe; decisiones y asuntos abiertos en sección 8. No equivale a implementación ni aprobación académica.

## Iteración de hitos y catálogos compartidos

PR #21: ocho tablas, claves y restricciones simples; RED `36499fb` y GREEN `b9148fb`. Reglas diferidas RR-13, RR-14, RR-75, RR-77 y RR-79: RED `d366309`, GREEN `920bdf3`, en CI PostgreSQL 17. Pendientes referencias entrantes de movilidad, rutinas, autorización, concurrencia y seeds; no se declara completada la capacidad.

## Iteración de eventos culturales

PR #22: EVENTO, clave compuesta por hito, nombre y fecha; FK hacia HITO con RESTRICT y UPDATE CASCADE. RED `6844d21`, GREEN `d10fb43` en CI PostgreSQL 17. Rutinas, autorización, datos y aplicación pendientes.

## Estructuras restantes de territorio y patrimonio

PR #23: 18 tablas y 21 FK existentes; el módulo de Javier alcanza 30 tablas escritas. Se implementaron verificaciones diferidas en las cuatro capacidades, con pruebas parciales. Evidencia compartida del PR #23: RED estructural `26b5dd7` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432072128)), GREEN estructural `bc8085e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46432318768)); RED de participación `60b0fb5` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433062867)) y GREEN `f7f542e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46433348429)).

Pendientes: cuatro FK a cuenta/funcionario; RR-86, parte de RR-87/88 relativa a tipos de cuenta, RR-90 y RR-91; concurrencia, dependencias entrantes de otros módulos, ratificación de id_recurso, rutinas de negocio, permisos, datos persistentes y aplicación. No equivale a completar las nueve capacidades.

## Cierre de estructuras disponibles del módulo de Javier

Se contrastaron las 30 relaciones del capítulo 6.1 con las columnas físicas, PK exactas, nulabilidad, claves alternas y 33 FK (acciones referenciales y columnas). Quedan cuatro FK externas: cuenta_ente_publico.id_cuenta → cuenta.id_cuenta, genera.id_cuenta → cuenta.id_cuenta, verifica.cedula_funcionario y cierra.cedula_funcionario → funcionario.cedula_funcionario. No se crean sustitutos ni se omiten silenciosamente en la entrega final. Las FK entrantes de movilidad corresponden al propietario de cada tabla que referencia.


Auditoría del contrato físico completo (30 relaciones y 33 FK disponibles) y regresiones de integración: RED `b01955e` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46454917910)), que detectó RR-85 al eliminar CONECTA; GREEN `26f2eab` ([CI](https://github.com/badjavii/rutasvenezuela/actions/runs/46455184644)). La auditoría falló inicialmente por sintaxis de la prueba, corregida antes de observar RED. Los identificadores de actor de los fixtures son temporales, se revierten y se reemplazarán al integrar los actores reales.


## 30/11/2026: continuidad de identidades e incidencias

PR #24 registra aprobación académica de RLS selectivo y pg_cron; propone excepción `id_recurso` INTEGER sin IDENTITY para revisión del equipo. PR #25 adelanta 8 relaciones de Valeria, 8 FK propias y las 4 FK faltantes de Javier (37/37 en la rama); completa reglas de incidencia RR-86/87/88/90 y lógica temporal RR-91. Ver evidencias en `tasks.md` de identidades/incidencias. Pruebas independientes READ COMMITTED para RR-13, RR-16, RR-91 verificadas; regresiones ampliadas a RR-100 y RR-85, con corrección de la carrera RR-85. Las ramas aún deben integrarse mediante PR. La incorporación de CUENTA_COMERCIO y de sus triggers de RR-61, las FK propias de Sebastián, la instalación real de pg_cron, las políticas RLS, las rutinas protegidas y las pruebas restantes siguen pendientes. No se afirma despliegue ni aprobación del equipo sobre `id_recurso`.

## 01/12/2026: vistas de Sebastián con datos de ejemplo

Se construyeron las vistas V02, V04 (servicios, paradas, tiempos reales y guías), V06 (en curso con desvíos e historial), V07, V16, V17, la pestaña Guías de V18 y V21 (RP-3), cada una con su muestra en `/muestra/vNN` (solo desarrollo). Las acciones de muestra imitan las respuestas del gestor; las reales esperan `fn_cuenta_actual()` y `fn_<actor>_actual()` de Valeria. Las pestañas de otros integrantes (HU-06, HU-32, VA-4, HU-22 y las demás de V18) quedan como «Pestaña pendiente». Decisiones de presentación: las pestañas son subrutas; la paleta de los gráficos (`--color-series-*`) pasó la comprobación de daltonismo y siempre va con leyenda y tabla; el rango de RP-3 usa por defecto los últimos 90 días con la fecha de Venezuela, como dice la definición de V21. Pendiente de acuerdo del equipo: los valores de `nivel_dificultad` y `nivel_adecuacion`.

## 02/12/2026: valores de nivel

Sebastián aprobó `baja`, `media` y `alta` para `nivel_dificultad` (rutas, admite null en la ruta dinámica) y `nivel_adecuacion` (paradas), con su `CHECK` (RED `d56dfee`). Las pruebas que usaban `'alto'` pasan a `'alta'`.

## 02/12/2026: restitución de responsabilidad académica

A petición del responsable del proyecto se retira el DDL, FK y reglas de actores-identidades adelantados por Javier en PR #25. Se conserva el historial y las dependencias de Javier y Sebastián; la construcción integral debe fallar hasta integrar la implementación de Valeria. El contrato SQL de pruebas existente queda como referencia de integración, no evidencia de trabajo de Valeria. No se ejecuta DROP sobre bases desplegadas.

## Identidades de Valeria, primer bloque

La rama de identidades reúne el relevo del #33 y las asociaciones de comercios para comprobar RR-61 sobre los seis actores. Entrega las funciones internas de cuenta y administrador que consumen las rutinas del #32. El estado y las pruebas están en specs/actors-commerce/actores-identidades/tasks.md.

## 02/12/2026: seguridad y legibilidad

Ratificación de la profesora y contrato objetivo DAC/RBAC/RLS, cuentas técnicas separadas, token y auditoría. Repositorios solo invocan rutinas. Se conserva FK en segunda fase. PR #32 borrador; PR #33 e issue #34 coordinan responsabilidad de Valeria. No se afirma implementación del nuevo contrato.

PR #40 integrado: implementación propia de Valeria de 12 relaciones y auxiliares de identidad; PR #33 incorporado en su historial, no se aplica una segunda retirada. Issue #34 sigue abierto.

## 02/12/2026: rutinas de territorio y eventos

PR #32: 12 operaciones territoriales y 4 de eventos (12 procedimientos y 4 consultas), con SECURITY DEFINER, search_path fijo, privilegios por firma y verificación de la identidad administrativa. Auxiliares compartidos `fn_cuenta_actual()` y `fn_administrador_actual()` en `identidad-contexto.sql`; coordinar con Valeria para reutilizarlos sin redefinirlos. No implementan autenticación ni firma de sesión. RED `9b31d01`, GREEN `d2edbf7`; evidencia en tasks de ambas capacidades. Los PR #24–31 están integrados. Pendientes: rutinas de hitos, recursos 3D, instituciones, incidencias, evaluaciones y reportes; RLS selectivo, datos persistentes y conexión real a Supabase. Las ramas de Valeria siguen fuera de develop. No se fusiona este PR sin autorización.

Ampliación del PR #32: HU-31 (instituciones) con tres procedimientos y dos consultas, competencia y cuenta atómicas, pgcrypto bcrypt. RED `bc6dbb8`, GREEN `737613a` (ver tasks de instituciones). Total 21 operaciones públicas protegidas (15 procedimientos y 6 consultas), además de auxiliares internos. Los 68 CREATE TABLE en develop corresponden a 30 de Javier, 30 de Sebastián y 8 de Valeria. Faltan 16 tablas para el modelo de 84; cuatro de comercios existen en rama de Valeria, aún no integrada. No equivale a completar la lógica de negocio ni la seguridad transversal.

## 02/12/2026: contrato de identidad y autoría

Se retiran los auxiliares de identidad adelantados por Javier en PR #32 (fn_cuenta_actual y fn_administrador_actual), reservados a Valeria. Nuestras 21 operaciones conservan su dependencia de fn_administrador_actual() y pruebas de autorización. La evidencia GREEN anterior es histórica; el CI debe fallar mientras falte el contrato de identidad. Revisar el diseño objetivo de seguridad del PR #35 antes de integrar. No añadir implementaciones provisionales de otra capacidad.

## 02/12/2026: rutinas de vías, tramos y paradas

Rutinas de administrador de HU-15, HU-35 y HU-16 con sus privilegios (RED `483c140`, GREEN `d555e4f`). Las pruebas se ejecutan como `app_rv` con `rol_administrador`, y comprueban los privilegios efectivos de cada rutina (`d233306`). Dependen de `fn_administrador_actual()` de Valeria: el GREEN se verificó en local con una versión provisional que no entra al repositorio, y en la CI fallan hasta que se integre actores-identidades. Las rutas que usan una parada se asocian desde rutas-gestion.

## 04/12/2026: administración patrimonial

PR #49 añade 18 operaciones de administración (hitos, categorías, anclajes y recursos 3D) con autorización por identidad administrativa, asociaciones atómicas y privilegios por firma. RED c6181d1; GREEN SQL 7af2f00; ver tasks. No se declaran implementadas HU-01/02, ni todos sus escenarios. Backend y presentación pendientes. No se modifican tablas ajenas ni modelo.

## 04/12/2026: operaciones de visitante e institución

PR #50 añade diez operaciones públicas de ficha, incidencias, evaluaciones, RP-1 y VA-4 sobre las ramas #46 y #49, conservando autoría. Evidencia RED 73881fe, GREEN SQL 3c5955e. Se mantienen abiertas las decisiones de competencia multiterritorial, ausencia de valoraciones (VA-4) y referencia vertical (HU-02, no implementada). RLS selectivo y separación de pools no implementados; las rutinas verifican identidad, pertenencia y competencia explícitamente. No se afirma aceptación integral. Pendientes repositorios, acciones, vistas, datos y pruebas adicionales.

## 02/12/2026: presentación administrativa propia

PR #45 implementa muestras V13 y V18 instituciones, siguiendo globals.css, AppShell, DataTable, Drawer, ConfirmDelete y MultiPicker de Sebastián. Sin autenticación simulada en producción ni acceso SQL. Los casos de muestra se prueban con Vitest; aceptación integrada y verificación visual manual pendientes.

## 04/12/2026: estándar de comentarios aprobado

Javier aprueba guía transversal inspirada en Doxygen/JSDoc, incorporada a SDD, constitución y AGENTS. Comentarios en español, autoría original, HU/RR verificados, seguridad y transacciones. No cambia modelo ni semántica en refactor documental. Nuevas rutinas, repositorios y vistas siguen el estándar.

## 04/12/2026: integración y presentación de patrimonio

#49, #50 (incluye #46), #44 y #45 integrados en develop. #51 incorpora la guía de comentarios y una primera revisión transversal: 92 SQL y 26 TS/TSX del código integrado, diff de comentarios/espacios; no se considera revisado todo el TypeScript histórico ni código de ramas abiertas. #52: 28 repositorios adicionales, GREEN Web 47445646336 y SQL 47445646444, Docs 47445646617, Docker 47445646424. #53: muestras V03, VA-4 de V04, V09, V12, V14, V15 y V19, GREEN Web 47446809665, SQL 47446809828, Docs 47446809672, Docker 47446809774. Se mantienen como muestras sin sesión/persistencia y no se acredita aceptación visual/funcional. Pendientes V05/HU-02, integración HU-22 en V06, sesión real, RLS, paginación y pruebas adicionales. #41/#43/#47 requieren resolver conflictos de integración; #48 bloqueado.

## 04/12/2026: datos iniciales y HU-02

#52, #53 y #41 fusionados a develop. #41 resolvió conflictos de build/test preservando las pruebas existentes; cuatro verificaciones satisfactorias. #54 desarrolla HU-02 por Haversine horizontal provisional y V05 con cámara y malla local; SQL GREEN 47448982714. No se presume elevación del suelo, ni sesión real, ni seguimiento espacial. Mantener esos pendientes explícitos.

## 04/12/2026: cierre de muestra HU-22/V06

#54 fusionado a develop (83a5f67), cuatro verificaciones verdes; V05 revisada localmente por Javier, sin ratificar aún referencia vertical ni seguimiento espacial. #55 implementa consulta protegida de objetivos de evaluación, repositorio, adaptador, servicio y muestra de la pestaña Evaluar de V06. SQL y Web GREEN en b0247d4; RED Web válido, primer RED SQL fue error de sintaxis de prueba. Se mantienen pendientes la autenticación real, RLS selectivo, recarga tras publicación, datos de demostración persistentes y aceptación visual/funcional. No se considera terminada la integración de tres capas.

## 04/12/2026: datos iniciales y conexión de capas propias

#55 fusionado a develop (ff6b016), cuatro verificaciones verdes. #56 completa 5 entes/8 competencias, 5 incidencias y 5 evaluaciones con fixtures de apoyo DEMO-J (visitante, funcionario, ruta y tres recorridos). SQL RED 47469788008 y GREEN 47469880435; cuatro verificaciones verdes; PR en revisión. Contraseñas aleatorias hasheadas no conocidas. #57 desarrolla Server Actions y rutas reales V03/V04/V05/V06/V09/V12/V13/V14/V15/V18/V19, consulta de objetivos de incidencia, detalle competente y alcance RP-1. RED SQL 47470632924 por ausencia de rutina, GREEN 47470691819. La versión de páginas y acciones 101cba5 aprobó SQL 47471135809, Web 47471135771 y Docs 47471135847; últimas pruebas adicionales pendientes de verificación. getVerifiedSession falla cerrado hasta integrar el proveedor de login de Valeria/Sebastián. No se acredita operación autenticada desde navegador, RLS, revocación, pools separados ni paginación SQL. El detalle de ruta padre de Sebastián sigue pendiente. V05 conserva sus límites de referencia vertical y visor. #43 sigue sin integrar; decisiones de sesión comunicadas al equipo no sustituyen el proveedor. No desplegar en Supabase ni inventar sesión.

## 04/12/2026: datos de demostración de movilidad, rutas fijas y guías

Sebastián cargó en `05_datos` vías, tramos, conexiones, paradas, cuatro rutas fijas y cuatro guías sobre el territorio y los hitos de Javier (#41). Los nombres son genéricos y los datos simulados. La prueba `tests/datos-movilidad-rutas.sql` exige la cobertura que pide la defensa (tipos, modos, estados, niveles, equipamiento, dificultades, guías por ruta). Las cuentas de los guías tienen contraseña aleatoria, sin credenciales publicadas. Pendiente: rutas dinámicas, recorridos y contrataciones, que necesitan los visitantes de actores-identidades (Valeria). `tests/rutas-gestion.sql` inserta sus catálogos con `ON CONFLICT DO NOTHING` porque ahora pueden venir de los datos.

## 05/12/2026: integración de datos y acciones

#56 y #57 fusionados con cuatro verificaciones verdes en cada PR. Para integrar #58 se conserva el orden de ambas cargas y se reutiliza la ruta histórica de Caracas de Sebastián en los tres recorridos de apoyo de Javier; se elimina la ruta auxiliar redundante y se conserva la cobertura de cinco evaluaciones, con pasos por todos los hitos para los recorridos completados. Pendiente CI del árbol combinado. No cambia el modelo ni las rutinas de movilidad.

## 02/12/2026: decisiones de login y sesión

Javier acuerda rol derivado por el gestor sin selección de privilegios, sesión de 30 minutos y logout limitado al dispositivo/sesión actual. Se conserva CUENTA sin nombre de usuario adicional; desambiguación de identificadores naturales y formato de clave de guía pendientes. Revocación real por sesión necesita estado verificable por el servidor. Ver security.md y UI-V01-03. PR #40 integrado, funciones de cuenta y administrador disponibles; las otras cinco y fn_iniciar_sesion pendientes.

## 05/12/2026: actualización del estado de autenticación

Las cinco funciones de identidad restantes ya se integraron en #46. El #57 incluye getVerifiedSession() que deniega todas las solicitudes mientras no se conecte el proveedor real. #43 registra los acuerdos sin crear sesión ni modificar relaciones. La resolución de identificadores y almacenamiento de revocación siguen pendientes. Esta rama incorpora el árbol combinado del #58 para preservar su integración de datos; no fusionar #43 antes de #58.

## 05/12/2026: rutinas de rutas (HU-03, HU-17 y HU-25)

Sebastián agregó once rutinas en `03_reglas/rutas-gestion.sql`, con sus permisos en `04_seguridad/rutas-gestion.sql`. Cinco son del administrador (rutas fijas) y seis del visitante: sus rutas dinámicas y el catálogo de HU-03. Hay cuatro auxiliares internas sin `EXECUTE`. La secuencia llega como arreglo JSON y se verifica en la misma llamada, además de al confirmar. Las decisiones nuevas están en la sección 8 de la spec, aprobadas por Sebastián el 05/12/2026. Siguen rutas-recorridos (HU-21) y guias-contrataciones.

## 05/12/2026: rutinas de recorridos (HU-21)

Sebastián agregó cinco rutinas de visitante en `03_reglas/rutas-recorridos.sql`, con sus permisos en `04_seguridad/rutas-recorridos.sql`: iniciar, registrar un paso, terminar, la lista de sus recorridos y el detalle de uno. La comprobación de RR-115 pasó a `fn_verificar_recorrido_completo`, que llaman el trigger diferido y `sp_terminar_recorrido`. Las decisiones nuevas están en la sección 8 de la spec, aprobadas por Sebastián el 05/12/2026. Sigue guias-contrataciones.

## 05/12/2026: rutinas de guías y contrataciones (HU-28, HU-29 y VA-3)

Sebastián agregó nueve rutinas en `03_reglas/guias-contrataciones.sql`, con sus permisos en `04_seguridad/guias-contrataciones.sql`. Siete son del administrador (CRUD de guías, adscribir y quitar la adscripción) y dos del visitante (los guías de una ruta y contratar). Registrar crea la cuenta del guía con la contraseña en bcrypt. Eliminar borra también la cuenta, y si el guía tiene historial el mensaje dice qué tiene. Las comprobaciones de RR-117 y RR-118 pasaron a funciones que llaman los triggers y las rutinas. Siguen las consultas de HU-04, HU-05, VA-1, VA-2 y RP-3.

## 05/12/2026: servicios y transbordos (HU-04 y HU-05)

Sebastián agregó dos consultas de visitante en `03_reglas/movilidad-servicios-y-transbordos.sql`, con sus permisos en `04_seguridad/movilidad-servicios-y-transbordos.sql`: los comercios de una tipología a 500 m o menos de la ruta, con distancia y tiempo según el modo, y las paradas de la ruta con las incidencias de su tramo y de los conectados. La distancia es haversine con elevación, sin tipos espaciales. La prueba encontró que, con el modo informado, la consulta se saltaba la visibilidad de la ruta; ahora se comprueba siempre. Las decisiones nuevas están en la sección 8 de la spec, aprobadas por Sebastián el 05/12/2026. Siguen VA-1/VA-2 y RP-3.

## 05/12/2026: tiempos reales y desvíos (VA-1 y VA-2)

Sebastián agregó dos consultas en `03_reglas/rutas-tiempos-y-desvios.sql`, con sus permisos en `04_seguridad/rutas-tiempos-y-desvios.sql`. La de tiempos reales es del visitante: porcentaje de paso, hito de abandono y tiempo promedio entre hitos, con rango de fechas. La de desvíos es del visitante o del guía adscrito: tramos conectados sin incidencias activas, con el modo y sin cierre total. Las decisiones nuevas están en la sección 8 de la spec, aprobadas por Sebastián el 05/12/2026. Sigue RP-3.

## 05/12/2026: afluencia por ruta (RP-3)

Sebastián agregó `fn_reporte_afluencia` en `03_reglas/reportes-afluencia.sql`, con sus permisos en `04_seguridad/reportes-afluencia.sql`, para el ente y su funcionario. Por cada ruta de la competencia que no sea privada da recorridos iniciados, completados y abandonados, porcentaje de finalización, promedios de calificación y seguridad, y el hito más visitado, con rango de fechas y filtros. Las decisiones nuevas están en la sección 8 de la spec, aprobadas por Sebastián el 05/12/2026. Con esto quedan las rutinas de base de datos de las historias de Sebastián.

## 05/12/2026: visibilidad de rutas en una sola función

#64 a #69 fusionados con las decisiones de la sección 8 aprobadas por Sebastián. Las consultas de HU-04, HU-05, VA-1 y VA-2 repetían la regla de qué rutas puede ver el visitante o el guía; ahora usan una sola función interna, `fn_ruta_visible`, en `03_reglas/rutas-gestion.sql`. Sin cambios de comportamiento: las pruebas existentes siguen en verde.

## 05/12/2026: datos de demostración de recorridos y servicios

Sebastián completó los datos de demostración de sus capacidades. Siguió el precedente de `demo-dependencias-javier.sql`: `05_datos/demo-dependencias-sebastian.sql` crea tres visitantes y tres comercios de apoyo con claves DEMO-S y contraseñas aleatorias. No reemplazan la entrega de actores-identidades ni de actores-comercios (Valeria). Con ellos hay dos rutas dinámicas, diez recorridos, tres contrataciones y dos incidencias en tramos de paradas, y las consultas de HU-04, HU-05, VA-1, VA-2 y RP-3 devuelven resultados en la demostración.

## Valoraciones de rutas en V04 (HU-06)

En la copia local integrada con V01 y Promociones se probaron las valoraciones por recorrido, el estado vacío y la navegación entre páginas. La rama de HU-06 requiere el catálogo de rutas de Promociones y la sesión de V01 para completar su integración con develop.

05/12/2026, cambios de Sebastián Armas, aprobados por él ese día, para integrarla sin esperar Promociones ni V01: la consulta comprueba la visibilidad con `fn_ruta_visible` (la misma regla de las consultas de V04); la prueba usa la nueva base `tests/fixtures/rutas-valoraciones-base.sql`; la página quedó en `/rutas/[estado]/[municipio]/[nombre]/valoraciones`, como la de seguridad de Javier, y usa `requireViewSession`. La página de promociones vuelve con el trabajo de Promociones. Con la regla única de visibilidad, el autor de una ruta dinámica privada ve las valoraciones de su propia ruta.

## 05/12/2026: V02 Explorar rutas conectada

`/explorar` usa `fn_listar_rutas` con la sesión del visitante. La rutina devuelve ahora el origen, los hitos de la categoría, la calificación promedio y el autor de cada ruta, como pide la vista aprobada; `fn_categorias_explorar` y `fn_territorios_explorar` dan las opciones de filtro al visitante. Sebastián aprobó las dos decisiones el 05/12/2026 (sección 8 de rutas-gestion). La página no se puede ver hasta que `getVerifiedSession` tenga el inicio de sesión.

## 05/12/2026: inicio de sesión (HU-08, V01)

Por decisión del equipo, Sebastián implementó HU-08 y la sesión web. El tipo de identificador de V01 indica la relación CUENTA en la que se busca. El rol sale de la cuenta, y cualquier fallo da el mismo error. Cada inicio de sesión crea una fila en `sesion_web`, una tabla técnica que no es del modelo académico: dura 30 minutos y se cierra por dispositivo. La cookie va firmada con HMAC usando `RV_SESSION_SECRET`, la variable que ya genera `scripts/defense.py`. Verificado de punta a punta contra el servidor: rechazo genérico, entrada, vista de otro rol, cookie alterada, cierre de A con B todavía abierta, y token copiado de A rechazado. `database/demo-acceso.sql` fija, al ejecutarse, la contraseña de las cuentas DEMO. No hay administrador de demostración. Sebastián aprobó las decisiones el 05/12/2026 (sección 8 de actores-identidades). Al integrar #60 y #61, el flujo de `server/db/authentication.ts` pasa al pool de `app_rv_auth`.

## 05/12/2026: administrador de demostración

Sebastián aprobó agregar el administrador `DEMO-S-A` en `05_datos/demo-dependencias-sebastian.sql`. Con él, cada tipo de identificador de V01 tiene al menos una cuenta de demostración, y `tests/datos-movilidad-rutas.sql` lo comprueba. `database/demo-acceso.sql` ya no muestra la contraseña que recibe.

## Credenciales · Integración local de la capa de datos

V08 y V10 se verificaron con las revisiones locales de los PR #46 y #47. El comercio y el guía se identifican mediante sus respectivas funciones del #46. Las credenciales con promoción referencian la experiencia del #47. El detalle de pruebas y dependencias está en [las tareas de credenciales](actors-commerce/credenciales-gestion/tasks.md).

## Credenciales digitales y datos de defensa

En la integración local de develop b1f50c9 con el esquema de promociones #47, el build crea las seis tablas de credenciales y sus diez claves foráneas. El conjunto de defensa incluye DEMO-V-CRED-01 para DEMO-S-V1, con visita al Centro histórico de demostración y validación por el guía RTN-DEMO-001. La carga con load_demo_data=false conserva el esquema vacío de datos de demostración.

## 05/12/2026 · Promociones en el detalle de ruta y gestión por el aliado

V04 comparte las pestañas del detalle publicado. V11 usa la sesión verificada del equipo para leer y modificar experiencias. Para la prueba integrada se necesitan las rutinas de promociones y la base de credenciales del #75. El recorrido en Chrome y las pruebas de la rama se registran en las tareas de promociones y experiencias.

## 05/12/2026 · Navegación de V04

Servicios, Promociones y Valoraciones usan el detalle de ruta incorporado por Sebastián en #81. Los enlaces directos conservan la clave de la ruta y la sesión de visitante; las pruebas de navegación están en las tareas de promociones-experiencias.

## 05/12/2026 · V11 y marco compartido de V04 (#85)

V11 conserva la página, el orden y los filtros cuando se edita una experiencia. V04 utiliza el marco integrado por Sebastián en #85. En Chrome se comprobaron los enlaces entre Servicios, Promociones, Valoraciones, Paradas, Tiempos reales y Guías de una misma ruta. Pasaron las 219 pruebas unitarias y la compilación local con Webpack y Tailwind.

## 05/12/2026 · Visitantes en V18

La pestaña Visitantes utiliza la sesión administrativa de V01 y el encabezado compartido de Actores. Las rutinas de HU-09 comprueban la identidad y preservan la actividad de la cuenta. Las pruebas están registradas en las tareas de actores-identidades. La integración depende del PR #75 por las credenciales adquiridas.

## 05/12/2026 · Administración de funcionarios en V18

El alta y el traslado de funcionarios se realizan con la sesión administrativa de V01. La cuenta permanece estable y se conserva la competencia territorial de los cierres existentes. Los resultados de HU-26 están en las tareas de actores-identidades.

## 05/12/2026 · Comercios en V18

La administración de comercios utiliza el mismo encabezado de Actores que Visitantes (#80). HU-30 conserva la cuenta cuando cambia el RIF y coordina las reservas de credenciales (#75) con los cambios de horario. Las comprobaciones de navegador, PostgreSQL y concurrencia se registran en las tareas de actores-comercios.

## 05/12/2026 · Desempeño de experiencias (RP-2)

V20 reutiliza la navegación de socios y la sesión de V01. Cada edición cuenta sus credenciales por estado efectivo y suma los pagos que no fueron cancelados. Los cupos canjeados cuentan beneficiarios. La defensa usa una experiencia del café J-DEMO-S-01 y del guía RTN-DEMO-001 con licencia LIC-CCS-101. La integración depende de los permisos y rutinas de #75 y #78.
