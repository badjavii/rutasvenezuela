#!/usr/bin/env python3
"""Rechaza subconsultas en el SELECT, en el FROM y las CTE (WITH) en el SQL del proyecto.

Regla de la profesora (clase de SQL y pizarra del 24/11): no se escribe una consulta dentro del SELECT
ni dentro del FROM. Se permiten IN, NOT IN, EXISTS, NOT EXISTS, ANY y ALL en el WHERE o el HAVING, y
UNION, INTERSECT y EXCEPT. WITH no se enseñó y equivale a una tabla derivada, así que también se rechaza.

Revisa database/**/*.sql (sin las pruebas) y el SQL escrito en plantillas de web/server/**/*.ts.
Los archivos que todavía no se han reescrito están en scripts/sql_nesting_baseline.txt con su número
de casos. El script falla si un archivo tiene más casos que su línea base o si tiene menos y la línea
base no se actualizó, para que la lista solo pueda bajar.

Uso: python3 scripts/validate_sql_nesting.py [--list] [--write-baseline]
"""
from __future__ import annotations

import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "scripts" / "sql_nesting_baseline.txt"

CLAUSES = {"SELECT", "FROM", "WHERE", "HAVING", "ON", "GROUP", "ORDER", "SET", "VALUES", "RETURNING",
           "PERFORM", "JOIN", "USING", "LIMIT", "WINDOW", "OVER", "WHEN"}
PL_BOUNDARIES = {";", "BEGIN", "THEN", "ELSE", "LOOP", "IF", "ELSIF", "RETURN", "DECLARE", ":=",
                 "EXCEPTION", "WHILE", "AS"}
FORBIDDEN = {"SELECT", "FROM", "WITH", "VALUES", "EXPRESSION"}
TOKEN = re.compile(r":=|[A-Za-z_][A-Za-z_0-9]*|\(|\)|;|,|[<>=!]+|\S")


