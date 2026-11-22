"""Compare the SQL and AGE queries in an isolated database sampled through psql."""

import math
import re
import statistics
import subprocess
import sys
import uuid

COMPOSE = ("docker", "compose", "-f", "compose.age.yaml")
COLD_RUNS = 5
WARM_RUNS = 25
CASES = {
    "spells": {
        "SQL": "sql_spells('turn-based', 'spell', 'epic')",
        "AGE": "graph_spells(:'spell_terms')",
    },
    "counters": {
        "SQL": "sql_counters(-41012)",
        "AGE": "graph_counters(:'geada')",
    },
    "minigames": {
        "SQL": "sql_minigames(-1103, 'technology/power-restoration')",
        "AGE": "graph_minigames(:'gerador', 'technology/power-restoration')",
    },
}

RSS_PROBE = r'''\! awk '/^VmRSS:/ {print "RSS_KIB=" $2}' "/proc/$BENCH_BACKEND_PID/status"'''


def container(*args, stdin=None, capture=False, exec_options=()):
    return subprocess.run(
        (*COMPOSE, "exec", "-T", *exec_options, "db", *args),
        input=stdin,
        stdout=subprocess.PIPE if capture else sys.stderr,
        check=True,
    ).stdout


def psql(database, *args, stdin=None, capture=False):
    return container(
        "psql", "-XAtq", "-v", "ON_ERROR_STOP=1", "-U", "games", "-d", database, *args,
        stdin=stdin,
        capture=capture,
        exec_options=("-e", "LC_ALL=C"),
    )


def build_benchmark(database):
    snapshot = container(
        "pg_dump", "-U", "games", "-d", "games", "--schema=catalog",
        "--no-owner", "--no-privileges", capture=True,
    )
    psql(database, "-1", "-f", "-", stdin=snapshot, capture=True)
    psql(database, "-f", "age/ontology.sql", "-f", "age/benchmark_data.sql", capture=True)
    projection = container(
        "sh", "age/rebuild.sh", capture=True,
        exec_options=("--user", "postgres", "-e", f"PGDATABASE={database}", "-e", "LC_ALL=C"),
    ).decode()
    psql(database, "-c", "ANALYZE")
    counters = re.search(r"^\s*(\d+)\s*\|\s*(\d+)\s*$", projection, re.MULTILINE)
    if counters is None:
        raise RuntimeError(f"Não foi possível ler o tamanho da projeção: {projection}")
    return tuple(map(int, counters.groups()))


def measure(database, query, runs, *, warmup=False):
    statements = [
        r"\ir age/queries.sql",
        r"\ir age/parameters.sql",
        r"SELECT pg_backend_pid() AS backend_pid \gset",
        r"\setenv BENCH_BACKEND_PID :backend_pid",
        RSS_PROBE,
        r"\o /dev/null",
    ]
    execute = f"EXECUTE {query};"
    if warmup:
        statements.append(execute)
    statements.extend((r"\timing on", *([execute] * runs), r"\timing off", r"\o", RSS_PROBE))
    script = ("\n".join(statements) + "\n").encode()
    output = psql(database, "-f", "-", stdin=script, capture=True).decode()
    times = [float(ms) for ms in re.findall(r"^Time: ([0-9.]+) ms", output, re.MULTILINE)]
    memory = [int(kib) for kib in re.findall(r"^RSS_KIB=(\d+)", output, re.MULTILINE)]
    if len(times) != runs or len(memory) != 2:
        raise RuntimeError(f"Faltam amostras para {query}: {output}")
    return times, memory[1] - memory[0]


def percentile_95(samples):
    return sorted(samples)[math.ceil(len(samples) * 0.95) - 1]


def compare(database):
    results = psql(database, "-f", "age/benchmark_queries.sql", capture=True)
    matches = {
        scenario: int(rows)
        for scenario, rows in (line.split("|") for line in results.decode().splitlines())
    }
    expected = {"spells": 418, "counters": 2, "minigames": 1001}
    if matches != expected:
        raise RuntimeError(f"Resultados inesperados no benchmark: {matches}")

    stats = []
    for scenario, queries in CASES.items():
        print(f"Medindo {scenario}...", file=sys.stderr)
        for engine, query in queries.items():
            cold = [measure(database, query, 1) for _ in range(COLD_RUNS)]
            warm_times, warm_rss = measure(database, query, WARM_RUNS, warmup=True)
            stats.append((
                scenario, engine, matches[scenario], statistics.median(times[0] for times, _ in cold),
                statistics.median(warm_times), percentile_95(warm_times),
                statistics.median(rss for _, rss in cold) / 1024, warm_rss / 1024,
            ))
    return stats


def main():
    database = f"games_age_bench_{uuid.uuid4().hex[:12]}"
    container("createdb", "-U", "games", "-T", "template0", database)
    try:
        vertices, edges = build_benchmark(database)
        version = psql(database, "-c", """
            SELECT current_setting('server_version') || ' / AGE ' || extversion
            FROM pg_extension WHERE extname = 'age'
        """, capture=True).decode().strip()
        stats = compare(database)
    finally:
        container("dropdb", "-U", "games", database)

    print(f"PostgreSQL {version}. 10.000 elementos sintéticos adicionados. "
          f"Projeção total com {vertices:,} vértices e {edges:,} relações.".replace(",", "."))
    print(f"\nMediana de {COLD_RUNS} primeiras execuções em conexões novas. "
          f"Mediana e p95 de {WARM_RUNS} execuções após aquecimento na mesma conexão.")
    print("O delta de RSS é medido no backend PostgreSQL após preparar as consultas "
          "e depois das execuções. Inclui páginas compartilhadas residentes.")
    print("\n| Consulta | Motor | Linhas | Fria p50 (ms) | Quente p50 (ms) | Quente p95 (ms) | "
          "Δ RSS fria p50 (MiB) | Δ RSS quente (MiB) |")
    print("|---|---|---:|---:|---:|---:|---:|---:|")
    for name, engine, rows, cold, p50, p95, cold_rss, warm_rss in stats:
        print(f"| {name} | {engine} | {rows} | {cold:.2f} | {p50:.2f} | {p95:.2f} "
              f"| {cold_rss:.1f} | {warm_rss:.1f} |")


if __name__ == "__main__":
    main()
