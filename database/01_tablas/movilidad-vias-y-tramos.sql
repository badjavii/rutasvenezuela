-- ============================================================
/**
 * @file database/01_tablas/movilidad-vias-y-tramos.sql
 * @author Sebastián Armas
 * @brief Vías, modos, tramos y conexiones.
 * @spec SDD-MR-03
 *
 * @tables
 * 1. via
 * 2. via_modo
 * 3. tramo
 * 4. conecta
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
 * @brief Vía identificada por territorio y nombre.
 * @restriction RR-29, RR-30, RR-102
 *
 * @details Clave natural por estado, municipio y nombre (HU-15.1). Los CHECK delimitan tipo
 * y estado; el mínimo de tramos y modos requiere reglas diferidas.
 */
CREATE TABLE via (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    tipo_via VARCHAR(30) NOT NULL,
    condicion_terreno VARCHAR(100) NOT NULL,
    estado_via VARCHAR(30) NOT NULL,

    CONSTRAINT pk_via PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via),
    -- RR-102: Dominio de tipos de vía.
    CONSTRAINT ck_via_tipo CHECK (
        tipo_via IN ('calle', 'avenida', 'bulevar', 'caminería', 'sendero', 'puente', 'otro')
    ),
    -- RR-102: Dominio de estados de vía.
    CONSTRAINT ck_via_estado CHECK (
        estado_via IN ('habilitada', 'cierre total por mantenimiento')
    )
);

/**
 * @brief Modos de movilidad habilitados para una vía.
 * @restriction RR-30, RR-102
 *
 * @details Normaliza los modos multivaluados; clave compuesta evita repeticiones y CHECK
 * limita el dominio. La existencia de al menos un modo se verifica en fase 03.
 */
CREATE TABLE via_modo (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    modo VARCHAR(30) NOT NULL,

    CONSTRAINT pk_via_modo PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via, modo),
    -- RR-102: Dominio de modos permitidos.
    CONSTRAINT ck_via_modo_modo CHECK (
        modo IN ('a pie', 'bicicleta', 'transporte público', 'vehículo adaptado')
    )
);

/**
 * @brief Tramo individual de una vía.
 * @restriction RR-29
 *
 * @details Entidad débil identificada por vía y número; el mismo número puede aparecer en
 * vías distintas. La participación mínima de la vía se verifica en fase 03.
 */
CREATE TABLE tramo (
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    numero_tramo INTEGER NOT NULL,
    tiene_escalinata BOOLEAN NOT NULL,
    tiene_desnivel BOOLEAN NOT NULL,

    CONSTRAINT pk_tramo PRIMARY KEY (nombre_estado, nombre_municipio, nombre_via, numero_tramo)
);

/**
 * @brief Conexión entre dos tramos.
 * @restriction RR-103
 *
 * @details Interrelación recursiva de tramos; CHECK impide conectar un tramo consigo mismo.
 * Se guarda una conexión y se lee en ambos sentidos según la sección 8; la PK no impide por
 * sí sola el vínculo inverso.
 */
CREATE TABLE conecta (
    estado_origen VARCHAR(100) NOT NULL,
    municipio_origen VARCHAR(100) NOT NULL,
    via_origen VARCHAR(100) NOT NULL,
    tramo_origen INTEGER NOT NULL,
    estado_destino VARCHAR(100) NOT NULL,
    municipio_destino VARCHAR(100) NOT NULL,
    via_destino VARCHAR(100) NOT NULL,
    tramo_destino INTEGER NOT NULL,

    CONSTRAINT pk_conecta PRIMARY KEY (
        estado_origen, municipio_origen, via_origen, tramo_origen,
        estado_destino, municipio_destino, via_destino, tramo_destino
    ),
    -- RR-103: El tramo origen y destino deben ser distintos.
    CONSTRAINT ck_conecta_distintos CHECK (
        (estado_origen, municipio_origen, via_origen, tramo_origen)
        <> (estado_destino, municipio_destino, via_destino, tramo_destino)
    )
);
