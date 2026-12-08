# Contrato transversal de seguridad

Estado: contrato adoptado por el equipo (PR #7 integrado). La profesora confirmó por correo el 30/11/2026 la distribución de capas, los roles por actor y cuentas individuales en el modelo, GRANT EXECUTE sin acceso directo a tablas, las comprobaciones de propiedad/competencia mediante rutinas y los triggers diferidos. En una respuesta posterior del 30/11/2026 confirmó el uso selectivo de RLS para consultas, conservando las verificaciones de autorización de las escrituras dentro de las rutinas. El diseño se implementa mediante #59 (RLS), #60 (cuentas técnicas), #61 (pools) y #63 (auditoría); la integración conjunta se valida con la suite actual. No se añaden capacidades SDD ni se altera el modelo relacional. El [catálogo de seguridad](../testing/security-cases.csv) conserva los casos planificados; el PR #10 ya aporta pruebas de infraestructura y membresías, sin completar la verificación integral del contrato.

## 1. Frontera de confianza

Next.js reúne presentación y aplicación; únicamente el servidor se conecta a PostgreSQL mediante `app_rv`, `app_rv_auth` y `app_rv_admin`. El navegador no recibe credenciales SQL, no selecciona el rol efectivo ni establece la identidad de la transacción. Server Components y Client Components no acceden directamente al gestor: pasan por funciones de aplicación y `server/db`. Los módulos de acceso a datos son exclusivos del servidor.

No se utiliza Supabase Auth ni API automática. El contrato incorpora RLS selectivo para consultas como mecanismo adicional aprobado; no reemplaza la autorización de las escrituras ni la frontera de confianza. PostgreSQL confía en el contexto que fija el servidor autenticado. Una variable personalizada no es un secreto ni una prueba criptográfica: una conexión con capacidad de ejecutar SQL arbitrario puede modificarla. La filtración de una contraseña técnica o de la clave de firma compromete la frontera correspondiente. La verificación HMAC en PostgreSQL no forma parte de esta fase.

## 2. Sesión y autenticación inicial

Cada operación protegida verifica la firma, expiración y estructura de la cookie en el servidor. La cookie usa HttpOnly, Secure en HTTPS, SameSite y duración limitada; no contiene contraseñas ni secretos del gestor. No aceptar la identidad ni el rol desde formularios. Revalidar la existencia y asociación de la cuenta con el actor; el cierre por dispositivo y la duración se acordaron el 02/12/2026; la revocación se persiste en la tabla técnica `sesion_web` (PR #73).

El PR #10 incorporó el rol técnico `rol_autenticacion`, NOLOGIN, sin privilegios de tablas. `app_rv_auth` puede asumirlo explícitamente solo mediante un flujo de servidor separado de `conActor`, para verificar credenciales llamando a `fn_iniciar_sesion`. La rutina debe devolver exclusivamente los datos mínimos de identidad y rol, nunca el hash, con error genérico para credenciales inválidas. El servidor limita intentos de autenticación y emite la cookie únicamente después de éxito. El registro público, si lo exige la especificación, tendrá un permiso y una rutina explícitos; no se concede por defecto. El PR #77 completa la clave compuesta RTN/licencia del guía.

## 3. Contexto de ejecución

`conActor(sesion, operacion)` es el único acceso protegido a datos. Toma una conexión del pool y ejecuta todas las instrucciones en ese mismo cliente.

```sql
BEGIN;
SET LOCAL ROLE rol_visitante;
SELECT set_config('app.id_cuenta', $1, true);
-- Ejecutar una rutina autorizada con parámetros enlazados.
COMMIT;
```

En el código, `conActor` es `withActor` (`web/server/db/actor.ts`), con la lista blanca de roles en `web/server/db/session.ts`. El rol se obtiene de una lista blanca estática del servidor, no de una cadena aportada por el navegador. El ejemplo usa un rol fijo; el identificador de cuenta es un parámetro de la consulta. En cualquier error se ejecuta ROLLBACK antes de devolver el cliente al pool. Si el rollback falla, descartar la conexión. No usar pool.query para una secuencia transaccional. No usar SET ROLE o set_config con alcance de sesión.

Las membresías de las tres cuentas técnicas en PostgreSQL 17 deben verificarse con INHERIT FALSE, SET TRUE y ADMIN FALSE; comprobar que no tenga acceso a `rv_owner` ni privilegios ajenos. `NOINHERIT` por sí solo no sustituye la verificación de las opciones de membresía.

## 4. Identidad y autorización por registro

`fn_cuenta_actual()` obtiene la identidad mediante:

```sql
NULLIF(current_setting('app.id_cuenta', true), '')
```

Rechazar valor ausente, vacío, no entero, fuera de rango o que no corresponda a una cuenta existente antes de usarlo. Las funciones `fn_visitante_actual()`, `fn_guia_actual()`, `fn_comercio_actual()`, `fn_ente_actual()`, `fn_funcionario_actual()` y `fn_administrador_actual()` resuelven la clave natural por las relaciones CUENTA del modelo. Rechazar si el tipo de actor no coincide. En SECURITY DEFINER, current_user es el propietario de la rutina, no el rol del actor; no utilizarlo como prueba de identidad. La entrada a la rutina se limita mediante GRANT EXECUTE y la función de identidad comprueba la relación correspondiente.

Cada operación valida pertenencia o competencia mediante las relaciones existentes: CREA (rutas), REALIZA (recorridos), ADQUIERE (credenciales), CONTRATA_VISITANTE / CONTRATA_GUIA, SIRVE y GENERA cuando corresponda. Para funcionarios, usar PERTENECE_A, COMPETENCIA y la ubicación alcanzada por AFECTA_HITO o AFECTA_TRAMO, conforme al requisito concreto. No generalizar una regla de propiedad a operaciones que el modelo permita a terceros.

La comprobación de autorización y la escritura deben ser atómicas: usar un predicado de autorización en la propia mutación o bloquear y revalidar las filas relevantes si la operación exige varios pasos. No confiar en un SELECT previo separado que permita cambios concurrentes de propiedad o competencia. Las consultas también filtran registros privados. Un rechazo no debe revelar datos de otro actor ni provocar efectos parciales.

## 5. Privilegios y rutinas

- `rv_owner` NOLOGIN posee los objetos. Los roles de actor no tienen permisos directos de lectura o modificación sobre tablas ni CREATE en esquemas de confianza.
- Cada operación se expone por una función o procedimiento expresamente autorizado. Las funciones auxiliares internas no reciben GRANT EXECUTE a actores si no es necesario.
- Las rutinas SECURITY DEFINER fijan `search_path = rutasvzla, pg_temp` y califican los objetos cuando corresponda; las extensiones se referencian desde un esquema de confianza. Revocar EXECUTE de PUBLIC para las rutinas y otorgarlo solo a las firmas y roles requeridos. Verificar privilegios efectivos, no solo las sentencias de creación.
- El SQL usa parámetros enlazados. Para identificadores dinámicos imprescindibles, lista blanca y format('%I', ...); para valores, EXECUTE ... USING. No concatenar datos del usuario.
- Las rutinas no hacen COMMIT ni ROLLBACK internamente: la transacción pertenece a conActor. Los errores se traducen a respuestas seguras sin exponer consultas, credenciales o mensajes internos sensibles.

## 6. Responsabilidades y TDD

Valeria define autenticación y las funciones de resolución de cuenta/actor en actores-identidades. Cada integrante implementa la autorización por registro en sus rutinas, a partir de las reglas de su capacidad. El equipo revisa conjuntamente la función conActor, la lista blanca de roles y el manejo de sesiones.

Escribir primero las pruebas del [catálogo transversal](../testing/security-cases.csv), verificar RED, implementar y comprobar GREEN. Las pruebas SQL de identidad/privilegios deben ejecutarse como la cuenta técnica correspondiente o usando SET SESSION AUTHORIZATION en una instancia desechable, no únicamente como superusuario. El catálogo no añade HU ni RR académicas. El contrato es la base vigente para implementar las rutinas protegidas; la aceptación integral requiere pruebas reales de sesión, roles y datos.

## Referencias técnicas

- [PostgreSQL 17: SET ROLE](https://www.postgresql.org/docs/17/sql-set-role.html)
- [PostgreSQL 17: CREATE FUNCTION](https://www.postgresql.org/docs/17/sql-createfunction.html)
- [PostgreSQL 17: funciones de información](https://www.postgresql.org/docs/17/functions-info.html)
- [Next.js: autenticación](https://nextjs.org/docs/app/guides/authentication)
- [node-postgres: transacciones](https://node-postgres.com/features/transactions)

## RLS selectivo (aprobado e implementado)

Decisión aprobada: conservar escrituras mediante procedimientos y aplicar políticas SELECT selectivas a datos privados. El inventario de relaciones y políticas se deriva de las HU y de la competencia o pertenencia; no se habilita RLS globalmente. Las rutinas de lectura SECURITY DEFINER no deben quedar bajo el propietario de tablas si se espera que RLS filtre sus resultados: el dueño normalmente elude las políticas. Estudiar un rol interno NOLOGIN, NOBYPASSRLS y sin pertenencia para app_rv, propietario de funciones de consulta con SELECT estrictamente necesario; las políticas usarían identidad transaccional validada y las relaciones del modelo. No aplicar FORCE ROW LEVEL SECURITY indiscriminadamente. Probar como actor real, incluir propiedad, competencia, datos públicos, contexto ausente, pool reutilizado y denegación de SELECT directo. El PR #59 implementa políticas SELECT para incidencia y competencia y cambia la propiedad de cuatro funciones de consulta a `rv_reader`. Véase [RLS selectivo](rls-selectivo.md).

Referencia: [PostgreSQL 17, Row Security Policies](https://www.postgresql.org/docs/17/ddl-rowsecurity.html).

### Criterios de implementación y verificación

- Las funciones de consulta que dependan de RLS deben ejecutarse con un propietario interno distinto de `rv_owner`, sin `BYPASSRLS`, con SELECT mínimo y sin membresía para `app_rv`. La identidad se resuelve desde `app.id_cuenta`, no desde `current_user` dentro de SECURITY DEFINER.
- Mantener denegado SELECT/INSERT/UPDATE/DELETE directo a los roles de actor. Las rutinas de escritura conservan las comprobaciones explícitas y atómicas. Probar por separado las políticas y los privilegios de ejecución.
- Si faltan las relaciones de identidad y autorización de una capacidad, su política no se declara implementada. Verificar los casos del catálogo SEC y documentar evidencia RED/GREEN.

## Ratificación académica del 02/12/2026 y evolución del modelo

La profesora aceptó cuentas técnicas genéricas, solicitando profundizar su justificación frente a usuarios individuales del gestor; aprobó el contexto transaccional y controles de conexión/auditoría, y sugirió tokens entre usuario y aplicación y auditoría de datos sensibles. Se adopta DAC (GRANT/REVOKE) organizado por RBAC, con autorización por registro mediante rutinas y RLS selectivo. MAC/Bell-LaPadula no es el modelo de negocio: los actores no forman niveles de clasificación obligatoria.

### Identidad y justificación

Un LOGIN por usuario final da identidad nativa al gestor y facilita atribución y revocación individual, pero exige gestionar altas, bajas y credenciales SQL de cada persona; aumenta identidades y dificulta reutilizar pools entre usuarios. Los actores no consumen SQL. CUENTA y sus seis asociaciones son identidad lógica y fuente de rol (RR-61); no se duplica la tabla ni se separa la base de autenticación, preservando FK y transacciones locales. Las cuentas de servicio usan credenciales distintas de las web. El coste es confiar en el servidor y perder identidad individual nativa en logs SQL; se mitiga, no elimina, mediante controles de sesión, aislamiento y auditoría correlacionada.

### Diseño implementado en el bloque de seguridad

app_rv_auth LOGIN NOINHERIT miembro solo de rol_autenticacion; app_rv LOGIN NOINHERIT miembro de roles funcionales no administrativos; app_rv_admin LOGIN NOINHERIT miembro solo de rol_administrador. Los roles NOLOGIN reciben EXECUTE por firma, no las cuentas técnicas. Membresías INHERIT FALSE, SET TRUE, ADMIN FALSE, cuentas técnicas NOSUPERUSER, NOCREATEROLE, NOCREATEDB, NOBYPASSRLS. Verificar privilegios efectivos y revocar asociaciones sobrantes. Separar secretos/pools; un compromiso completo de Next.js puede comprometer todos los secretos accesibles, por lo que no se afirma aislamiento de procesos. rv_owner NOLOGIN nunca miembro de cuentas de servicio. rv_reader interno NOLOGIN/NOBYPASSRLS, no dueño de tablas ni asumible por cuentas técnicas; SELECT mínimo para funciones de lectura sujetas a RLS.

### Token de aplicación

Tras verificar credenciales en fn_iniciar_sesion, emitir token firmado (cookie HttpOnly, Secure en HTTPS, SameSite, expiración corta) con id de cuenta, rol, emisión y expiración; firma HMAC con clave exclusiva del servidor. Verificar firma, vigencia y forma antes de tomar una conexión, rechazar identidad/rol aportados por el cliente, revalidar asociación actual en el gestor. Proteger CSRF y limitar intentos; revocar anticipadamente por dispositivo con `sesion_web` y `sp_cerrar_sesion`, sin alterar el modelo académico. El token firmado no cifra su contenido ni es prueba criptográfica dentro de PostgreSQL. El GUC sigue siendo modificable por una conexión con SQL arbitrario: RLS basado en él no protege contra compromiso de la cuenta técnica. Mitigar mediante aislamiento de cuenta administrativa, parámetros, secretos privados y restricciones de conexión. Evaluar tokens verificables en BD si cambia la frontera de confianza.

### Auditoría

Registrar cuenta de aplicación, rol, operación, id de solicitud, fecha y resultado; no registrar contraseñas, hashes, cookies, tokens ni datos sensibles completos. Logs de aplicación para intentos fallidos fuera de transacciones revertidas; evaluar pgAudit y triggers para escrituras sensibles confirmadas (un trigger transaccional no conserva eventos tras rollback ni observa SELECT). No añadir tablas de auditoría al modelo académico sin aprobación; auditar cambios de permisos y acceso a datos personales, grupo sanguíneo y cuenta bancaria. Revisar acceso y retención de logs. pgAudit no atribuye por sí solo al usuario final. El PR #63 registra eventos JSON en stdout de Next.js, sin secretos ni parámetros. No constituye por sí sola una bitácora durable ni captura SQL externo. El entorno Docker incorpora pgAudit como complemento nativo y rotación local de ambos servicios (5 archivos de 10 MB por contenedor); no equivale a almacenamiento inmutable ni retención garantizada por tiempo. La verificación en Supabase y el colector externo quedan pendientes. Véase [auditoría local](sensitive-operation-audit.md).

### ACID, CIA y despliegue

Atomicidad/consistencia: transacciones y RR; aislamiento: concurrencia real bajo READ COMMITTED; durabilidad: WAL y respaldo/restauración comprobados. Confidencialidad: RBAC, RLS, TLS, hash; integridad: permisos, RR, bloqueos y auditoría; disponibilidad: pool acotado, timeouts, respaldos, restauración y monitoreo. ACID no garantiza por sí solo CIA. En local PostgreSQL controla pg_hba.conf (primera regla coincidente, sin trust para TCP de aplicación); en Supabase verificar red y TLS, no suponer acceso al archivo. SCRAM para logins técnicos; bcrypt de pgcrypto para cuentas de aplicación, coste/longitud acordados con Valeria; Argon2id preferente de OWASP si cambia la arquitectura.

### Amenazas y pruebas pendientes

OWASP Top 10:2025 A01 control de acceso (dos actores, registro ajeno, rol incorrecto); A02 configuración (PUBLIC, membresías, TLS, red); A04 criptografía (secreto, hash, certificado); A05 inyección (parámetros y roles de lista blanca); A06 diseño (frontera y pools); A07 autenticación (token ausente, alterado, expirado, revocado); A09 auditoría (fallo/éxito sin secretos). Probar rollback, reutilización de conexión, rol efectivo, bypass RLS y separación de cuentas. La validación conjunta de las cuentas, los pools, RLS y auditoría debe comprobarse en CI y en el ensayo funcional.

Referencias: [PostgreSQL GRANT](https://www.postgresql.org/docs/17/sql-grant.html), [RLS](https://www.postgresql.org/docs/17/ddl-rowsecurity.html), [OWASP Top 10](https://top10.owasp.org/), [Session Management](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html), [TuxCare](https://tuxcare.com/es/blog/postgresql-security/).

## Acuerdos de login y sesión (02/12/2026)

V01 aplica estos acuerdos mediante las rutinas de autenticación y la cookie firmada integradas en el PR #73.

1. **Identificador y contraseña.** No se solicita seleccionar un rol ni se confía en privilegios enviados por el navegador. `cuenta` contiene `id_cuenta` y `contrasena` (hash), no nombre de usuario. El identificador natural está en las relaciones de actor. `fn_iniciar_sesion` debe resolver las asociaciones, verificar credenciales y devolver una única cuenta con su rol derivado de RR-61. Si varias cuentas coinciden con las credenciales, rechazar de manera genérica; no elegir la primera ni privilegiar un rol. Una persona con varios roles conserva cuentas distintas. El guía se identifica mediante RTN y código de licencia y autentica su cuenta con la contraseña. El tipo de identificador, si resulta necesario como desambiguador, no es autorización; no se ha aprobado imponerlo como selector de rol. No añadir nombre de usuario ni modificar HU-08 sin acuerdo académico.
2. **Duración:** 30 minutos desde la autenticación. Al vencer, exigir credenciales nuevamente. No renovar de forma silenciosa. Verificar firma, expiración y estado de sesión antes de obtener una conexión del pool.
3. **Cierre por dispositivo.** Cada inicio crea una fila en la tabla técnica `sesion_web` con un identificador independiente y su vencimiento. Al salir, `sp_cerrar_sesion` revoca esa sesión y la aplicación elimina su cookie. Las otras sesiones de la cuenta conservan su vigencia. La revocación global por eliminación de cuenta o cambio de contraseña sigue pendiente de acuerdo.

Las pruebas de aceptación cubren credenciales válidas e incorrectas, identificación ambigua, expiración a los 30 minutos, cierre por dispositivo, token alterado y revocación. Véase UI-V01-03 y el catálogo de seguridad. Las funciones de identidad se integraron en #46. En cada solicitud protegida, `getVerifiedSession()` comprueba la firma y el vencimiento de la cookie y después confirma la sesión, la cuenta y el rol mediante `fn_validar_sesion`.
