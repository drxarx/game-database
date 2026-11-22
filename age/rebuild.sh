#!/bin/sh
set -eu

mkdir -p /tmp/age
workdir=$(mktemp -d /tmp/age/design.XXXXXXXX)
trap 'rm -f "$workdir/vertices.csv" "$workdir/edges.csv"; rmdir "$workdir"' EXIT
psql -Xq -U games -d "${PGDATABASE:-games}" -v ON_ERROR_STOP=1 -v load_dir="${workdir##*/}" "$@" -f age/rebuild.sql
