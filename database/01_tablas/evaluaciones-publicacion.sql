-- ============================================================
/**
 * @file database/01_tablas/evaluaciones-publicacion.sql
 * @author Javier Otero
 * @brief Evaluaciones, recorrido de respaldo y destino valorado.
 * @spec SDD-TP-01
 *
 * @tables
 * 1. evaluacion_experiencia
 * 2. respaldada_por
 * 3. evalua_hito
 * 4. evalua_ruta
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
 * @brief Valoración de experiencia y seguridad con opinión y marca de verificación.
 * @restriction RR-19, RR-94, RR-95, RR-98, RR-99
 *
 * @details Código propio; ambas puntuaciones de 1 a 5. Fecha de emisión, marca de
 * verificación y destino dependen de otras relaciones.
 */
CREATE TABLE evaluacion_experiencia (
    codigo_resena VARCHAR(30) NOT NULL,
    calificacion INTEGER NOT NULL,
    indice_seguridad INTEGER NOT NULL,
    opinion_textual TEXT NOT NULL,
    fecha_emision DATE NOT NULL,
    recorrido_verificado BOOLEAN NOT NULL,

    CONSTRAINT pk_evaluacion_experiencia PRIMARY KEY (codigo_resena),
    -- RR-94: Ambas puntuaciones entre 1 y 5.
    CONSTRAINT ck_evaluacion_experiencia_calificacion CHECK (calificacion BETWEEN 1 AND 5 AND indice_seguridad BETWEEN 1 AND 5)
);

/**
 * @brief Vincula la evaluación con el recorrido que la respalda.
 * @restriction RR-9, RR-19, RR-96, RR-97, RR-98, RR-99, RR-100
 *
 * @details Un recorrido por reseña; identificador obligatorio. Finalización, pertenencia y
 * ausencia de duplicados requieren reglas adicionales.
 */
CREATE TABLE respaldada_por (
    codigo_resena VARCHAR(30) NOT NULL,
    id_recorrido INTEGER NOT NULL,

    CONSTRAINT pk_respaldada_por PRIMARY KEY (codigo_resena)
);

/**
 * @brief Identifica el hito evaluado.
 * @restriction RR-10, RR-95, RR-97, RR-100
 *
 * @details Clave territorial obligatoria; un hito por reseña. Exclusividad con evalua_ruta
 * y paso efectivo por el hito se comprueban aparte.
 */
CREATE TABLE evalua_hito (
    codigo_resena VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,

    CONSTRAINT pk_evalua_hito PRIMARY KEY (codigo_resena)
);

/**
 * @brief Identifica la ruta evaluada.
 * @restriction RR-11, RR-95, RR-96, RR-100
 *
 * @details Clave de ruta obligatoria; una ruta por reseña. Finalización, coincidencia y
 * exclusividad se comprueban aparte.
 */
CREATE TABLE evalua_ruta (
    codigo_resena VARCHAR(30) NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_ruta VARCHAR(100) NOT NULL,

    CONSTRAINT pk_evalua_ruta PRIMARY KEY (codigo_resena)
);
