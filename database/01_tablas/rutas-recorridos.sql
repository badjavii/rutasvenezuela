-- ============================================================
/**
 * @file database/01_tablas/rutas-recorridos.sql
 * @author Sebastián Armas
 * @brief Recorridos, visitantes, rutas seguidas y pasos por hitos.
 * @spec SDD-MR-05
 *
 * @tables
 * 1. recorrido
 * 2. realiza
 * 3. sobre
 * 4. transita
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
 * @brief Registro de inicio, fin y estado del recorrido.
 * @restriction RR-44, RR-45, RR-113
 *
 * @details Identificador generado por el gestor (HU-21). CHECK exige fin y estado
 * simultáneamente presentes o ausentes; estado terminado completado o abandonado, y fin
 * posterior al inicio. Visitante y ruta se verifican en otras relaciones.
 */
CREATE TABLE recorrido (
    id_recorrido INTEGER GENERATED ALWAYS AS IDENTITY,
    fecha_hora_inicio TIMESTAMP NOT NULL,
    fecha_hora_fin TIMESTAMP,
    estado_recorrido VARCHAR(30),

    CONSTRAINT pk_recorrido PRIMARY KEY (id_recorrido),
    -- RR-113: Fin y estado simultáneamente presentes o ausentes.
    CONSTRAINT ck_recorrido_terminado CHECK ((fecha_hora_fin IS NULL) = (estado_recorrido IS NULL)),
    -- RR-113: Estados de recorrido terminado.
    CONSTRAINT ck_recorrido_estado CHECK (estado_recorrido IN ('completado', 'abandonado')),
    -- RR-113: Fin posterior a inicio cuando existe.
    CONSTRAINT ck_recorrido_fin_posterior CHECK (fecha_hora_fin > fecha_hora_inicio)
);

/**
 * @brief Identifica al visitante que realiza el recorrido.
 * @restriction RR-27, RR-44
 *
 * @details Un visitante por recorrido; cédula obligatoria. La participación total se
 * verifica aparte.
 */
CREATE TABLE realiza (
    id_recorrido INTEGER NOT NULL,
    -- RR-27: Identificador del visitante obligatorio.
    cedula_pasaporte VARCHAR(30) NOT NULL,

    CONSTRAINT pk_realiza PRIMARY KEY (id_recorrido)
);

/**
 * @brief Asocia el recorrido con la ruta seguida.
 * @restriction RR-28, RR-45, RR-112
 *
 * @details Una ruta por recorrido; clave territorial obligatoria. La visibilidad y
 * propiedad de rutas dinámicas requieren comprobaciones adicionales.
 */
CREATE TABLE sobre (
    id_recorrido INTEGER NOT NULL,
    -- RR-28: Componentes de la clave territorial obligatorios.
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,

    CONSTRAINT pk_sobre PRIMARY KEY (id_recorrido)
);

/**
 * @brief Registra el paso por un hito durante el recorrido.
 * @restriction RR-114, RR-115
 *
 * @details Registra el paso por un hito y su fecha/hora. La clave evita repetir el hito
 * dentro del recorrido; pertenencia a la ruta, intervalo temporal y recorrido completo
 * requieren reglas entre relaciones.
 */
CREATE TABLE transita (
    id_recorrido INTEGER NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,
    fecha_hora_paso TIMESTAMP NOT NULL,

    CONSTRAINT pk_transita PRIMARY KEY (
        id_recorrido, nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito
    )
);
