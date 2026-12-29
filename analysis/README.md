# REA analysis queue

`data/myabandonware_puzzle_manifest.tsv` is metadata only. It contains no game
archives and no executable code.

Run:

```sh
python3 scripts/build_rea_queue.py
```

The result is `data/myabandonware_rea_queue.jsonl`. Candidates without a local
artifact stay `blocked`. Place a user-provided or redistributable archive under
`artifacts/myabandonware/<listing_key>/`, then rebuild the queue.

For each `ready` item, use REA on the extracted executable or disk image and
record:

- binary overview and format
- strings and resources
- procedures and decompiled pseudocode
- level, scene, character, mechanic and minigame observations
- fact values with source locators and confidence

Do not commit archives, ROMs, disk images, extracted binaries or generated
reports containing copyrighted executable content. Store only hashes, paths,
short summaries and evidence references in the database.
