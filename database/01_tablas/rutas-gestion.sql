-- ============================================================
/**
 * @file database/01_tablas/rutas-gestion.sql
 * @author Sebastián Armas
 * @brief Rutas turísticas, especializaciones, secuencia y autoría.
 * @spec SDD-MR-04
 *
 * @tables
 * 1. ruta_turistica
 * 2. ruta_fija
 * 3. ruta_dinamica
 * 4. conforma
 * 5. usa
 * 6. crea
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
 * @brief Identificación y atributos comunes de una ruta turística.
 * @restriction RR-34, RR-35, RR-106, RR-107
 *
 * @details Clave natural por municipio de origen y nombre (HU-17.1 y HU-25.1). Duración,
 * hora y dificultad admiten NULL para dinámicas; RR-107 los exige en fijas. Dificultad
 * baja/media/alta acordada el 02/12/2026, no es RR del capítulo 7. Dos hitos mínimos y
 * especialización exclusiva se comprueban en fase 03.
 */
CREATE TABLE ruta_turistica (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,
    duracion_estimada INTEGER,
    mejor_horario_inicio TIME,
    nivel_dificultad VARCHAR(30),

    CONSTRAINT pk_ruta_turistica PRIMARY KEY (nombre_estado, nombre_municipio, nombre_ruta),
    -- RR-106: Duración positiva cuando se especifica.
    CONSTRAINT ck_ruta_turistica_duracion CHECK (duracion_estimada IS NULL OR duracion_estimada > 0),
    -- Valores aprobados el 02/12/2026; null se admite (ruta dinámica).
    CONSTRAINT ck_ruta_turistica_nivel_dificultad CHECK (nivel_dificultad IN ('baja', 'media', 'alta'))
);

/**
 * @brief Especialización de ruta fija.
 * @restriction RR-35, RR-107
 *
 * @details Especialización identificada por la misma clave que ruta_turistica. Exclusividad
 * con ruta_dinamica y atributos obligatorios se comprueban aparte.
 */
CREATE TABLE ruta_fija (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,

    CONSTRAINT pk_ruta_fija PRIMARY KEY (nombre_estado, nombre_municipio, nombre_ruta)
);

/**
 * @brief Especialización de ruta dinámica y su visibilidad.
 * @restriction RR-35, RR-36, RR-106
 *
 * @details Especialización con visibilidad y preferencia de transporte obligatorias y
 * dominios cerrados. Exclusividad y autoría se verifican aparte.
 */
CREATE TABLE ruta_dinamica (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,
    visibilidad VARCHAR(30) NOT NULL,
    preferencia_transporte VARCHAR(30) NOT NULL,

    CONSTRAINT pk_ruta_dinamica PRIMARY KEY (nombre_estado, nombre_municipio, nombre_ruta),
    -- RR-106: Dominio de visibilidad.
    CONSTRAINT ck_ruta_dinamica_visibilidad CHECK (visibilidad IN ('privada', 'pública')),
    -- RR-106: Dominio de preferencia de transporte.
    CONSTRAINT ck_ruta_dinamica_preferencia CHECK (
        preferencia_transporte IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado')
    )
);

/**
 * @brief Orden de los hitos que conforman la ruta.
 * @restriction RR-34, RR-108, RR-109, RR-111
 *
 * @details Orden positivo y único dentro de CONFORMA por ruta. UNIQUE diferible permite
 * renumerar antes del commit. Numeración compartida con USA, ausencia de huecos y origen en
 * el municipio requieren reglas de fase 03; RR-111 no es CHECK por los pasos de ON UPDATE
 * CASCADE.
 */
CREATE TABLE conforma (
    estado_ruta VARCHAR(100) NOT NULL,
    municipio_ruta VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,
    estado_hito VARCHAR(100) NOT NULL,
    municipio_hito VARCHAR(100) NOT NULL,
    parroquia_hito VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    orden INTEGER NOT NULL,

    CONSTRAINT pk_conforma PRIMARY KEY (
        estado_ruta, municipio_ruta, nombre_ruta,
        estado_hito, municipio_hito, parroquia_hito, nombre_hito
    ),
    -- RR-108: Orden único dentro de CONFORMA, diferible hasta commit.
    CONSTRAINT uq_conforma_orden UNIQUE (estado_ruta, municipio_ruta, nombre_ruta, orden)
        DEFERRABLE INITIALLY DEFERRED,
    -- RR-108: Orden positivo.
    CONSTRAINT ck_conforma_orden CHECK (orden >= 1)
);

/**
 * @brief Asocia una ruta con paradas.
 * @restriction RR-108, RR-109, RR-110
 *
 * @details Relaciona paradas con la ruta; orden positivo y único dentro de USA, con UNIQUE
 * diferible. Numeración común con CONFORMA y presencia de un hito antes y después requieren
 * otras comprobaciones.
 */
CREATE TABLE usa (
    codigo_terminal VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,
    orden INTEGER NOT NULL,

    CONSTRAINT pk_usa PRIMARY KEY (codigo_terminal, nombre_estado, nombre_municipio, nombre_ruta),
    -- RR-108: Orden único dentro de USA, diferible hasta commit.
    CONSTRAINT uq_usa_orden UNIQUE (nombre_estado, nombre_municipio, nombre_ruta, orden)
        DEFERRABLE INITIALLY DEFERRED,
    -- RR-108: Orden positivo.
    CONSTRAINT ck_usa_orden CHECK (orden >= 1)
);

/**
 * @brief Identifica al visitante creador de una ruta dinámica.
 * @restriction RR-22, RR-36
 *
 * @details Un creador por ruta dinámica; cédula obligatoria. La participación total se
 * comprueba aparte.
 */
CREATE TABLE crea (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,
    -- RR-22: Identificador del visitante obligatorio.
    cedula_pasaporte VARCHAR(30) NOT NULL,

    CONSTRAINT pk_crea PRIMARY KEY (nombre_estado, nombre_municipio, nombre_ruta)
);
