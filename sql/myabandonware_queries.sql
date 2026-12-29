SET search_path = catalog, pg_catalog;

-- Coverage by source page.
SELECT page_number, expected_listing_count, observed_listing_count, status, source_url
FROM external_catalog_page
WHERE run_id = (SELECT id FROM external_catalog_run WHERE source_name = 'myabandonware-puzzle')
  AND status <> 'complete'
ORDER BY page_number;

-- Highest-value candidates waiting for a licensed artifact.
SELECT listing_key, title, platform_text, release_year, priority, source_url
FROM external_game_listing
WHERE selection_status = 'candidate'
  AND priority = 'high'
  AND analysis_status = 'blocked_no_licensed_artifact'
ORDER BY release_year NULLS LAST, title
LIMIT 100;

-- Exclusion audit.
SELECT exclusion_reason, count(*)
FROM external_game_listing
WHERE selection_status = 'excluded'
GROUP BY exclusion_reason
ORDER BY count(*) DESC, exclusion_reason;

-- Games that reached REA and still need modeled facts.
SELECT l.listing_key, l.title, a.sha256, r.id AS reverse_engineering_run_id,
       r.status, count(o.id) AS observation_count
FROM external_game_listing AS l
JOIN external_artifact AS a ON a.listing_id = l.id
JOIN reverse_engineering_run AS r ON r.artifact_id = a.id
LEFT JOIN reverse_engineering_observation AS o ON o.run_id = r.id
GROUP BY l.listing_key, l.title, a.sha256, r.id, r.status
ORDER BY l.title;
