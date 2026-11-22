BEGIN;
SET LOCAL search_path = catalog, pg_catalog, pg_temp;

CREATE TEMP TABLE bench_game ON COMMIT DROP AS
SELECT n, 10000000000::bigint + n * 16 AS id
FROM generate_series(1, 1250) AS n;
ALTER TABLE bench_game ADD PRIMARY KEY (id);

INSERT INTO source (id, title, kind, author)
VALUES (10000000000, 'Carga sintética para benchmark AGE', 'fixture', 'Piloto AGE');

INSERT INTO evidence (id, source_id, locator)
VALUES (10000000000, 10000000000, 'cenários gerados');

INSERT INTO game (id, code, title, is_fixture)
SELECT id, 'benchmark-' || n, 'Jogo sintético ' || n, true FROM bench_game;

INSERT INTO edition (id, game_id, code, title, kind)
SELECT id, id, 'original', 'Edição original', 'original' FROM bench_game;

INSERT INTO game_release (id, game_id, edition_id, platform_code, channel, release_year, evidence_id)
SELECT id, id, id, 'windows', 'digital', 2020, 10000000000 FROM bench_game;

INSERT INTO build (id, game_id, release_id, code, evidence_id)
SELECT id, id, id, 'v1', 10000000000 FROM bench_game;

CREATE TEMP TABLE bench_elements ON COMMIT DROP AS
SELECT g.id AS game_id, g.id + e.offset_id AS id, g.n, e.*
FROM bench_game AS g
CROSS JOIN (VALUES
    (0, 'overview', 'visao-geral', NULL, NULL),
    (1, 'combat', 'arena', 'arena', 1),
    (2, 'ability', 'geada', 'arena/geada', 1),
    (3, 'effect', 'congelamento', 'arena/congelamento', 2),
    (4, 'effect', 'calor', 'arena/calor', 3),
    (5, 'effect', 'abafamento', 'arena/abafamento', 4),
    (6, 'minigame', 'conectar', 'conectar', 2),
    (7, 'minigame', 'estabilizar', 'estabilizar', 3)
) AS e(offset_id, kind, code, path, position);

INSERT INTO element (id, game_id, kind, code)
SELECT id, game_id, kind, code FROM bench_elements;

INSERT INTO variant (id, game_id, element_id, code, title)
SELECT id, game_id, id, 'padrao', initcap(code) FROM bench_elements;

INSERT INTO build_variant (build_id, element_id, variant_id, game_id, evidence_id)
SELECT game_id, id, id, game_id, 10000000000 FROM bench_elements;

INSERT INTO occurrence (id, build_id, variant_id, path, position, evidence_id)
SELECT id, game_id, id, path, position, 10000000000
FROM bench_elements
WHERE path IS NOT NULL;

INSERT INTO occurrence_relation (id, build_id, from_occurrence_id, to_occurrence_id, kind, evidence_id)
SELECT g.id + r.offset_id, g.id, g.id + r.origin, g.id + r.destination, r.kind, 10000000000
FROM bench_game AS g
CROSS JOIN (VALUES
    (0, 1, 2, 'uses_ability'),
    (1, 2, 3, 'applies_effect'),
    (2, 4, 3, 'counters_effect'),
    (3, 5, 4, 'counters_effect'),
    (4, 5, 3, 'counters_effect')
) AS r(offset_id, origin, destination, kind);

INSERT INTO variant_term (variant_id, facet_code, term_path, evidence_id)
SELECT e.id, t.facet, t.term_path, 10000000000
FROM bench_elements AS e
CROSS JOIN LATERAL (VALUES
    (e.offset_id = 0 AND e.n % 2 = 0, 'narrative-tone', 'epic'),
    (e.offset_id = 1 AND e.n % 3 <> 0, 'combat-type', 'turn-based/tactical'),
    (e.offset_id = 1 AND e.n % 3 = 0, 'combat-type', 'real-time'),
    (e.offset_id = 2, 'ability-type', 'spell'),
    (e.offset_id = 3, 'effect-type', 'immobilization/freezing'),
    (e.offset_id = 4, 'effect-type', 'warmth'),
    (e.offset_id = 5, 'effect-type', 'dimming'),
    (e.offset_id = 6 AND e.n % 5 <> 0, 'theme', 'technology/electronics-repair'),
    (e.offset_id = 7 OR (e.offset_id = 6 AND e.n % 5 = 0), 'theme', 'technology/power-restoration')
) AS t(include, facet, term_path)
WHERE t.include;

INSERT INTO variant_pattern (variant_id, pattern_id, evidence_id)
SELECT id, CASE offset_id WHEN 6 THEN -1001 ELSE -1002 END, 10000000000
FROM bench_elements
WHERE offset_id IN (6, 7);

COMMIT;
ANALYZE;
