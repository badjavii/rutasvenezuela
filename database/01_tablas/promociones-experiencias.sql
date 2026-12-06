-- ============================================================
/**
 * @file database/01_tablas/promociones-experiencias.sql
 * @author Valeria Loreto
 * @brief Experiencias, promotores, guías, rutas y destinos incluidos.
 * @spec SDD-AC-04
 *
 * @tables
 * 1. experiencia_turistica
 * 2. promueve
 * 3. dirige
 * 4. transcurre
 * 5. incluye
 * 6. incluye_comercio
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
 * @brief Define la oferta turística y sus condiciones de vigencia.
 * @restriction RR-69, RR-70, RR-71, RR-122, RR-123, RR-124
 *
 * @details Clave natural por título y activación. Los CHECK exigen vencimiento posterior,
 * cupo mínimo, precio positivo distinto de NaN y descuento entre 0 y 100. Código
 * promocional opcional; las participaciones mínimas requieren otras relaciones.
 */
CREATE TABLE experiencia_turistica (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    descripcion text NOT NULL,
    precio_total numeric(12,2) NOT NULL,
    cupo_maximo integer NOT NULL,
    porcentaje_descuento numeric(10,2) NOT NULL,
    fecha_vencimiento date NOT NULL,
    codigo_promocional varchar(30),
    CONSTRAINT pk_experiencia_turistica PRIMARY KEY (titulo, fecha_activacion),
    -- RR-122: Vencimiento posterior a activación.
    CONSTRAINT ck_experiencia_fechas CHECK (fecha_vencimiento > fecha_activacion),
    -- RR-122: Cupo mínimo de una persona.
    CONSTRAINT ck_experiencia_cupo CHECK (cupo_maximo >= 1),
    -- RR-123: Precio positivo y distinto de NaN.
    CONSTRAINT ck_experiencia_precio CHECK (precio_total > 0 AND precio_total <> 'NaN'::numeric),
    -- RR-123: Descuento entre 0 y 100.
    CONSTRAINT ck_experiencia_descuento CHECK (porcentaje_descuento BETWEEN 0 AND 100)
);

/**
 * @brief Identifica el comercio promotor.
 * @restriction RR-52, RR-69
 *
 * @details Un comercio por experiencia, con RIF obligatorio. FK y reglas completan
 * existencia y participación total.
 */
CREATE TABLE promueve (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    rif_juridico varchar(30) NOT NULL,
    CONSTRAINT pk_promueve PRIMARY KEY (titulo, fecha_activacion)
);

/**
 * @brief Identifica al guía que dirige la experiencia.
 * @restriction RR-53, RR-70
 *
 * @details Un guía por experiencia; RTN y licencia obligatorios. FK y reglas completan
 * existencia y participación total.
 */
CREATE TABLE dirige (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    rtn varchar(30) NOT NULL,
    codigo_licencia varchar(30) NOT NULL,
    CONSTRAINT pk_dirige PRIMARY KEY (titulo, fecha_activacion)
);

/**
 * @brief Identifica la ruta de la experiencia.
 * @restriction RR-54, RR-71, RR-126
 *
 * @details Una ruta por experiencia, con clave territorial obligatoria. La especialización
 * fija o visibilidad pública de la ruta dinámica se comprueba aparte.
 */
CREATE TABLE transcurre (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    nombre_estado varchar(100) NOT NULL,
    nombre_municipio varchar(100) NOT NULL,
    nombre_ruta varchar(100) NOT NULL,
    CONSTRAINT pk_transcurre PRIMARY KEY (titulo, fecha_activacion)
);

/**
 * @brief Asocia los hitos incluidos en la experiencia.
 * @restriction RR-124, RR-125, RR-133
 *
 * @details Clave compuesta evita repetir el hito en una experiencia. El hito debe formar
 * parte de la ruta asociada; la participación mínima y compatibilidad de reservas se
 * validan aparte.
 */
CREATE TABLE incluye (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    nombre_estado varchar(100) NOT NULL,
    nombre_municipio varchar(100) NOT NULL,
    nombre_parroquia varchar(100) NOT NULL,
    nombre_hito varchar(100) NOT NULL,
    CONSTRAINT pk_incluye PRIMARY KEY (titulo, fecha_activacion, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito)
);

/**
 * @brief Asocia los comercios incluidos en la experiencia.
 * @restriction RR-124, RR-133
 *
 * @details Clave compuesta evita repetir el comercio por experiencia. La inclusión mínima y
 * compatibilidad de reservas requieren reglas entre relaciones.
 */
CREATE TABLE incluye_comercio (
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL,
    rif_juridico varchar(30) NOT NULL,
    CONSTRAINT pk_incluye_comercio PRIMARY KEY (titulo, fecha_activacion, rif_juridico)
);
