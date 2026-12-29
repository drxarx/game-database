#!/usr/bin/env python3
"""Build a REA queue from candidate listings and local artifacts.

No network download happens here. Pass a directory containing user-provided or
redistributable archives. Missing artifacts remain queued with a clear reason.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
from pathlib import Path


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=Path, default=Path("data/myabandonware_puzzle_manifest.tsv"))
    parser.add_argument("--artifact-root", type=Path, default=Path("artifacts/myabandonware"))
    parser.add_argument("--output", type=Path, default=Path("data/myabandonware_rea_queue.jsonl"))
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)

    with args.manifest.open(encoding="utf-8", newline="") as stream:
        rows = csv.DictReader(stream, delimiter="\t")
        with args.output.open("w", encoding="utf-8") as output:
            for row in rows:
                if row["selection_status"] != "candidate":
                    continue
                slug = row["listing_key"]
                directory = args.artifact_root / slug
                files = sorted(path for path in directory.rglob("*") if path.is_file()) if directory.exists() else []
                artifact = files[0] if files else None
                item = {
                    "listing_key": slug,
                    "title": row["title"],
                    "platforms": row["platforms"],
                    "year": int(row["year"]),
                    "priority": row["priority"],
                    "source_url": row["source_url"],
                    "artifact_status": "ready" if artifact else "missing_user_supplied_artifact",
                    "artifact_path": str(artifact) if artifact else None,
                    "artifact_sha256": sha256(artifact) if artifact else None,
                    "rea_status": "queued" if artifact else "blocked",
                }
                output.write(json.dumps(item, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
