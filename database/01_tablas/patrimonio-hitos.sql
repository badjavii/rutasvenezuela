-- ============================================================
/**
 * @file database/01_tablas/patrimonio-hitos.sql
 * @author Javier Otero
 * @brief Hitos, categorías, ubicaciones geográficas y horarios.
 * @spec SDD-TP-06
 *
 * @tables
 * 1. hito
 * 2. categoria
 * 3. clasifica
 * 4. ubicacion_geografica
 * 5. registra
 * 6. horario
 * 7. abre
 * 8. se_ubica_en
 *
 * @note Las claves foráneas se incorporan en la fase 02.
 * Las comprobaciones entre relaciones se completan en la fase 03.
 * Los privilegios se definen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions para los objetos
 * compartidos y de extensiones.
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Hito patrimonial dentro de una parroquia, con descripción y estado.
 * @restriction RR-13, RR-14, RR-74, RR-75
 *
 * @details Clave natural por estado, municipio, parroquia y nombre (capítulo 6.1). Altura
 * dentro de estructura opcional. CHECK de estado operativo; categoría, ubicación y horarios
 * según libre acceso requieren otras relaciones.
 */
CREATE TABLE hito (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    descripcion TEXT NOT NULL,
    libre_acceso BOOLEAN NOT NULL,
    estado_operativo VARCHAR(30) NOT NULL,
    altura_dentro_estructura NUMERIC(10,2),

    CONSTRAINT pk_hito PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito),
    -- RR-74: Dominio de estados operativos.
    CONSTRAINT ck_hito_estado CHECK (
        estado_operativo IN ('disponible', 'en restauración', 'clausurado temporalmente', 'cerrado permanentemente')
    )
);

/**
 * @brief Catálogo de categorías patrimoniales.
 * @restriction RR-13
 *
 * @details Denominación como clave natural del catálogo; la participación mínima del hito
 * se controla en clasifica.
 */
CREATE TABLE categoria (
    denominacion VARCHAR(100) NOT NULL,

    CONSTRAINT pk_categoria PRIMARY KEY (denominacion)
);

/**
 * @brief Asocia hitos y categorías.
 * @restriction RR-13
 *
 * @details Relación entre hito y categoría; PK compuesta evita repetir la clasificación. La
 * existencia de al menos una categoría por hito requiere reglas adicionales.
 */
CREATE TABLE clasifica (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    denominacion VARCHAR(100) NOT NULL,

    CONSTRAINT pk_clasifica PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, denominacion)
);

/**
 * @brief Catálogo reutilizable de coordenadas y elevación.
 * @restriction RR-78
 *
 * @details Catálogo compartido de coordenadas y elevación, reutilizable por hitos y
 * paradas. Los CHECK delimitan latitud y longitud.
 */
CREATE TABLE ubicacion_geografica (
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_ubicacion_geografica PRIMARY KEY (latitud, longitud, elevacion),
    -- RR-78: Latitud en [-90, 90].
    CONSTRAINT ck_ubicacion_geografica_latitud CHECK (latitud BETWEEN -90 AND 90),
    -- RR-78: Longitud en [-180, 180].
    CONSTRAINT ck_ubicacion_geografica_longitud CHECK (longitud BETWEEN -180 AND 180)
);

/**
 * @brief Vincula el hito con su ubicación.
 * @restriction RR-1, RR-14
 *
 * @details Coordenadas obligatorias; la PK permite una ubicación por hito. La participación
 * total se verifica fuera de esta tabla.
 */
CREATE TABLE registra (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    -- RR-1: Componentes de ubicación obligatorios.
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_registra PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
);

/**
 * @brief Catálogo reutilizable de intervalos semanales.
 * @restriction RR-76
 *
 * @details Catálogo compartido de intervalos semanales, también utilizado por FUNCIONA. Los
 * CHECK delimitan los días y exigen cierre posterior a apertura.
 */
CREATE TABLE horario (
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_horario PRIMARY KEY (dia_semana, hora_apertura, hora_cierre),
    -- RR-76: Días de la semana admitidos.
    CONSTRAINT ck_horario_dia CHECK (dia_semana IN ('lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo')),
    -- RR-76: Cierre posterior a apertura.
    CONSTRAINT ck_horario_intervalo CHECK (hora_cierre > hora_apertura)
);

/**
 * @brief Asocia el horario de apertura con el hito.
 * @restriction RR-75, RR-77
 *
 * @details Clave compuesta evita repetir un horario de un hito. La relación entre libre
 * acceso y horarios, y los solapamientos, requieren comprobaciones entre filas.
 */
CREATE TABLE abre (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_abre PRIMARY KEY (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito, dia_semana, hora_apertura, hora_cierre)
);

/**
 * @brief Relaciona el hito con un tramo.
 * @restriction RR-2, RR-79
 *
 * @details La PK permite como máximo un tramo por hito; los componentes del tramo son
 * obligatorios cuando hay asociación. Si no hay tramo no se crea fila (HU-10.1). La
 * coincidencia municipal se valida aparte.
 */
CREATE TABLE se_ubica_en (
    estado_hito VARCHAR(100) NOT NULL,
    municipio_hito VARCHAR(100) NOT NULL,
    parroquia_hito VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    -- RR-2: Clave del tramo obligatoria cuando hay asociación.
    estado_tramo VARCHAR(100) NOT NULL,
    municipio_tramo VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    numero_tramo INTEGER NOT NULL,

    CONSTRAINT pk_se_ubica_en PRIMARY KEY (estado_hito, municipio_hito, parroquia_hito, nombre_hito)
);
