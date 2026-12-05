/**
 * @file reportes-promociones.sql
 * @author Valeria Loreto
 * @brief Autoriza la consulta de RP-2 por firma.
 */
GRANT EXECUTE ON FUNCTION rutasvzla.fn_desempeno_experiencias() TO rol_comercio, rol_guia;
