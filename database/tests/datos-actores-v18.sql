-- Valeria Loreto · Datos persistentes para recorrer una segunda página en Actores.
BEGIN;
SET LOCAL search_path TO rutasvzla, pg_catalog;
DO $$
BEGIN
    IF (SELECT count(*) FROM visitante JOIN cuenta_visitante USING (cedula_pasaporte)) <= 10
       OR (SELECT count(*) FROM funcionario JOIN cuenta_funcionario USING (cedula_funcionario)
               JOIN pertenece_a USING (cedula_funcionario)) <= 10
       OR (SELECT count(DISTINCT rif_juridico) FROM comercio JOIN cuenta_comercio USING (rif_juridico)
               JOIN ubicado USING (rif_juridico) JOIN disponible USING (rif_juridico)) <= 10 THEN
        RAISE EXCEPTION 'V18 necesita una segunda página de visitantes, funcionarios y comercios con sus asociaciones';
    END IF;
END;
$$;
ROLLBACK;
