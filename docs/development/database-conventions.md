# Convenciones de base de datos

Cómo se pasa el modelo relacional de la primera entrega a tablas físicas de PostgreSQL. Aplica a todas las capacidades.

## Esquema

Todos los objetos del proyecto van en el esquema `rutasvzla`, no en `public`. Cada script empieza con:

```sql
SET search_path TO rutasvzla, public, extensions;
```

`pgcrypto` se instala siempre en el esquema `extensions`, en local igual que en Supabase. Las rutinas la llaman con el esquema escrito: `extensions.crypt(…)` y `extensions.gen_salt(…)`.

Las rutinas `SECURITY DEFINER` no usan ese `search_path`, sino uno propio y fijo, para que nadie pueda hacerles usar una tabla o función homónima de otro esquema. Por eso nombran `pgcrypto` con su esquema:

```sql
CREATE FUNCTION fn_iniciar_sesion(…) RETURNS …
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path = rutasvzla, pg_temp
AS $$ … extensions.crypt(p_contrasena, v_hash) … $$;
```

Toda función de trigger (`tf_…`) es `SECURITY DEFINER`, con ese mismo `search_path` y con `rv_owner` como dueño. Un trigger corre con el rol activo cuando se encoló el evento (PostgreSQL 18) o cuando se dispara, por ejemplo al confirmar un trigger diferido (PostgreSQL 17 y anteriores). En ambos casos puede ser el rol de un actor, que no tiene `SELECT` sobre las tablas y que, con RLS, vería solo sus filas. La regla fallaría por permisos o decidiría con datos incompletos. Como dueño, `rv_owner` ve todas las filas. Una función de trigger no se puede llamar directamente, así que `SECURITY DEFINER` no le da a nadie un acceso nuevo. Lo comprueba `database/tests/reglas-seguridad.sql`.

```sql
CREATE FUNCTION tf_via_con_tramo() RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = rutasvzla, pg_temp
AS $$ … $$;
```

## Nombres

Los objetos conservan los nombres en español del modelo relacional, para que la trazabilidad con la primera entrega sea directa. Se escriben en minúsculas y snake_case, sin comillas, sin tildes ni ñ. PostgreSQL convierte a minúsculas todo identificador sin comillas, así que `idCuenta` y `idcuenta` serían el mismo nombre ilegible; por eso se separa con guion bajo.

| Modelo relacional | Tabla física | Regla |
|---|---|---|
| `CUENTA(idCuenta, contrasena)` | `cuenta(id_cuenta, contrasena)` | Relación en minúsculas; atributo camelCase → snake_case |
| `HITO(…, nombreHito, libreAcceso)` | `hito(…, nombre_hito, libre_acceso)` | Igual |
| `UBICACION_GEOGRAFICA(latitud, …)` | `ubicacion_geografica(latitud, …)` | Ya está en snake_case: solo minúsculas |
| `RECURSO_3D(idRecurso, tamanoMB)` | `recurso_3d(id_recurso, tamano_mb)` | Una sigla en mayúsculas cuenta como una palabra |

Cuando una clave foránea renombra atributos en el modelo (por ejemplo `estadoHito` en `SE_UBICA_EN`), se conserva ese nombre: `estado_hito`.

## Restricciones y rutinas

| Objeto | Nombre | Ejemplo |
|---|---|---|
| Clave primaria | `pk_<tabla>` | `pk_hito` |
| Clave foránea | `fk_<tabla>_<tabla_referida>` | `fk_hito_parroquia` |
| Unicidad | `uq_<tabla>_<columnas>` | `uq_categoria_denominacion` |
| Comprobación | `ck_<tabla>_<regla>` | `ck_recorrido_fin_posterior` |
| Función | `fn_<accion>` | `fn_iniciar_sesion` |
| Procedimiento | `sp_<accion>` | `sp_registrar_hito` |
| Función de trigger | `tf_<tabla>_<regla>` | `tf_incidencia_estado` |
| Trigger | `tg_<tabla>_<regla>` | `tg_incidencia_estado` |
| Rol de actor | `rol_<actor>` | `rol_visitante`, `rol_guia`, `rol_comercio`, `rol_ente`, `rol_funcionario`, `rol_administrador` |

Cada restricción que implementa una RR lleva un comentario con su código (`-- RR-31`), para enlazarla con el [catálogo RR](../requirements/relational-rules.md) y sus [casos de prueba](../testing/database-cases.csv).

## Tipos

