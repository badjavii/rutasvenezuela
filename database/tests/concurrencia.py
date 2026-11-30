"""Pruebas de concurrencia READ COMMITTED; PostgreSQL 17 desechable."""
import os
import subprocess
import time

if os.environ.get("RV_CONCURRENCY_TEST") != "1":
    raise SystemExit("Solo ejecutar en una base desechable de pruebas.")
url = os.environ["DATABASE_URL"]
prefix = "SET ROLE rv_owner; SET search_path TO rutasvzla, pg_catalog;"
cmd = ["psql", "-X", "-qAt", "-v", "ON_ERROR_STOP=1", url]


def query(sql):
    result = subprocess.run(cmd + ["-c", sql], capture_output=True, text=True, timeout=15)
    if result.returncode:
        raise AssertionError(result.stderr)
    return result.stdout.strip()


def wait_for(app, predicate):
    for _ in range(100):
        if query(f"SELECT count(*) FROM pg_stat_activity WHERE application_name='{app}' AND {predicate};") == "1":
            return
        time.sleep(0.1)
    raise AssertionError(f"No se observó el estado esperado para {app}: {predicate}")


def race(label, sql_a, sql_b, expected_error=None):
    """A mantiene su transacción; B debe esperar un bloqueo real."""
    app_a, app_b = f"rv-test-{label}-a", f"rv-test-{label}-b"
    a = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, text=True,
                         env={**os.environ, "PGAPPNAME": app_a})
    b = None
    try:
        a.stdin.write(prefix + "BEGIN ISOLATION LEVEL READ COMMITTED;" + sql_a + ";\nSELECT 'ready';\n")
        a.stdin.flush()
        wait_for(app_a, "state='idle in transaction' AND query LIKE '%ready%'")
        b = subprocess.Popen(cmd + ["-c", prefix + "BEGIN ISOLATION LEVEL READ COMMITTED;" + sql_b + ";COMMIT;"],
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
                             env={**os.environ, "PGAPPNAME": app_b})
        wait_for(app_b, "wait_event_type='Lock'")
        a.stdin.write("COMMIT;\n\\q\n")
        a.stdin.flush()
        a.stdin.close()
        a.stdin = None
        _, err_a = a.communicate(timeout=15)
        assert a.returncode == 0, err_a
        _, err_b = b.communicate(timeout=15)
        if expected_error:
            assert b.returncode != 0 and expected_error in err_b, err_b
        else:
            assert b.returncode == 0, err_b
    finally:
        for proc in (a, b):
            if proc is not None and proc.poll() is None:
                proc.kill()
                proc.communicate()


