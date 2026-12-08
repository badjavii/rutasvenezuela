"""Orquestador local de RutasVenezuela, sin dependencias Python externas."""
import argparse
import os
from pathlib import Path
import secrets
import subprocess

ROOT = Path(__file__).resolve().parents[1]
ENV = ROOT / ".env.defense"
COMPOSE = ["docker", "compose", "--env-file", str(ENV), "-p", "rutasvenezuela-defense"]


def run(*args, capture=False):
    """Ejecutar Compose; los fallos se propagan y detienen la operación."""
    result = subprocess.run(
        [*COMPOSE, *args], cwd=ROOT, check=True, text=True,
        capture_output=capture,
    )
    return result.stdout.strip() if capture else None


def create_env():
    """Crear secretos de demostración una sola vez, sin imprimirlos."""
    if ENV.exists():
        # Conservar los secretos anteriores; añadir solo los nuevos.
        existing = {line.split("=", 1)[0] for line in ENV.read_text(encoding="utf-8").splitlines() if "=" in line}
        missing = [key for key in ("RV_AUTH_PASSWORD", "RV_ADMIN_PASSWORD") if key not in existing]
        if missing:
            os.chmod(ENV, 0o600)
            with ENV.open("a", encoding="utf-8") as stream:
                for key in missing:
                    stream.write(f"\n{key}={secrets.token_urlsafe(32)}\n")
        return
    values = {
        "RV_DB_PASSWORD": secrets.token_urlsafe(32),
        "RV_APP_PASSWORD": secrets.token_urlsafe(32),
        "RV_AUTH_PASSWORD": secrets.token_urlsafe(32),
        "RV_ADMIN_PASSWORD": secrets.token_urlsafe(32),
        "RV_SESSION_SECRET": secrets.token_urlsafe(48),
        "RV_DB_PORT": "55432",
        "RV_WEB_PORT": "3000",
    }
    fd = os.open(ENV, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as stream:
        for key, value in values.items():
            stream.write(f"{key}={value}\n")


def psql(*args, capture=False):
    return run("exec", "-T", "db", "psql", "-X", "-v", "ON_ERROR_STOP=1",
               "-U", "postgres", "-d", "rutasvenezuela", *args, capture=capture)


def start_db(offline=False):
    """@brief Iniciar PostgreSQL local; offline reutiliza la imagen preparada.
    @param offline Prohíbe construir o descargar imágenes.
    """
    if offline:
        run("up", "-d", "--wait", "--no-build", "--pull", "never", "db")
    else:
        run("up", "-d", "--wait", "--build", "db")


def configure():
    psql("-f", "/workspace/docker/configure-local.sql")


def schema_exists():
    return psql("-Atc", "SELECT to_regnamespace('rutasvzla') IS NOT NULL;", capture=True) == "t"


def isolated_roles_exist():
    return psql("-Atc", "SELECT count(*)=2 FROM pg_roles WHERE rolname IN ('app_rv_auth','app_rv_admin');", capture=True) == "t"


def build_db():
    psql("-f", "/workspace/database/build.sql")
    configure()


def init():
    create_env()
    start_db()
    if not schema_exists():
        build_db()
    else:
        print("Esquema existente: se conserva. Use rebuild --confirm para reconstruir.")
        if isolated_roles_exist():
            configure()
        else:
            print("La base anterior requiere actualización de roles; reconstruya solo si puede borrar los datos.")
    print("Base local disponible. Use start web para iniciar Next.js.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("init", help="Generar secretos, iniciar DB y construir si no existe")
    for action in ("start", "stop", "logs"):
        cmd = sub.add_parser(action)
        cmd.add_argument("target", choices=("db", "web", "all"), default="all", nargs="?")
        if action == "start":
            cmd.add_argument("--offline", action="store_true", help="Reutilizar imágenes locales sin descargas")
    sub.add_parser("status")
    sub.add_parser("test")
    rebuild = sub.add_parser("rebuild", help="Reconstruir el esquema local (borra datos)")
    rebuild.add_argument("--confirm", action="store_true", required=True)
    sub.add_parser("down", help="Detener contenedores conservando volumen")
    args = parser.parse_args()

    if args.command == "init":
        init()
        return
    if not ENV.exists():
        parser.error("Ejecute init primero.")
    if args.command == "start":
        if args.target == "db":
            start_db(args.offline)
        else:
            start_db(args.offline)
            if not schema_exists():
                parser.error("Falta el esquema; ejecute init.")
            if not isolated_roles_exist():
                parser.error("Faltan roles técnicos. Actualice el esquema antes de iniciar web; no se borraron datos.")
            if args.offline:
                run("--profile", "web", "up", "-d", "--wait", "--no-build", "--pull", "never", "web")
            else:
                run("--profile", "web", "up", "-d", "--wait", "--build", "web")
    elif args.command == "stop":
        if args.target == "db":
            # No dejar el servidor web ejecutándose con su dependencia parada.
            run("--profile", "web", "stop", "web", "db")
        elif args.target == "all":
            run("--profile", "web", "stop")
        else:
            run("--profile", "web", "stop", "web")
    elif args.command == "logs":
        targets = [] if args.target == "all" else [args.target]
        run("--profile", "web", "logs", "--tail", "100", *targets)
    elif args.command == "status":
        run("--profile", "web", "ps", "-a")
    elif args.command == "test":
        start_db()
        if not schema_exists():
            parser.error("Falta el esquema; ejecute init.")
        psql("-f", "/workspace/database/test.sql")
    elif args.command == "rebuild":
        start_db()
        run("--profile", "web", "stop", "web")
        build_db()
    elif args.command == "down":
        run("--profile", "web", "down")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        raise SystemExit(f"Operación fallida (código {error.returncode}).") from None
