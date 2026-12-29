#!/usr/bin/env python3
"""Classify scraped My Abandonware puzzle listings.

This script never downloads a game archive. It creates a review manifest and a
separate queue for local, user-supplied or otherwise licensed artifacts.
"""

from __future__ import annotations

import csv
import re
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
INPUT = ROOT / "data/myabandonware_puzzle_catalog.tsv"
OUTPUT = ROOT / "data/myabandonware_puzzle_manifest.tsv"
PAGE_OUTPUT = ROOT / "data/myabandonware_page_status.tsv"

EXCLUSIONS: list[tuple[str, str]] = [
    (r"\bchess\b|\bchessmaster\b", "board_game_chess"),
    (r"\bcheckers?\b|\bdraughts?\b", "board_game_checkers"),
    (r"\bgo\b|\bgo-moku\b|\bgomoku\b|\breversi\b|\bothello\b", "board_game_strategy"),
    (r"\bbackgammon\b|\bmahjong\b|\bsolitaire\b|\bpatience\b", "board_or_card_game"),
    (r"\bdomino(?:es)?\b|\bbridge\b|\bpoker\b|\bcribbage\b|\bmancala\b", "board_or_card_game"),
    (r"\bsudoku\b", "single_puzzle_sudoku"),
    (r"\bword\s*search\b|\bwordsearch\b|\bcrosswords?\b", "word_search_or_crossword"),
    (r"\b2048\b", "2048_clone"),
    (r"\btetris\b|\btetr(?:i|is|ize)\b|\btris\b", "falling_block_clone"),
]

HIGH_VALUE = re.compile(
    r"lemmings|lode runner|pipe|incredible machine|myst|7th guest|11th hour|"
    r"adventure|quest|mystery|detective|mission|bomb|disposal|escape|room|"
    r"maze|labyrinth|physics|gravity|mechanic|alchemy|elements|marble|"
    r"logic|puzzle adventure|platform",
    re.IGNORECASE,
)


def classify(title: str) -> tuple[str, str, str]:
    for pattern, reason in EXCLUSIONS:
        if re.search(pattern, title, re.IGNORECASE):
            return "excluded", reason, "none"
    priority = "high" if HIGH_VALUE.search(title) else "normal"
    return "candidate", "", priority


def read_rows() -> list[dict[str, str]]:
    with INPUT.open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream, delimiter="\t"))


def write_manifest(rows: list[dict[str, str]]) -> None:
    fields = [
        "listing_key",
        "page",
        "title",
        "platforms",
        "year",
        "selection_status",
        "exclusion_reason",
        "priority",
        "analysis_status",
        "license_status",
        "source_url",
    ]
    with OUTPUT.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, delimiter="\t")
        writer.writeheader()
        for ordinal, row in enumerate(rows, start=1):
            status, reason, priority = classify(row["title"])
            page = row["page"]
            writer.writerow(
                {
                    "listing_key": f"myabandonware-puzzle-{page}-{ordinal:02d}",
                    "page": page,
                    "title": row["title"],
                    "platforms": row["platforms"],
                    "year": row["year"],
                    "selection_status": status,
                    "exclusion_reason": reason,
                    "priority": priority,
                    "analysis_status": (
                        "not_applicable" if status == "excluded" else "blocked_no_licensed_artifact"
                    ),
                    "license_status": "not_applicable" if status == "excluded" else "unknown",
                    "source_url": f"https://www.myabandonware.com/browse/genre/puzzle-9/page/{page}/",
                }
            )


def write_page_status(rows: list[dict[str, str]]) -> None:
    counts = Counter(row["page"] for row in rows)
    fields = ["page", "expected_listings", "observed_listings", "status", "source_url"]
    with PAGE_OUTPUT.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, delimiter="\t")
        writer.writeheader()
        for page in range(1, 236):
            observed = counts.get(str(page), 0)
            status = "complete" if observed == 15 else "partial" if observed else "unavailable"
            writer.writerow(
                {
                    "page": page,
                    "expected_listings": 15,
                    "observed_listings": observed,
                    "status": status,
                    "source_url": f"https://www.myabandonware.com/browse/genre/puzzle-9/page/{page}/",
                }
            )


def main() -> None:
    rows = read_rows()
    write_manifest(rows)
    write_page_status(rows)
    counts = Counter()
    for row in rows:
        counts[classify(row["title"])[0]] += 1
    print(f"rows={len(rows)} candidates={counts['candidate']} excluded={counts['excluded']}")


if __name__ == "__main__":
    main()