**Vigente desde el 27/11/2026** (PR #9 la aplica a las tablas del territorio). Quien necesite cambiar un tipo lo propone en un PR antes de usarlo, porque las claves foráneas de otros dependen de él. El PDF de la primera entrega fija los atributos de cada relación, pero casi nunca su tipo. Para que las claves foráneas entre capacidades coincidan, todos usan esta tabla.

**Regla principal:** una columna que es clave foránea tiene exactamente el tipo de la columna que referencia, aunque el modelo la renombre (`estado_hito`, `tramo_origen`, `municipio_ruta`…).

| Atributos del relacional | Tipo |
|---|---|
| Nombres que forman claves o se referencian: `nombreEstado`, `nombreMunicipio`, `nombreParroquia`, `nombreHito`, `nombreVia`, `nombreRuta`, `nombreParada`, `nombreEvento`, `denominacion`, `tipoEquipamiento` | `VARCHAR(100)` |
| Otros nombres y textos cortos: `nombres`, `apellidos`, `nombreFuncionario`, `razonSocial`, `funcionarioEnlace`, `titulo`, `cargo`, `especialidad`, `paisOrigen`, `idioma`, `idiomaNativo`, `acreditacion`, `decretoAdscripcion`, `permisoSanitario`, `accesibilidad`, `condicionTerreno`, `version`, `formato` | `VARCHAR(100)` |
| Textos largos: `descripcion`, `narrativaEvento`, `opinionTextual`, `justificacion`, `hipervinculo`, `rutaAlmacenamiento` | `TEXT` |
| Identificadores que escribe el actor y códigos: `cedulaPasaporte`, `cedulaFuncionario`, `cedulaAdmin`, `rifInstitucional`, `rifJuridico`, `rtn`, `codigoLicencia`, `codigoTerminal`, `codigoCredencial`, `codigoPromocional`, `codigoResena`, `cuentaBancaria`, `telefonoEmergencia` | `VARCHAR(30)` |
| `correo` | `VARCHAR(254)` |
| Claves que genera el sistema: `idCuenta`, `idRecorrido`, `numeroReporte`, `nroContratacion` | `INTEGER GENERATED ALWAYS AS IDENTITY` en la tabla que las crea; `INTEGER` donde se referencian |
| `contrasena` | `TEXT` (hash de `extensions.crypt(…, extensions.gen_salt('bf'))`, nunca el texto) |
| Listas cerradas: `estadoOperativo`, `estadoVia`, `estadoParada`, `estadoRecorrido`, `estadoCredencial`, `tipoVia`, `modo`, `modalidad`, `nivelTerritorial`, `nivelSeveridad`, `nivelDificultad`, `nivelAdecuacion`, `categoriaComercial`, `visibilidad`, `preferenciaTransporte`, `grupoSanguineo`, `diaSemana` | `VARCHAR(30)` + `CHECK (… IN (…))` con su `-- RR-n`, sin `ENUM`, para que la regla se lea igual que en el capítulo 7 |
| Fechas: `fechaActivacion`, `fechaCierre`, `fechaContratacion`, `fechaEmision`, `fechaEstimadaResolucion`, `fechaInicio`, `fechaVencimiento`, `nuevaFecha` | `DATE` |
| Fecha y hora: `fechaHoraDeteccion`, `fechaHoraInicio`, `fechaHoraFin`, `fechaHoraPaso`, `fechaHoraProgramada` | `TIMESTAMP` (hora de Venezuela: `app_rv` trabaja en `America/Caracas`) |
| Horas: `horaApertura`, `horaCierre`, `mejorHorarioInicio` | `TIME` |
| Duraciones: `duracionEstimada`, `frecuenciaPaso` | `INTEGER` (minutos) |
| Montos: `costo`, `precioTotal`, `montoAbonado`, `tarifaBasica`, `tarifaHoraria` | `NUMERIC(12,2)` |
| Coordenadas: `latitud`, `longitud` | `NUMERIC(9,6)`, sin tipos espaciales (HU-02, criterio 3) |
| Medidas: `elevacion`, `altitudRespectoSuelo`, `alturaDentroEstructura`, `radioActivacion`, `escalaVisualizacion`, `azimut`, `rotacion`, `inclinacion`, `tamanoMB`, `porcentajeDescuento` | `NUMERIC(10,2)` |
| Cantidades: `numeroTramo`, `orden`, `calificacion`, `indiceSeguridad`, `aforo`, `aforoMaximo`, `cupoMaximo`, `cantidadBeneficiarios`, `aniosTrayectoria` | `INTEGER` |
| Sí/no: `libreAcceso`, `recorridoVerificado`, `tieneDesnivel`, `tieneEscalinata` | `BOOLEAN` |

**Excepción propuesta, pendiente de ratificación del equipo:** `idRecurso` se conserva como `INTEGER` sin `IDENTITY` (PR #23), porque HU-14.1 y HU-14.3 permiten introducir y modificar el código del recurso, con rechazo de duplicados. No cambia el modelo relacional; no se declara ratificación del equipo hasta su revisión.

Si un atributo no aparece aquí, se agrega a la tabla en el mismo PR que lo usa.

## Acciones referenciales

**Vigente desde el 27/11/2026**, con el mismo criterio del PR #9.

| Acción | Regla | Por qué |
|---|---|---|
| `ON UPDATE CASCADE` | En **toda** clave foránea | Las claves son naturales y van en cadena: el nombre del estado y del municipio forman parte de la clave de `via`, `tramo`, `hito`, `ruta_turistica` y sus dependientes. Basta un eslabón sin `CASCADE` para que el gestor rechace el «modificar» de un estado o municipio (HU-12.3, HU-33.3, HU-34.3) en cuanto existan filas que lo referencian |
| `ON DELETE RESTRICT` | Por defecto | No se elimina una fila que otras referencian. Es lo que piden los criterios de eliminación del catálogo territorial («si tiene municipios, el sistema no lo elimina») |
| `ON DELETE CASCADE` | Solo cuando un criterio HU-n.4 pide borrar también lo dependiente | Se cita el criterio en un comentario junto a la clave foránea |

Formato, como en `database/02_claves/territorio-catalogo.sql`:

```sql
ALTER TABLE via
    ADD CONSTRAINT fk_via_municipio
    FOREIGN KEY (nombre_estado, nombre_municipio)
    REFERENCES municipio (nombre_estado, nombre_municipio)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;
```

En las pruebas, el rechazo de `ON DELETE RESTRICT` se captura con `EXCEPTION WHEN foreign_key_violation OR restrict_violation`: PostgreSQL 18 lo reporta como `restrict_violation` (23001) y las versiones anteriores como `foreign_key_violation` (23503). Así la prueba pasa en el CI (PostgreSQL 17) y en una instalación local más nueva.

## Scripts y orden de construcción

Un archivo por capacidad en cada carpeta, con el mismo nombre de la capacidad (por ejemplo `database/01_tablas/patrimonio-hitos.sql`). El autor es el responsable de esa capacidad. Así dos integrantes nunca editan el mismo archivo.

| Orden | Carpeta | Contenido |
|---|---|---|
| 0 | `database/00_esquema.sql` | `pgcrypto` en `extensions`, esquema `rutasvzla` y roles base (`rv_owner`, `app_rv`, roles de actor y `rol_autenticacion`). Es común y no crea tablas |
| 1 | `database/01_tablas/` | `CREATE TABLE` con clave primaria, `NOT NULL`, `UNIQUE` y `CHECK` simples, sin claves foráneas |
| 2 | `database/02_claves/` | `ALTER TABLE … ADD CONSTRAINT … FOREIGN KEY` |
| 3 | `database/03_reglas/` | Triggers, funciones y procedimientos en PL/pgSQL |
| 4 | `database/04_seguridad/` | `GRANT`/`REVOKE` a los roles de actor |
| 5 | `database/05_datos/` | Datos de prueba |
| — | `database/tests/` | Pruebas SQL, cada una dentro de `BEGIN … ROLLBACK` |

`database/build.sql` ejecuta todo en ese orden con `\ir` de `psql`, en una sola transacción y como `rv_owner`. Ya lista el archivo de cada capacidad con tablas, así que nadie tiene que editarlo para la fase 1. `database/test.sql` corre las pruebas de `database/tests/`. Las claves foráneas van después de todas las tablas para que el orden de creación no importe y para romper los ciclos entre capacidades (por ejemplo `instituciones-entes` ↔ `actores-identidades`). La clave foránea la escribe el dueño de la tabla que referencia, en su propio archivo de `02_claves/`.

## Ejecución

- En desarrollo: contra la base de Supabase con `psql` o con la herramienta PSQL de pgAdmin. El editor SQL de Supabase no entiende `\ir`.
- En la defensa: el mismo `build.sql` sobre un PostgreSQL local, sin pasos manuales.

## Legibilidad SQL (02/12/2026)

Encabezado con separadores `-- ==========================================`, ruta, responsable, tablas, spec y propósito; subsecciones con `-- ------------------------------------------`. Cada CREATE TABLE lleva comentario con nombre y finalidad cuando se conoce. Separar atributos y restricciones de tabla por una línea vacía; NOT NULL e IDENTITY junto al atributo. Mantener RR-n junto a la restricción pertinente. En 02_claves documentar tabla origen, destino y razón de cada ALTER TABLE; no inventar RR. Conservar nombres, tipos y acciones referenciales.

Los archivos sin DDL son plantillas pendientes, no implementaciones. Conservarlos cuando build.sql los incluye; añadir TODO por el responsable. No eliminar 02_claves: las referencias cruzadas y ciclos requieren que existan todas las tablas. Referencia de estilo: [proyecto Oracle](https://github.com/badjavii/sbd-project/blob/main/entrega2_parte1/scripts/tables.sql), solo formato, no COMMIT por tabla ni sintaxis Oracle.

En pruebas SQL utilizar procedimientos/funciones temporales nombrados por caso, fixture separado y aserciones claras; revertir al final. Distinguir unidades de rutinas de contratos, integración y concurrencia. Las pruebas Python de sesiones reales deben estar fuera de database/tests.

## Documentación de objetos SQL

Aplicar [la guía transversal](code-documentation-guide.md): encabezados, bloques Doxygen de contrato, comentarios internos de intención, separación de atributos/restricciones y FK explicadas. No modificar semántica en un PR documental.
