#!/usr/bin/env python3
"""Slow, resumable metadata collector for the puzzle browse pages.

Game archives are deliberately outside this collector. The output is page
metadata only. Use local, licensed artifacts for reverse engineering.
"""

from __future__ import annotations

import argparse
import csv
import time
from pathlib import Path

import requests
from bs4 import BeautifulSoup


BASE = "https://www.myabandonware.com/browse/genre/puzzle-9/page/{page}/"
FIRST_PAGE = "https://www.myabandonware.com/browse/genre/puzzle-9/"


def parse_page(html: str, page: int) -> list[dict[str, str]]:
    soup = BeautifulSoup(html, "html.parser")
    rows: list[dict[str, str]] = []
    for card in soup.select("div.c-game-card"):
        parts = [part.strip() for part in card.get_text("|", strip=True).split("|")]
        if len(parts) < 3 or not parts[-1].isdigit():
            continue
        rows.append(
            {
                "page": str(page),
                "title": parts[0],
                "platforms": parts[1],
                "year": parts[-1],
            }
        )
    return rows[:15]


def fetch(session: requests.Session, page: int, timeout: float) -> str:
    url = FIRST_PAGE if page == 1 else BASE.format(page=page)
    response = session.get(url, timeout=timeout)
    response.raise_for_status()
    return response.text


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--end", type=int, default=235)
    parser.add_argument("--sleep", type=float, default=2.0)
    parser.add_argument("--timeout", type=float, default=30.0)
    parser.add_argument("--append", action="store_true", help="append to an existing TSV")
    parser.add_argument("--raw-dir", type=Path, default=Path("data/myabandonware-html"))
    parser.add_argument(
        "--output", type=Path, default=Path("data/myabandonware_puzzle_catalog.tsv")
    )
    args = parser.parse_args()
    args.raw_dir.mkdir(parents=True, exist_ok=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)

    session = requests.Session()
    session.headers.update({"User-Agent": "gamesdatabase-catalog/1.0 (metadata-only)"})
    existing = args.append and args.output.exists() and args.output.stat().st_size > 0
    mode = "a" if existing else "w"
    with args.output.open(mode, encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(
            stream, fieldnames=["page", "title", "platforms", "year"], delimiter="\t"
        )
        if not existing:
            writer.writeheader()
        for page in range(args.start, args.end + 1):
            raw = args.raw_dir / f"page-{page:03d}.html"
            try:
                if raw.exists():
                    html = raw.read_text(encoding="utf-8")
                else:
                    html = fetch(session, page, args.timeout)
                    raw.write_text(html, encoding="utf-8")
                rows = parse_page(html, page)
                for row in rows:
                    writer.writerow(row)
                stream.flush()
                print(f"page={page} rows={len(rows)}")
            except Exception as error:  # pragma: no cover - network dependent
                print(f"page={page} error={error}")
            time.sleep(args.sleep)


if __name__ == "__main__":
    main()
