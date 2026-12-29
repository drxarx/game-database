#!/usr/bin/env python3
"""Verify catalog, manifest and page-coverage invariants."""

from __future__ import annotations

import csv
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def load(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream, delimiter="\t"))


def main() -> None:
    catalog = load(ROOT / "data/myabandonware_puzzle_catalog.tsv")
    manifest = load(ROOT / "data/myabandonware_puzzle_manifest.tsv")
    pages = load(ROOT / "data/myabandonware_page_status.tsv")
    assert len(catalog) == len(manifest), (len(catalog), len(manifest))
    assert len(pages) == 235, len(pages)
    assert {row["listing_key"] for row in manifest}.__len__() == len(manifest)
    counts = Counter(row["page"] for row in catalog)
    for page in pages:
        assert int(page["observed_listings"]) == counts.get(page["page"], 0), page
    assert sum(row["selection_status"] == "candidate" for row in manifest) == 2894
    assert sum(row["selection_status"] == "excluded" for row in manifest) == 218
    print(f"OK catalog={len(catalog)} pages={len(pages)}")


if __name__ == "__main__":
    main()