def blank_comments_and_literals(text: str) -> str:
    """Vuelve espacios los comentarios y el contenido de los literales; conserva posiciones y saltos."""
    out = list(text)
    i, n = 0, len(text)

    def blank(a: int, b: int) -> None:
        for k in range(a, b):
            if out[k] != "\n":
                out[k] = " "

    while i < n:
        if text.startswith("--", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            blank(i, j)
            i = j
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            blank(i, j)
            i = j
        elif text[i] == "'":
            j = i + 1
            while j < n:
                if text[j] == "'" and j + 1 < n and text[j + 1] == "'":
                    j += 2
                    continue
                if text[j] == "'":
                    break
                j += 1
            blank(i + 1, min(j, n))
            i = j + 1
        elif text[i] == "$":
            tag = re.match(r"\$[A-Za-z_]*\$", text[i:])
            if tag:
                blank(i, i + len(tag.group(0)))
                i += len(tag.group(0))
            else:
                i += 1
        else:
            i += 1
    return "".join(out)


def sql_of_typescript(text: str) -> str:
    """Deja solo el contenido de las plantillas `...` que tienen un SELECT; el resto, espacios."""
    out = ["\n" if ch == "\n" else " " for ch in text]
    for match in re.finditer(r"`([^`]*)`", text):
        if re.search(r"(?i)(^|[^a-z_])select([^a-z_]|$)", match.group(1)):
            for k in range(match.start(1), match.end(1)):
                out[k] = text[k]
    return "".join(out)


CASE_WORDS = {"CASE", "WHEN", "THEN", "ELSE", "AND", "OR", "NOT"}


def condition_clause(tokens: list[tuple[str, int]], idx: int) -> str:
    """Para EXISTS, IN, ANY y ALL: la cláusula donde está la condición.

    En el WHERE, el HAVING, el ON o una condición de PL/pgSQL (IF, :=) está permitida;
    dentro de la lista del SELECT (por ejemplo CASE WHEN EXISTS (…)) es una consulta en
    el SELECT.
    """
    depth = 0
    for j in range(idx - 2, -1, -1):
        tok = tokens[j][0]
        upper = tok.upper()
        if tok == ")":
            depth += 1
            continue
        if tok == "(":
            if depth == 0:
                continue  # paréntesis de agrupación alrededor de la condición
            depth -= 1
            continue
        if depth or upper in CASE_WORDS:
            continue
        if upper in ("SELECT", "PERFORM", "RETURNING"):
            return "SELECT"
        if upper in CLAUSES or upper in PL_BOUNDARIES:
            return "WHERE"
    return "WHERE"


def classify(tokens: list[tuple[str, int]], idx: int) -> str:
    """tokens[idx] es el paréntesis que abre una subconsulta; devuelve dónde está."""
    prev = tokens[idx - 1][0].upper() if idx > 0 else ""
    prev2 = tokens[idx - 2][0].upper() if idx > 1 else ""
    if prev == "EXISTS":
        return condition_clause(tokens, idx)
    if prev == "IN":
        if idx > 2 and tokens[idx - 3][0].upper() == "FOR":
            return "LOOP"
        return condition_clause(tokens, idx)
    if prev in ("ANY", "ALL", "SOME") and prev2 != "UNION":
        return condition_clause(tokens, idx)
    if prev in ("UNION", "INTERSECT", "EXCEPT") or (prev == "ALL" and prev2 == "UNION"):
        return "SET-OPERATOR"
    if prev in ("FROM", "JOIN", "LATERAL"):
        return "FROM"
    if prev == "MATERIALIZED" or (prev == "AS" and idx > 2 and
                                  (tokens[idx - 3][0].upper() in ("WITH", "RECURSIVE", ",", "NOT")
                                   or tokens[idx - 3][0] == ")")):
        return "WITH"
    depth = 0
    for j in range(idx - 1, -1, -1):
        tok = tokens[j][0]
        upper = tok.upper()
        if tok == ")":
            depth += 1
            continue
        if tok == "(":
            depth = depth - 1 if depth else 0
            continue
        if depth:
            continue
        if upper in CLAUSES:
            if upper in ("FROM", "JOIN"):
                return "FROM"
            if upper in ("SELECT", "PERFORM", "RETURNING"):
                return "SELECT"
            if upper == "VALUES":
                return "VALUES"
            if upper == "WHEN":
                return "EXPRESSION"
            return "WHERE"  # WHERE, HAVING, ON, SET, GROUP, ORDER…
        if upper in PL_BOUNDARIES:
            return "EXPRESSION"
    return "EXPRESSION"


def violations(path: Path) -> list[tuple[int, str]]:
    raw = path.read_text(encoding="utf-8")
    clean = blank_comments_and_literals(sql_of_typescript(raw) if path.suffix == ".ts" else raw)
    tokens = [(m.group(0), m.start()) for m in TOKEN.finditer(clean)]
    found = []
    for i, (tok, pos) in enumerate(tokens):
        if tok == "(" and i + 1 < len(tokens) and tokens[i + 1][0].upper() in ("SELECT", "WITH"):
            where = classify(tokens, i)
            if where in FORBIDDEN:
                found.append((raw.count("\n", 0, pos) + 1, where))
    return found


def project_files() -> list[Path]:
    files = [p for p in (ROOT / "database").rglob("*.sql") if "tests" not in p.relative_to(ROOT).parts]
    files += [p for p in (ROOT / "web" / "server").rglob("*.ts")
              if not p.name.endswith(".test.ts") and "node_modules" not in p.parts]
    return sorted(files)


def read_baseline() -> dict[str, int]:
    if not BASELINE.exists():
        return {}
    result = {}
    for line in BASELINE.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            name, count = line.rsplit(" ", 1)
            result[name] = int(count)
    return result


def main(argv: list[str]) -> int:
    current: dict[str, list[tuple[int, str]]] = {}
    for path in project_files():
        found = violations(path)
        if found:
            current[path.relative_to(ROOT).as_posix()] = found

    if "--list" in argv:
        for name, found in current.items():
            for line, where in found:
                print(f"{name}:{line}: subconsulta en {where}")
        print(f"Total: {sum(len(v) for v in current.values())} en {len(current)} archivos")
        return 0

    if "--write-baseline" in argv:
        lines = ["# Archivos con subconsultas en el SELECT, en el FROM o WITH que faltan por reescribir.",
                 "# Formato: <ruta> <casos>. La lista solo puede bajar (scripts/validate_sql_nesting.py)."]
        lines += [f"{name} {len(found)}" for name, found in current.items()]
        BASELINE.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return 0

    baseline = read_baseline()
    errors = []
    for name, found in current.items():
        allowed = baseline.get(name, 0)
        if len(found) > allowed:
            detail = ", ".join(f"{line} ({where})" for line, where in found)
            errors.append(f"{name}: {len(found)} subconsultas prohibidas (línea base {allowed}): {detail}")
    for name, allowed in baseline.items():
        count = len(current.get(name, []))
        if count < allowed:
            errors.append(f"{name}: bajó de {allowed} a {count}; actualiza scripts/sql_nesting_baseline.txt")
    if errors:
        print("Consultas en el SELECT o en el FROM, o WITH, no permitidas por la profesora:")
        for error in errors:
            print(" - " + error)
        print("Usa JOIN con GROUP BY, IN/EXISTS en el WHERE, UNION/INTERSECT/EXCEPT, vistas o SELECT … INTO por pasos.")
        return 1
    pending = Counter({name: len(found) for name, found in current.items()})
    print(f"Sin subconsultas nuevas. Pendientes en la línea base: {sum(pending.values())} en {len(pending)} archivos.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
