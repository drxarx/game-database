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

## Lote local atual

Os arquivos fornecidos estão em `/STORAGE/games/abandonware`. O inventário com
hashes está em `data/local_artifacts.tsv`. O primeiro relatório REA está em
`analysis/rea/local_batch_01.json` e o snapshot em
`analysis/rea/3d-lemmings-winterland.snapshot.json`.

REA analisou `L3D.EXE` de 3D Lemmings Winterland com Ghidra 12.1.4. O resultado
observou 389 procedimentos, 188 strings e seis segmentos. O lote também contém
executáveis comprimidos ou formatos que exigem uma etapa adicional. Lemmings é
self-extracting PKZIP, The Incredible Machine usa LZEXE e Myst usa NE Win16.
Esses itens ficam pendentes, sem pseudocódigo inventado.
