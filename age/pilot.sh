#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

compose=(docker compose -f compose.age.yaml)

psql_age() {
    "${compose[@]}" exec -T db psql -X -v ON_ERROR_STOP=1 -U games -d games "$@"
}

rebuild() {
    "${compose[@]}" exec -T --user postgres db sh age/rebuild.sh "$@"
}

case "${1:-}" in
    setup)
        "${compose[@]}" up -d --wait
        if [[ $(psql_age -Atq -c "SELECT to_regnamespace('catalog') IS NOT NULL") != t ]]; then
            docker compose exec -T db pg_dump -U games -d games --schema=catalog --no-owner --no-privileges |
                psql_age -1q -f -
        fi
        psql_age -q -f sql/seed.sql -f age/ontology.sql -f age/fixture.sql
        rebuild
        ;;
    rebuild)
        rebuild
        ;;
    demo)
        psql_age -f age/demo.sql
        ;;
    test)
        rebuild
        psql_age -q -f age/test.sql
        fingerprint_before=$(psql_age -Atq -f age/fingerprint.sql)
        rebuild
        fingerprint_repeated=$(psql_age -Atq -f age/fingerprint.sql)
        [[ "$fingerprint_before" == "$fingerprint_repeated" ]]
        if failed_output=$(rebuild -v fail_before_commit=on 2>&1); then
            printf '%s\n' 'A reconstrução deveria ter falhado.' >&2
            exit 1
        fi
        [[ "$failed_output" == *'falha de teste antes do COMMIT'* ]] || {
            printf '%s\n' "$failed_output" >&2
            exit 1
        }
        fingerprint_after=$(psql_age -Atq -f age/fingerprint.sql)
        [[ "$fingerprint_before" == "$fingerprint_after" ]]
        psql_age -q -f age/test.sql
        printf '%s\n' 'OK: reconstrução repetível e rollback após falha.'
        ;;
    benchmark)
        exec python3 age/benchmark.py
        ;;
    *)
        printf 'Uso: bash age/pilot.sh {setup|rebuild|demo|test|benchmark}\n' >&2
        exit 2
        ;;
esac
