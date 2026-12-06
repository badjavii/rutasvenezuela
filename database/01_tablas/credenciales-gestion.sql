-- ============================================================
/**
 * @file database/01_tablas/credenciales-gestion.sql
 * @author Valeria Loreto
 * @brief Credenciales digitales, adquisición, destinos, experiencias y validación.
 * @spec SDD-AC-03
 *
 * @tables
 * 1. credencial_digital
 * 2. adquiere
 * 3. ampara
 * 4. reserva_hito
 * 5. reserva_comercio
 * 6. valida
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
 * @brief Registra una credencial digital y su reserva.
 * @restriction RR-72, RR-73, RR-127, RR-128, RR-131, RR-132
 *
 * @details Código propio; CHECK de monto no negativo y distinto de NaN, beneficiarios y
 * estados. Participación, vigencia y horario requieren otras relaciones y reglas.
 */
CREATE TABLE credencial_digital (
    codigo_credencial varchar(30) CONSTRAINT pk_credencial_digital PRIMARY KEY,
    fecha_hora_programada timestamp NOT NULL,
    monto_abonado numeric(12,2) NOT NULL,
    cantidad_beneficiarios integer NOT NULL,
    estado_credencial varchar(30) NOT NULL,
    -- RR-127: Monto no negativo; se excluye NaN.
    CONSTRAINT ck_credencial_monto CHECK (monto_abonado >= 0 AND monto_abonado <> 'NaN'::numeric),
    -- RR-127: Al menos un beneficiario.
    CONSTRAINT ck_credencial_beneficiarios CHECK (cantidad_beneficiarios >= 1),
    -- RR-127: Dominio de estados.
    CONSTRAINT ck_credencial_estado CHECK (estado_credencial IN ('emitido','canjeado','cancelado','vencido'))
);

/**
 * @brief Identifica al visitante adquirente.
 * @restriction RR-55, RR-72
 *
 * @details PK por credencial; el adquirente es obligatorio. La participación total se
 * comprueba aparte.
 */
CREATE TABLE adquiere (
    codigo_credencial varchar(30) CONSTRAINT pk_adquiere PRIMARY KEY,
    cedula_pasaporte varchar(30) NOT NULL
);

/**
 * @brief Vincula una credencial con su experiencia.
 * @restriction RR-56, RR-133, RR-134
 *
 * @details PK por credencial; título y activación son obligatorios en la asociación.
 * Destino incluido, cupo y vigencia requieren comprobaciones entre relaciones.
 */
CREATE TABLE ampara (
    codigo_credencial varchar(30) CONSTRAINT pk_ampara PRIMARY KEY,
    titulo varchar(100) NOT NULL,
    fecha_activacion date NOT NULL
);

/**
 * @brief Facilita la búsqueda de credenciales por experiencia.
 * @details Índice B-tree no único; no impone unicidad a las columnas indexadas.
 */
CREATE INDEX ix_ampara_experiencia ON ampara (titulo, fecha_activacion);

/**
 * @brief Identifica el hito reservado.
 * @restriction RR-57, RR-128, RR-132, RR-133
 *
 * @details La clave territorial es obligatoria; la PK limita a un hito por credencial.
 * Exclusividad con reserva_comercio y horario se verifican aparte.
 */
CREATE TABLE reserva_hito (
    codigo_credencial varchar(30) CONSTRAINT pk_reserva_hito PRIMARY KEY,
    nombre_estado varchar(100) NOT NULL, nombre_municipio varchar(100) NOT NULL,
    nombre_parroquia varchar(100) NOT NULL, nombre_hito varchar(100) NOT NULL
);

/**
 * @brief Identifica el comercio reservado.
 * @restriction RR-58, RR-128, RR-130, RR-132, RR-133
 *
 * @details El RIF es obligatorio; la PK limita a un comercio por credencial. Exclusividad,
 * validador y horario se verifican aparte.
 */
CREATE TABLE reserva_comercio (
    codigo_credencial varchar(30) CONSTRAINT pk_reserva_comercio PRIMARY KEY,
    rif_juridico varchar(30) NOT NULL
);

/**
 * @brief Identifica la cuenta validadora.
 * @restriction RR-59, RR-73, RR-129, RR-130
 *
 * @details La PK limita a una cuenta por credencial; su identificador es obligatorio. El
 * actor guía o comercio y coincidencia con el comercio reservado requieren reglas
 * adicionales.
 */
CREATE TABLE valida (
    codigo_credencial varchar(30) CONSTRAINT pk_valida PRIMARY KEY,
    id_cuenta integer NOT NULL
);

/**
 * @brief Facilita la búsqueda de credenciales por visitante.
 * @details Índice B-tree no único; no impone unicidad a las columnas indexadas.
 */
CREATE INDEX ix_adquiere_visitante ON adquiere (cedula_pasaporte);
