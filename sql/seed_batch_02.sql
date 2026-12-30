BEGIN;
SET search_path = catalog, pg_catalog;

CREATE TEMP TABLE batch_stage (
    listing_key text,
    title text,
    page integer,
    platforms text,
    year integer,
    game_url text,
    selection_reason text,
    artifact_status text,
    rea_status text
) ON COMMIT DROP;

\copy batch_stage FROM '/workspace/data/myabandonware_batch_02.tsv' WITH (FORMAT csv, HEADER true, DELIMITER E'\t');

INSERT INTO external_listing_link (
    listing_id, game_url, selection_reason, artifact_status, rea_status
)
SELECT l.id, b.game_url, b.selection_reason, b.artifact_status, b.rea_status
FROM batch_stage AS b
JOIN external_game_listing AS l
  ON l.listing_key = b.listing_key
JOIN external_catalog_run AS r ON r.id = l.run_id
WHERE r.source_name = 'myabandonware-puzzle'
ON CONFLICT (listing_id, game_url) DO UPDATE
SET selection_reason = EXCLUDED.selection_reason,
    artifact_status = EXCLUDED.artifact_status,
    rea_status = EXCLUDED.rea_status;

COMMIT;
