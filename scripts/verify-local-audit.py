"""Smoke de pgAudit local: eventos reales, sin imprimir el contenido de logs."""
import re
import secrets
from datetime import datetime, timezone

from defense import psql, run


def main():
    classes = psql("-Atc", "SHOW pgaudit.log", capture=True)
    assert set(classes.replace(" ", "").split(",")) >= {"read", "write", "ddl", "role", "function"}
    for name in ("pgaudit.log_statement", "pgaudit.log_parameter", "pgaudit.log_client"):
        assert psql("-Atc", "SHOW " + name, capture=True) == "off", name
    assert psql("-Atc", "SHOW pgaudit.log_relation", capture=True) == "on"
    assert psql("-Atc", "SELECT count(*) FROM pg_extension WHERE extname='pgaudit'", capture=True) == "1"

    # Marcador sintético (no es una contraseña). Solo se usa como literal de prueba.
    marker = "RV_AUDIT_PROBE_" + secrets.token_hex(16)
    since = datetime.now(timezone.utc).isoformat()
    psql("-Atc", "BEGIN; SELECT '" + marker + "' FROM rutasvzla.estado LIMIT 1; "
         "UPDATE rutasvzla.estado SET nombre_estado=nombre_estado WHERE false; "
         "GRANT SELECT ON rutasvzla.estado TO rol_visitante; ROLLBACK;", capture=True)
    logs = run("logs", "--no-color", "--since", since, "db", capture=True)
    audit = [line for line in logs.splitlines() if "AUDIT:" in line]
    assert any(re.search(r",READ,SELECT,TABLE,rutasvzla\.estado,", line) for line in audit), "Falta READ"
    assert any(re.search(r",WRITE,UPDATE,TABLE,rutasvzla\.estado,", line) for line in audit), "Falta WRITE"
    assert any(",ROLE,GRANT," in line for line in audit), "Falta ROLE"
    assert marker not in logs, "El literal sintético se filtró al log"
    for service in ("db", "web"):
        # El servicio web aún puede no estar creado: se comprueba su configuración Compose.
        config = run("--profile", "web", "config", "--format", "json", capture=True)
        import json
        logging = json.loads(config)["services"][service]["logging"]
        assert logging["driver"] == "local"
        assert logging["options"] == {"max-size": "10m", "max-file": "5"}
    print("OK: pgAudit READ/WRITE/ROLE, literal suprimido y rotación local configurada.")


if __name__ == "__main__":
    main()
