BEGIN;
SET search_path = catalog, pg_catalog;

INSERT INTO source (title, kind, url, accessed_on)
SELECT
    'My Abandonware — Puzzle Games catalog',
    'manual',
    'https://www.myabandonware.com/browse/genre/puzzle-9/?g%5B0%5D=puz',
    CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM source
    WHERE title = 'My Abandonware — Puzzle Games catalog'
      AND url = 'https://www.myabandonware.com/browse/genre/puzzle-9/?g%5B0%5D=puz'
);

INSERT INTO external_catalog_run (
    source_name, source_url, expected_page_count, observed_page_count,
    observed_listing_count, status, notes
)
VALUES (
    'myabandonware-puzzle',
    'https://www.myabandonware.com/browse/genre/puzzle-9/?g%5B0%5D=puz',
    235,
    0,
    0,
    'partial',
    'Catalog metadata only. Missing pages remain unavailable in the source snapshot.'
)
ON CONFLICT (source_name, source_url) DO UPDATE
SET retrieved_at = now(), expected_page_count = EXCLUDED.expected_page_count,
    status = EXCLUDED.status, notes = EXCLUDED.notes;

CREATE TEMP TABLE myabandonware_page_stage (
    page integer,
    expected_listings integer,
    observed_listings integer,
    status text,
    source_url text
) ON COMMIT DROP;

\copy myabandonware_page_stage FROM '/workspace/data/myabandonware_page_status.tsv' WITH (FORMAT csv, HEADER true, DELIMITER E'\t');

UPDATE external_catalog_run AS r
SET observed_page_count = (SELECT count(*) FROM myabandonware_page_stage WHERE observed_listings > 0),
    observed_listing_count = (SELECT coalesce(sum(observed_listings), 0) FROM myabandonware_page_stage)
WHERE r.source_name = 'myabandonware-puzzle';

INSERT INTO external_catalog_page (run_id, page_number, expected_listing_count, observed_listing_count, status, source_url)
SELECT r.id, s.page, s.expected_listings, s.observed_listings, s.status, s.source_url
FROM external_catalog_run AS r
JOIN myabandonware_page_stage AS s ON true
WHERE r.source_name = 'myabandonware-puzzle'
ON CONFLICT (run_id, page_number) DO UPDATE
SET expected_listing_count = EXCLUDED.expected_listing_count,
    observed_listing_count = EXCLUDED.observed_listing_count,
    status = EXCLUDED.status,
    source_url = EXCLUDED.source_url;

CREATE TEMP TABLE myabandonware_listing_stage (
    listing_key text,
    page integer,
    title text,
    platforms text,
    year integer,
    selection_status text,
    exclusion_reason text,
    priority text,
    analysis_status text,
    license_status text,
    source_url text
) ON COMMIT DROP;

\copy myabandonware_listing_stage FROM '/workspace/data/myabandonware_puzzle_manifest.tsv' WITH (FORMAT csv, HEADER true, DELIMITER E'\t');

INSERT INTO external_game_listing (
    run_id, page_number, ordinal, listing_key, title, platform_text,
    release_year, selection_status, exclusion_reason, priority,
    analysis_status, license_status, source_url
)
SELECT r.id, s.page, row_number() OVER (PARTITION BY s.page ORDER BY s.listing_key),
       s.listing_key, s.title, s.platforms, s.year, s.selection_status,
       NULLIF(s.exclusion_reason, ''), s.priority, s.analysis_status,
       s.license_status, s.source_url
FROM external_catalog_run AS r
JOIN myabandonware_listing_stage AS s ON true
WHERE r.source_name = 'myabandonware-puzzle'
ON CONFLICT (run_id, listing_key) DO UPDATE
SET title = EXCLUDED.title,
    platform_text = EXCLUDED.platform_text,
    release_year = EXCLUDED.release_year,
    selection_status = EXCLUDED.selection_status,
    exclusion_reason = EXCLUDED.exclusion_reason,
    priority = EXCLUDED.priority,
    analysis_status = EXCLUDED.analysis_status,
    license_status = EXCLUDED.license_status,
    source_url = EXCLUDED.source_url;

COMMIT;
