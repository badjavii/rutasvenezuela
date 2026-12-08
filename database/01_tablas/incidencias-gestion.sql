-- ============================================================
/**
 * @file database/01_tablas/incidencias-gestion.sql
 * @author Javier Otero
 * @brief Incidencias, generación, afectados, verificación, prórrogas y cierre.
 * @spec SDD-TP-02
 *
 * @tables
 * 1. incidencia
 * 2. genera
 * 3. afecta_hito
 * 4. afecta_tramo
 * 5. verifica
 * 6. prorroga
 * 7. cierra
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
 * @brief Reporte, severidad, estado y plazos de resolución.
 * @restriction RR-18, RR-83, RR-84, RR-87, RR-88, RR-89, RR-91, RR-93
 *
 * @details Número generado por el gestor; CHECK de dominios, coherencia fecha de
 * cierre/estado y fechas de calendario. Afectados, generación, verificación, cierre y
 * vigencia dependen de otras relaciones.
 */
CREATE TABLE incidencia (
    numero_reporte INTEGER GENERATED ALWAYS AS IDENTITY NOT NULL,
    fecha_hora_deteccion TIMESTAMP NOT NULL,
    nivel_severidad VARCHAR(30) NOT NULL,
    narrativa_evento TEXT NOT NULL,
    estado_operativo VARCHAR(30) NOT NULL,
    fecha_estimada_resolucion DATE NOT NULL,
    fecha_cierre DATE,

    CONSTRAINT pk_incidencia PRIMARY KEY (numero_reporte),
    -- RR-83: Dominio de severidades.
    CONSTRAINT ck_incidencia_severidad CHECK (nivel_severidad IN ('bajo', 'medio', 'crítico')),
    -- RR-83: Dominio de estados operativos.
    CONSTRAINT ck_incidencia_estado CHECK (estado_operativo IN ('preliminar', 'activa', 'descartada', 'vencida', 'resuelta')),
    -- RR-89: Fecha de cierre presente si y solo si está resuelta.
    CONSTRAINT ck_incidencia_cierre CHECK ((fecha_cierre IS NOT NULL) = (estado_operativo = 'resuelta')),
    -- RR-93: Plazos no anteriores a la fecha de detección.
    CONSTRAINT ck_incidencia_fechas CHECK (fecha_estimada_resolucion >= fecha_hora_deteccion::date AND (fecha_cierre IS NULL OR fecha_cierre >= fecha_hora_deteccion::date))
);

/**
 * @brief Identifica la cuenta generadora de la incidencia.
 * @restriction RR-5, RR-18, RR-86, RR-87, RR-88
 *
 * @details Un generador por reporte; id de cuenta obligatorio. Actor permitido y
 * condiciones de verificación se validan aparte.
 */
CREATE TABLE genera (
    numero_reporte INTEGER NOT NULL,
    id_cuenta INTEGER NOT NULL,

    CONSTRAINT pk_genera PRIMARY KEY (numero_reporte)
);

/**
 * @brief Identifica el hito afectado.
 * @restriction RR-6, RR-84
 *
 * @details Clave territorial obligatoria; un hito por reporte. Exclusividad con
 * afecta_tramo requiere comprobación adicional.
 */
CREATE TABLE afecta_hito (
    numero_reporte INTEGER NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_parroquia VARCHAR(100) NOT NULL,
    nombre_hito VARCHAR(100) NOT NULL,

    CONSTRAINT pk_afecta_hito PRIMARY KEY (numero_reporte)
);

/**
 * @brief Relaciona la incidencia con los tramos afectados.
 * @restriction RR-84, RR-85
 *
 * @details Clave compuesta permite varios tramos sin duplicar el mismo tramo por reporte.
 * Conectividad y exclusividad se verifican aparte.
 */
CREATE TABLE afecta_tramo (
    numero_reporte INTEGER NOT NULL,
    nombre_estado VARCHAR(100) NOT NULL,
    nombre_municipio VARCHAR(100) NOT NULL,
    nombre_via VARCHAR(100) NOT NULL,
    numero_tramo INTEGER NOT NULL,

    CONSTRAINT pk_afecta_tramo PRIMARY KEY (numero_reporte, nombre_estado, nombre_municipio, nombre_via, numero_tramo)
);

/**
 * @brief Identifica al funcionario que verifica una incidencia.
 * @restriction RR-7, RR-87, RR-88
 *
 * @details Un verificador por reporte; cédula obligatoria. Condiciones de estado y actor
 * generador se comprueban aparte.
 */
CREATE TABLE verifica (
    numero_reporte INTEGER NOT NULL,
    cedula_funcionario VARCHAR(30) NOT NULL,

    CONSTRAINT pk_verifica PRIMARY KEY (numero_reporte)
);

/**
 * @brief Registra extensiones justificadas del plazo.
 * @restriction RR-91, RR-92
 *
 * @details La clave distingue nuevas fechas por reporte; justificación obligatoria. Plazo,
 * estado y vigencia se comprueban aparte.
 */
CREATE TABLE prorroga (
    numero_reporte INTEGER NOT NULL,
    nueva_fecha DATE NOT NULL,
    justificacion TEXT NOT NULL,

    CONSTRAINT pk_prorroga PRIMARY KEY (numero_reporte, nueva_fecha)
);

/**
 * @brief Identifica al funcionario responsable del cierre.
 * @restriction RR-8, RR-89, RR-90
 *
 * @details Un cierre por reporte; cédula obligatoria. Coherencia con estado y competencia
 * territorial se verifican aparte.
 */
CREATE TABLE cierra (
    numero_reporte INTEGER NOT NULL,
    cedula_funcionario VARCHAR(30) NOT NULL,

    CONSTRAINT pk_cierra PRIMARY KEY (numero_reporte)
);
