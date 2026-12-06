-- ============================================================
/**
 * @file database/01_tablas/actores-comercios.sql
 * @author Valeria Loreto
 * @brief Comercios, cuentas lógicas, ubicación y disponibilidad.
 * @spec SDD-AC-02
 *
 * @tables
 * 1. comercio
 * 2. cuenta_comercio
 * 3. ubicado
 * 4. disponible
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
 * @brief Identificación y atributos del comercio.
 * @restriction RR-60, RR-63, RR-66, RR-67, RR-121
 *
 * @details El RIF identifica al comercio; razón social obligatoria y única. Los CHECK
 * limitan categoría y aforo. Cuenta, ubicación y horarios mínimos se comprueban entre
 * relaciones.
 *
 * @security La cuenta bancaria es información sensible.
 */
CREATE TABLE comercio (
    rif_juridico VARCHAR(30) NOT NULL,
    -- RR-60: Razón social obligatoria.
    razon_social VARCHAR(100) NOT NULL,
    categoria_comercial VARCHAR(30) NOT NULL,
    aforo INTEGER NOT NULL,
    permiso_sanitario VARCHAR(100) NOT NULL,
    cuenta_bancaria VARCHAR(30) NOT NULL,

    CONSTRAINT pk_comercio PRIMARY KEY (rif_juridico),
    -- RR-60: Unicidad de la razón social como clave alterna.
    CONSTRAINT uq_comercio_razon_social UNIQUE (razon_social),
    -- RR-121: Dominio de categorías comerciales.
    CONSTRAINT ck_comercio_categoria CHECK (
        categoria_comercial IN ('gastronómico', 'sanitario', 'alquiler de equipos')
    ),
    -- RR-121: Aforo estrictamente positivo.
    CONSTRAINT ck_comercio_aforo CHECK (aforo > 0)
);

/**
 * @brief Asocia la cuenta lógica con el actor comercio.
 * @restriction RR-47, RR-63, RR-61
 *
 * @details La PK limita a una cuenta por comercio; NOT NULL y UNIQUE impiden reutilizar la
 * cuenta en esta relación. La participación total y exclusividad global se verifican
 * aparte.
 */
CREATE TABLE cuenta_comercio (
    rif_juridico VARCHAR(30) NOT NULL,
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_cuenta_comercio PRIMARY KEY (rif_juridico),
    CONSTRAINT uq_cuenta_comercio_cuenta UNIQUE (id_cuenta)
);

/**
 * @brief Ubicación asociada al comercio.
 * @restriction RR-48, RR-66
 *
 * @details Las coordenadas son obligatorias y la PK admite como máximo una ubicación por
 * comercio. La existencia se comprueba mediante FK y reglas.
 */
CREATE TABLE ubicado (
    rif_juridico VARCHAR(30) NOT NULL,
    latitud NUMERIC(9,6) NOT NULL,
    longitud NUMERIC(9,6) NOT NULL,
    elevacion NUMERIC(10,2) NOT NULL,

    CONSTRAINT pk_ubicado PRIMARY KEY (rif_juridico)
);

/**
 * @brief Horarios de disponibilidad del comercio.
 * @restriction RR-67, RR-119
 *
 * @details La clave compuesta evita intervalos idénticos; no impide solapamientos ni exige
 * un horario mínimo.
 */
CREATE TABLE disponible (
    rif_juridico VARCHAR(30) NOT NULL,
    dia_semana VARCHAR(30) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,

    CONSTRAINT pk_disponible PRIMARY KEY (rif_juridico, dia_semana, hora_apertura, hora_cierre)
);
