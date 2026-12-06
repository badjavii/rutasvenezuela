-- ============================================================
/**
 * @file database/01_tablas/movilidad-paradas.sql
 * @author Sebastián Armas
 * @brief Paradas, equipamiento, ubicación, tramo y horarios.
 * @spec SDD-MR-02
 *
 * @tables
 * 1. parada_transporte
 * 2. equipamiento_urbano
 * 3. se_localiza
 * 4. esta_en
 * 5. funciona
 * 6. cercana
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
 * @brief Datos de una parada de transporte.
 * @restriction RR-31, RR-32, RR-33, RR-104
 *
 * @details Código oficial del terminal (HU-16.1); CHECK de modalidad, estado, tarifa,
 * frecuencia y aforo. Adecuación baja/media/alta fue acordada el 02/12/2026, no es RR del
 * capítulo 7. Ubicación, tramo y horario mínimo se verifican aparte.
 */
CREATE TABLE parada_transporte (
    codigo_terminal VARCHAR(30) NOT NULL,
    nombre_parada VARCHAR(100) NOT NULL,
    modalidad VARCHAR(30) NOT NULL,
    tarifa_basica NUMERIC(12,2) NOT NULL,
    nivel_adecuacion VARCHAR(30) NOT NULL,
    estado_parada VARCHAR(30) NOT NULL,
    frecuencia_paso INTEGER NOT NULL,
    aforo_maximo INTEGER NOT NULL,

    CONSTRAINT pk_parada_transporte PRIMARY KEY (codigo_terminal),
    -- RR-104: Dominio de estados.
    CONSTRAINT ck_parada_transporte_estado CHECK (
        estado_parada IN ('activa', 'en mantenimiento', 'fuera de servicio')
    ),
    -- RR-104: Dominio de modalidades.
    CONSTRAINT ck_parada_transporte_modalidad CHECK (
        modalidad IN ('metro', 'autobús', 'embarcadero', 'transporte por cable')
    ),
    -- RR-104: Tarifa no negativa.
    CONSTRAINT ck_parada_transporte_tarifa CHECK (tarifa_basica >= 0),
    -- RR-104: Frecuencia positiva.
    CONSTRAINT ck_parada_transporte_frecuencia CHECK (frecuencia_paso > 0),
    -- RR-104: Aforo positivo.
    CONSTRAINT ck_parada_transporte_aforo CHECK (aforo_maximo > 0),
    -- Valores aprobados el 02/12/2026.
    CONSTRAINT ck_parada_transporte_nivel_adecuacion CHECK (nivel_adecuacion IN ('baja', 'media', 'alta'))
);

/**
 * @brief Representa equipamiento urbano del modelo relacional.
 * @restriction RR-105
 *
 * @details Atributo multivaluado; clave evita repetir tipos por parada y CHECK limita tipos
 * admitidos.
 */
CREATE TABLE equipamiento_urbano (
    codigo_terminal VARCHAR(30) NOT NULL,
    tipo_equipamiento VARCHAR(100) NOT NULL,

    CONSTRAINT pk_equipamiento_urbano PRIMARY KEY (codigo_terminal, tipo_equipamiento),
    -- RR-105: Dominio de equipamiento.
    CONSTRAINT ck_equipamiento_urbano_tipo CHECK (
        tipo_equipamiento IN ('techo o marquesina', 'iluminación nocturna', 'taquilla', 'vigilancia',
                              'estacionamiento de transferencia', 'resguardo de bicicletas')
    )
);

/**
 * @brief Representa se localiza del modelo relacional.
 * @restriction RR-20, RR-31
 *
 * @details Coordenadas obligatorias; PK limita a una ubicación por parada. Participación
 * total se verifica aparte.
 */
CREATE TABLE se_localiza (
    codigo_terminal VARCHAR(30) NOT NULL,
    -- RR-20: Componentes de ubicación obligatorios.
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_se_localiza PRIMARY KEY (codigo_terminal)
);

/**
 * @brief Asocia la parada con un tramo.
 * @restriction RR-21, RR-32
 *
 * @details Clave del tramo obligatoria; PK limita a un tramo por parada. Participación
 * total se verifica aparte.
 */
CREATE TABLE esta_en (
    codigo_terminal VARCHAR(30) NOT NULL,
    -- RR-21: Componentes de la clave territorial obligatorios.
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    numero_tramo INTEGER NOT NULL,

    CONSTRAINT pk_esta_en PRIMARY KEY (codigo_terminal)
);

/**
 * @brief Asocia la parada con intervalos de funcionamiento.
 * @restriction RR-33, RR-101
 *
 * @details Clave compuesta evita intervalos idénticos; no evita solapamientos ni garantiza
 * horario mínimo.
 */
CREATE TABLE funciona (
    codigo_terminal VARCHAR(30) NOT NULL,
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_funciona PRIMARY KEY (codigo_terminal, dia_semana, hora_apertura, hora_cierre)
);

/**
 * @brief Representa cercana del modelo relacional.
 *
 * @details Clave compuesta por terminal e hito; permite varios hitos sin repetir vínculos
 * (HU-16.1).
 */
CREATE TABLE cercana (
    codigo_terminal VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,

    CONSTRAINT pk_cercana PRIMARY KEY (
        codigo_terminal, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito
    )
);
