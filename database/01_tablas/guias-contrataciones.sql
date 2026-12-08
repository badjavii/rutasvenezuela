-- ============================================================
/**
 * @file database/01_tablas/guias-contrataciones.sql
 * @author Sebastián Armas
 * @brief Guías profesionales, idiomas, especialidades, zonas y contratación.
 * @spec SDD-MR-01
 *
 * @tables
 * 1. guia
 * 2. cuenta_guia
 * 3. guia_idioma
 * 4. guia_especialidad
 * 5. trabaja
 * 6. sirve
 * 7. contratacion
 * 8. contrata_visitante
 * 9. contrata_guia
 * 10. contrata_ruta
 *
 * @note Las claves foráneas se incorporan en la fase 02.
 * Las comprobaciones entre relaciones se completan en la fase 03.
 * Los privilegios se definen en la fase 04.
 */
-- ============================================================

/**
 * @brief Configura la ruta de búsqueda para la sesión de construcción.
 * @details Prioriza rutasvzla, seguido de public y extensions para los objetos compartidos
 * y de extensiones.
 * @note PostgreSQL conserva sus reglas implícitas para pg_catalog y pg_temp.
 * @warning Restringir CREATE en los esquemas de búsqueda a roles de confianza.
 */
SET search_path TO rutasvzla, public, extensions;

/**
 * @brief Identificación profesional mediante RTN y licencia.
 * @restriction RR-37, RR-38, RR-39, RR-40, RR-116
 *
 * @details RTN y licencia identifican al guía (HU-29.1); CHECK de trayectoria y tarifa.
 * Cuenta, idiomas, especialidades y zonas mínimas se verifican aparte.
 */
CREATE TABLE guia (
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    acreditacion VARCHAR(100) NOT NULL,
    anios_trayectoria INTEGER NOT NULL,
    tarifa_horaria NUMERIC(12,2) NOT NULL,

    CONSTRAINT pk_guia PRIMARY KEY (rtn, codigo_licencia),
    -- RR-116: Trayectoria no negativa.
    CONSTRAINT ck_guia_trayectoria CHECK (anios_trayectoria >= 0),
    -- RR-116: Tarifa positiva.
    CONSTRAINT ck_guia_tarifa CHECK (tarifa_horaria > 0)
);

/**
 * @brief Asocia la cuenta lógica con el actor guia.
 * @restriction RR-23, RR-37, RR-61
 *
 * @details PK por RTN y licencia; cuenta obligatoria y única en la relación. Participación
 * total y exclusividad global requieren reglas adicionales.
 */
CREATE TABLE cuenta_guia (
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    -- RR-23: Identificador de cuenta obligatorio.
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_cuenta_guia PRIMARY KEY (rtn, codigo_licencia),
    -- RR-23: Unicidad de cuenta en la relación.
    CONSTRAINT uq_cuenta_guia_cuenta UNIQUE (id_cuenta)
);

/**
 * @brief Representa guia idioma del modelo relacional.
 * @restriction RR-38
 *
 * @details Normaliza el atributo multivaluado; PK evita repetir un idioma por guía.
 * Participación mínima en fase 03.
 */
CREATE TABLE guia_idioma (
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    idioma VARCHAR(100) NOT NULL,

    CONSTRAINT pk_guia_idioma PRIMARY KEY (rtn, codigo_licencia, idioma)
);

/**
 * @brief Representa guia especialidad del modelo relacional.
 * @restriction RR-39
 *
 * @details Normaliza especialidades; PK evita repetirlas por guía. Participación mínima en
 * fase 03.
 */
CREATE TABLE guia_especialidad (
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    especialidad VARCHAR(100) NOT NULL,

    CONSTRAINT pk_guia_especialidad PRIMARY KEY (rtn, codigo_licencia, especialidad)
);

/**
 * @brief Representa trabaja del modelo relacional.
 * @restriction RR-40, RR-117
 *
 * @details PK por guía y municipio; admite varias zonas. Participación mínima y adscripción
 * se verifican aparte.
 */
CREATE TABLE trabaja (
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,

    CONSTRAINT pk_trabaja PRIMARY KEY (rtn, codigo_licencia, nombre_estado, nombre_municipio)
);

/**
 * @brief Representa sirve del modelo relacional.
 * @restriction RR-117, RR-118
 *
 * @details PK por guía y ruta; evita duplicar adscripción (HU-28). Competencia municipal y
 * relación con contrataciones requieren comprobaciones adicionales.
 */
CREATE TABLE sirve (
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,

    CONSTRAINT pk_sirve PRIMARY KEY (rtn, codigo_licencia, nombre_estado, nombre_municipio, nombre_ruta)
);

/**
 * @brief Registro de contratación de guía.
 * @restriction RR-41, RR-42, RR-43, RR-118
 *
 * @details El gestor genera el número; la fecha corresponde al día del recorrido acompañado
 * (VA-3, sección 8). Visitante, guía y ruta fija se exigen en otras relaciones.
 */
CREATE TABLE contratacion (
    nro_contratacion INTEGER GENERATED ALWAYS AS IDENTITY,
    fecha_contratacion DATE NOT NULL,

    CONSTRAINT pk_contratacion PRIMARY KEY (nro_contratacion)
);

/**
 * @brief Representa contrata visitante del modelo relacional.
 * @restriction RR-24, RR-41
 *
 * @details Un visitante por contratación; cédula obligatoria. Participación total se
 * comprueba aparte.
 */
CREATE TABLE contrata_visitante (
    nro_contratacion INTEGER NOT NULL,
    -- RR-24: Identificador del visitante obligatorio.
    cedula_pasaporte VARCHAR(30) NOT NULL,

    CONSTRAINT pk_contrata_visitante PRIMARY KEY (nro_contratacion)
);

/**
 * @brief Representa contrata guia del modelo relacional.
 * @restriction RR-25, RR-42, RR-118
 *
 * @details RTN y licencia obligatorios; un guía por contratación. Adscripción a la ruta se
 * verifica aparte.
 */
CREATE TABLE contrata_guia (
    nro_contratacion INTEGER NOT NULL,
    -- RR-25: Identidad del guía obligatoria.
    rtn VARCHAR(30) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,

    CONSTRAINT pk_contrata_guia PRIMARY KEY (nro_contratacion)
);

/**
 * @brief Representa contrata ruta del modelo relacional.
 * @restriction RR-26, RR-43, RR-118
 *
 * @details Clave de ruta obligatoria; una por contratación. Especialización fija y
 * adscripción requieren FK y reglas.
 */
CREATE TABLE contrata_ruta (
    nro_contratacion INTEGER NOT NULL,
    -- RR-26: Componentes de la clave territorial obligatorios.
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,

    CONSTRAINT pk_contrata_ruta PRIMARY KEY (nro_contratacion)
);