setup = """
BEGIN;
INSERT INTO estado VALUES ('Test concurrencia J');
INSERT INTO municipio VALUES ('Test concurrencia J','A'),('Test concurrencia J','B');
INSERT INTO parroquia VALUES ('Test concurrencia J','A','P');
INSERT INTO hito VALUES ('Test concurrencia J','A','P','H','Prueba',true,'disponible',NULL);
INSERT INTO categoria VALUES ('Cat concurrencia A'),('Cat concurrencia B');
INSERT INTO clasifica VALUES ('Test concurrencia J','A','P','H','Cat concurrencia A'),
                            ('Test concurrencia J','A','P','H','Cat concurrencia B');
INSERT INTO ubicacion_geografica VALUES (11,-67,101);
INSERT INTO registra VALUES ('Test concurrencia J','A','P','H',11,-67,101);
INSERT INTO via VALUES ('Test concurrencia J','A','Via','calle','asfalto','habilitada');
INSERT INTO via_modo VALUES ('Test concurrencia J','A','Via','a pie');
INSERT INTO tramo VALUES ('Test concurrencia J','A','Via',1,false,false),('Test concurrencia J','A','Via',2,false,false);
INSERT INTO conecta VALUES ('Test concurrencia J','A','Via',1,'Test concurrencia J','A','Via',2);
INSERT INTO hito VALUES ('Test concurrencia J','A','P','H2','Prueba',true,'disponible',NULL);
INSERT INTO clasifica VALUES ('Test concurrencia J','A','P','H2','Cat concurrencia B');
INSERT INTO registra VALUES ('Test concurrencia J','A','P','H2',11,-67,101);
INSERT INTO ruta_turistica VALUES ('Test concurrencia J','A','Ruta',60,'08:00','baja');
INSERT INTO ruta_fija VALUES ('Test concurrencia J','A','Ruta');
INSERT INTO conforma VALUES ('Test concurrencia J','A','Ruta','Test concurrencia J','A','P','H',1),
                            ('Test concurrencia J','A','Ruta','Test concurrencia J','A','P','H2',2);
INSERT INTO recorrido(fecha_hora_inicio) VALUES ('2026-01-01 08:00');
INSERT INTO cuenta(contrasena) VALUES ('hash-concurrencia-visitante');
INSERT INTO visitante VALUES ('TEST-CONC-V','Nombre','Apellido','Venezuela','Español','000','O+','Ninguna');
INSERT INTO cuenta_visitante SELECT 'TEST-CONC-V',id_cuenta FROM cuenta WHERE contrasena='hash-concurrencia-visitante';
INSERT INTO realiza SELECT id_recorrido,'TEST-CONC-V' FROM recorrido WHERE fecha_hora_inicio='2026-01-01 08:00';
INSERT INTO sobre SELECT id_recorrido,'Test concurrencia J','A','Ruta' FROM recorrido WHERE fecha_hora_inicio='2026-01-01 08:00';
INSERT INTO transita SELECT id_recorrido,'Test concurrencia J','A','P','H','2026-01-01 08:15' FROM recorrido WHERE fecha_hora_inicio='2026-01-01 08:00';
INSERT INTO transita SELECT id_recorrido,'Test concurrencia J','A','P','H2','2026-01-01 08:30' FROM recorrido WHERE fecha_hora_inicio='2026-01-01 08:00';
UPDATE recorrido SET fecha_hora_fin='2026-01-01 09:00',estado_recorrido='completado' WHERE fecha_hora_inicio='2026-01-01 08:00';
INSERT INTO cuenta(contrasena) VALUES ('hash-concurrencia-ente');
INSERT INTO ente_publico VALUES ('TEST-CONC-E','Ente concurrencia J','nacional','Enlace','Decreto');
INSERT INTO cuenta_ente_publico SELECT 'TEST-CONC-E',id_cuenta FROM cuenta WHERE contrasena='hash-concurrencia-ente';
INSERT INTO competencia VALUES ('TEST-CONC-E','Test concurrencia J','A'),('TEST-CONC-E','Test concurrencia J','B');
INSERT INTO cuenta(contrasena) VALUES ('hash-concurrencia-func');
INSERT INTO funcionario VALUES ('TEST-CONC-F','Funcionario','Cargo');
INSERT INTO cuenta_funcionario SELECT 'TEST-CONC-F',id_cuenta FROM cuenta WHERE contrasena='hash-concurrencia-func';
INSERT INTO pertenece_a VALUES ('TEST-CONC-F','TEST-CONC-E');
INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion)
VALUES ('2026-01-01','medio','TEST-CONC-RR91','activa','2026-01-10');
INSERT INTO genera SELECT numero_reporte,id_cuenta FROM incidencia,cuenta
WHERE narrativa_evento='TEST-CONC-RR91' AND contrasena='hash-concurrencia-func';
INSERT INTO afecta_hito SELECT numero_reporte,'Test concurrencia J','A','P','H' FROM incidencia WHERE narrativa_evento='TEST-CONC-RR91';
COMMIT;
"""
cleanup = """
BEGIN;
DELETE FROM evalua_hito WHERE codigo_resena IN ('TEST-CONC-E1','TEST-CONC-E2');
DELETE FROM respaldada_por WHERE codigo_resena IN ('TEST-CONC-E1','TEST-CONC-E2');
DELETE FROM evaluacion_experiencia WHERE codigo_resena IN ('TEST-CONC-E1','TEST-CONC-E2');
DELETE FROM transita WHERE nombre_estado='Test concurrencia J';
DELETE FROM realiza WHERE cedula_pasaporte='TEST-CONC-V';
DELETE FROM sobre WHERE nombre_estado='Test concurrencia J';
DELETE FROM recorrido WHERE fecha_hora_inicio='2026-01-01 08:00';
DELETE FROM conforma WHERE nombre_estado='Test concurrencia J';
DELETE FROM ruta_fija WHERE nombre_estado='Test concurrencia J';
DELETE FROM ruta_turistica WHERE nombre_estado='Test concurrencia J';
DELETE FROM cuenta_visitante WHERE cedula_pasaporte='TEST-CONC-V';
DELETE FROM visitante WHERE cedula_pasaporte='TEST-CONC-V';
DELETE FROM cuenta WHERE contrasena='hash-concurrencia-visitante';
DELETE FROM afecta_tramo WHERE nombre_estado='Test concurrencia J';
DELETE FROM prorroga WHERE numero_reporte IN (SELECT numero_reporte FROM incidencia WHERE narrativa_evento IN ('TEST-CONC-RR91','TEST-CONC-RR85'));
DELETE FROM afecta_hito WHERE nombre_estado='Test concurrencia J';
DELETE FROM genera WHERE numero_reporte IN (SELECT numero_reporte FROM incidencia WHERE narrativa_evento IN ('TEST-CONC-RR91','TEST-CONC-RR85'));
DELETE FROM incidencia WHERE narrativa_evento IN ('TEST-CONC-RR91','TEST-CONC-RR85');
DELETE FROM pertenece_a WHERE cedula_funcionario='TEST-CONC-F';
DELETE FROM cuenta_funcionario WHERE cedula_funcionario='TEST-CONC-F';
DELETE FROM funcionario WHERE cedula_funcionario='TEST-CONC-F';
DELETE FROM competencia WHERE rif_institucional='TEST-CONC-E';
DELETE FROM cuenta_ente_publico WHERE rif_institucional='TEST-CONC-E';
DELETE FROM ente_publico WHERE rif_institucional='TEST-CONC-E';
DELETE FROM cuenta WHERE contrasena IN ('hash-concurrencia-ente','hash-concurrencia-func');
DELETE FROM conecta WHERE estado_origen='Test concurrencia J';
DELETE FROM tramo WHERE nombre_estado='Test concurrencia J';
DELETE FROM via_modo WHERE nombre_estado='Test concurrencia J';
DELETE FROM via WHERE nombre_estado='Test concurrencia J';
DELETE FROM registra WHERE nombre_estado='Test concurrencia J';
DELETE FROM clasifica WHERE nombre_estado='Test concurrencia J';
DELETE FROM hito WHERE nombre_estado='Test concurrencia J';
DELETE FROM categoria WHERE denominacion IN ('Cat concurrencia A','Cat concurrencia B');
DELETE FROM ubicacion_geografica WHERE latitud=11 AND longitud=-67 AND elevacion=101;
DELETE FROM parroquia WHERE nombre_estado='Test concurrencia J';
DELETE FROM municipio WHERE nombre_estado='Test concurrencia J';
DELETE FROM estado WHERE nombre_estado='Test concurrencia J';
COMMIT;
"""
query(prefix + setup)
try:
    race("rr13",
         "DELETE FROM clasifica WHERE nombre_estado='Test concurrencia J' AND nombre_hito='H' AND denominacion='Cat concurrencia A'; SET CONSTRAINTS ALL IMMEDIATE",
         "DELETE FROM clasifica WHERE nombre_estado='Test concurrencia J' AND nombre_hito='H' AND denominacion='Cat concurrencia B'; SET CONSTRAINTS ALL IMMEDIATE",
         "RR-13:")
    assert query(prefix + "SELECT count(*) FROM clasifica WHERE nombre_estado='Test concurrencia J' AND nombre_hito='H'") == "1"
    race("rr16",
         "DELETE FROM competencia WHERE rif_institucional='TEST-CONC-E' AND nombre_municipio='B'; SET CONSTRAINTS ALL IMMEDIATE",
         "DELETE FROM competencia WHERE rif_institucional='TEST-CONC-E' AND nombre_municipio='A'; SET CONSTRAINTS ALL IMMEDIATE",
         "RR-16:")
    assert query(prefix + "SELECT count(*) FROM competencia WHERE rif_institucional='TEST-CONC-E'") == "1"
    race("rr91",
         "SELECT numero_reporte FROM incidencia WHERE narrativa_evento='TEST-CONC-RR91' FOR NO KEY UPDATE; "
         "INSERT INTO prorroga SELECT numero_reporte,'2026-01-20','Prórroga concurrente' FROM incidencia WHERE narrativa_evento='TEST-CONC-RR91'; SET CONSTRAINTS ALL IMMEDIATE",
         "SELECT fn_actualizar_vencimientos('2026-01-11')")
    assert query(prefix + "SELECT estado_operativo FROM incidencia WHERE narrativa_evento='TEST-CONC-RR91'") == "activa"
    def evaluacion(codigo):
        return (
            f"INSERT INTO evaluacion_experiencia VALUES ('{codigo}',4,4,'Prueba','2026-01-01',true);"
            f"INSERT INTO respaldada_por SELECT '{codigo}',id_recorrido FROM recorrido WHERE fecha_hora_inicio='2026-01-01 08:00';"
            f"INSERT INTO evalua_hito VALUES ('{codigo}','Test concurrencia J','A','P','H');"
            "SET CONSTRAINTS ALL IMMEDIATE"
        )
    race("rr100", evaluacion("TEST-CONC-E1"), evaluacion("TEST-CONC-E2"), "RR-100:")
    assert query(prefix + "SELECT count(*) FROM evalua_hito WHERE nombre_estado='Test concurrencia J'") == "1"
    race("rr85",
         "DELETE FROM conecta WHERE estado_origen='Test concurrencia J'; SET CONSTRAINTS ALL IMMEDIATE",
         "INSERT INTO incidencia(fecha_hora_deteccion,nivel_severidad,narrativa_evento,estado_operativo,fecha_estimada_resolucion) "
         "VALUES ('2026-01-01','medio','TEST-CONC-RR85','activa','2026-01-10');"
         "INSERT INTO genera SELECT numero_reporte,id_cuenta FROM incidencia,cuenta WHERE narrativa_evento='TEST-CONC-RR85' AND contrasena='hash-concurrencia-func';"
         "INSERT INTO afecta_tramo SELECT numero_reporte,'Test concurrencia J','A','Via',n FROM incidencia CROSS JOIN (VALUES (1),(2)) t(n) WHERE narrativa_evento='TEST-CONC-RR85';"
         "SET CONSTRAINTS ALL IMMEDIATE",
         "RR-85:")
    print("OK: RR-13, RR-16, RR-85, RR-91 y RR-100 bajo concurrencia real READ COMMITTED")
finally:
    query(prefix + cleanup)
