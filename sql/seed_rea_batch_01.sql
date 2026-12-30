BEGIN;
SET search_path = catalog, pg_catalog;

INSERT INTO source (title, kind, url, accessed_on)
SELECT 'REA local artifact analysis — batch 01', 'manual',
       'file:///STORAGE/projects/games/gamesdatabase/analysis/rea/local_batch_01.json', CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM source
    WHERE title = 'REA local artifact analysis — batch 01'
);

INSERT INTO evidence (source_id, locator, note)
SELECT s.id, '3d-lemmings-winterland.overview',
       'REA/Ghidra 12.1.4. Artifact c3cbd1ceaeac47025391c2ffd383ea79e4d22fad66a4969eb5d453b1d9fe5ba7.'
FROM source AS s
WHERE s.title = 'REA local artifact analysis — batch 01'
ON CONFLICT (source_id, locator) DO NOTHING;

INSERT INTO evidence (source_id, locator, note)
SELECT s.id, '3d-lemmings-winterland.pseudocode.FUN_1000_0210',
       'REA decompiler output. Static observation only. No runtime emulation.'
FROM source AS s
WHERE s.title = 'REA local artifact analysis — batch 01'
ON CONFLICT (source_id, locator) DO NOTHING;

INSERT INTO external_artifact (
    listing_id, path, sha256, size_bytes, artifact_kind, license_status
)
SELECT l.id,
       '/STORAGE/games/abandonware/extracted/3d-lemmings-winterland/lemmi3d/L3D.EXE',
       'c3cbd1ceaeac47025391c2ffd383ea79e4d22fad66a4969eb5d453b1d9fe5ba7',
       148061, 'executable', 'restricted'
FROM external_game_listing AS l
JOIN external_catalog_run AS r ON r.id = l.run_id
WHERE r.source_name = 'myabandonware-puzzle'
  AND l.listing_key = 'myabandonware-puzzle-3-33'
ON CONFLICT (listing_id, sha256) DO NOTHING;

INSERT INTO reverse_engineering_run (
    artifact_id, tool, tool_version, status, started_at, finished_at, report_path
)
SELECT a.id, 'rea', 'REA workflow / Ghidra 12.1.4', 'complete', now(), now(),
       'analysis/rea/local_batch_01.json'
FROM external_artifact AS a
JOIN external_game_listing AS l ON l.id = a.listing_id
WHERE l.listing_key = 'myabandonware-puzzle-3-33'
  AND a.sha256 = 'c3cbd1ceaeac47025391c2ffd383ea79e4d22fad66a4969eb5d453b1d9fe5ba7'
  AND NOT EXISTS (
      SELECT 1 FROM reverse_engineering_run rr WHERE rr.artifact_id = a.id AND rr.tool = 'rea'
  );

INSERT INTO reverse_engineering_observation (
    run_id, observation_kind, locator, summary, details, confidence, evidence_id
)
SELECT rr.id, x.kind, x.locator, x.summary, x.details::jsonb, x.confidence, ev.id
FROM reverse_engineering_run AS rr
JOIN external_artifact AS a ON a.id = rr.artifact_id
JOIN external_game_listing AS l ON l.id = a.listing_id
JOIN source AS s ON s.title = 'REA local artifact analysis — batch 01'
CROSS JOIN LATERAL (VALUES
    ('overview', 'REA:binary_overview',
     'DOS MZ x86 executable. REA found 389 procedures, 188 defined strings and 6 segments.',
     '{"format":"dos-mz","architecture":"x86","procedure_count":389,"string_count":188,"segment_count":6}'::text, 0.99::numeric,
     '3d-lemmings-winterland.overview'),
    ('asset', 'REA:string:levels',
     'String inventory names level.000 and blk.000 assets, plus Scene000 and title/loading resources.',
     '{"paths":["Levels\\\\level.000","Levels\\\\blk.000","GFX\\\\Scene000.RNC","GFX\\\\Title.rnc","GFX\\\\Loading.rnc"]}'::text, 0.96::numeric,
     '3d-lemmings-winterland.overview'),
    ('mechanic', 'REA:pseudocode:FUN_1000_0210',
     'Decompiled loop initializes state, advances a repeated update cycle, decrements a countdown, calls update routines and transitions when level state changes.',
     '{"procedure":"0x10210","observed":"fixed-step loop, countdown, update calls, level transition branch"}'::text, 0.78::numeric,
     '3d-lemmings-winterland.pseudocode.FUN_1000_0210'),
    ('mechanic', 'REA:string:role-and-goal',
     'UI strings expose lemming-handler role, number of lemmings, saved count, next level, bomber and exit/save actions.',
     '{"strings":["You Are Now A Fully Qualified Lemming Handler","Number Of Lemmings","To Be Saved","Next Level","Bomber","EXIT AND SAVE"]}'::text, 0.94::numeric,
     '3d-lemmings-winterland.overview'),
    ('fact', 'REA:hardware-constraints',
     'Binary reports 80386-or-better, EMS and MSCDEX/CD-ROM requirements, with reduced or extended sound modes.',
     '{"cpu":"80386+","memory":"EMS","media":"MSCDEX CD-ROM","sound_modes":["standard","extended","reduced"]}'::text, 0.93::numeric,
     '3d-lemmings-winterland.overview')
) AS x(kind, locator, summary, details, confidence, evidence_locator)
JOIN evidence AS ev ON ev.source_id = s.id AND ev.locator = x.evidence_locator
WHERE rr.tool = 'rea'
  AND l.listing_key = 'myabandonware-puzzle-3-33'
ON CONFLICT (run_id, observation_kind, locator) DO UPDATE
SET summary = EXCLUDED.summary, details = EXCLUDED.details,
    confidence = EXCLUDED.confidence, evidence_id = EXCLUDED.evidence_id;

UPDATE external_game_listing AS l
SET analysis_status = 'mapped', license_status = 'restricted'
FROM external_catalog_run AS r
WHERE r.id = l.run_id
  AND r.source_name = 'myabandonware-puzzle'
  AND l.listing_key = 'myabandonware-puzzle-3-33';

COMMIT;
