-- Run in a single psql session before EXECUTE. Parameters are described in README.md.

PREPARE minigames_by_pattern (catalog.slug, catalog.tree_path, catalog.slug, integer, integer) AS
SELECT c.*, p.id AS pattern_id, p.code AS pattern_code
FROM catalog.design_pattern AS p
JOIN catalog.variant_pattern AS vp ON vp.pattern_id = p.id
JOIN catalog.element_context AS c ON c.variant_id = vp.variant_id
WHERE p.code = $1
  AND c.element_kind = 'minigame'
  AND ($2 IS NULL
       OR catalog.context_has_term(c.variant_id, c.occurrence_id, 'theme', $2)
       OR catalog.context_has_term(c.scene_variant_id, c.scene_occurrence_id, 'theme', $2))
  AND ($3 IS NULL OR c.platform_code = $3)
  AND ($4 IS NULL OR c.release_year >= $4)
  AND ($5 IS NULL OR c.release_year <= $5)
ORDER BY c.release_year NULLS LAST, c.game_code, c.build_id, c.occurrence_path;

PREPARE thematic_adaptations (catalog.tree_path, catalog.content_language, text, catalog.slug) AS
SELECT d.document_id, d.revision, d.language, d.origin, d.generation_run_id,
       d.title AS adaptation_title, d.body AS adaptation_body,
       a.id AS adaptation_id, p.code AS pattern_code,
       ts_rank(d.search_vector, catalog.text_query($2, $3)) AS rank,
       c.*
FROM catalog.search_document AS d
JOIN catalog.adaptation AS a ON a.id = d.adaptation_id
JOIN catalog.element_context AS c ON c.variant_id = a.variant_id
LEFT JOIN catalog.design_pattern AS p ON p.id = a.pattern_id
WHERE d.kind = 'adaptation' AND d.language = $2
  AND ($3 IS NULL OR d.search_vector @@ catalog.text_query($2, $3))
  AND ($4 IS NULL OR c.platform_code = $4)
  AND EXISTS (
      SELECT 1 FROM catalog.adaptation_theme AS t
      WHERE t.adaptation_id = a.id AND catalog.term_matches($1, t.term_path)
  )
ORDER BY rank DESC NULLS LAST, d.document_id, c.build_id, c.occurrence_id;

PREPARE combat_by_number (
    catalog.tree_path, catalog.slug, numeric, catalog.slug, catalog.slug
) AS
SELECT c.*, o.id AS observation_id, o.fact_code, o.value_number, fd.unit_code,
       o.mode, o.difficulty, o.context_details, o.method, ev.locator AS fact_locator,
       ev.source_title AS fact_source_title, ev.source_url AS fact_source_url
FROM catalog.fact_observation AS o
JOIN catalog.fact_definition AS fd ON fd.code = o.fact_code
JOIN catalog.element_context AS c
  ON c.build_id = o.build_id AND c.variant_id = o.variant_id
 AND (o.occurrence_id IS NULL OR o.occurrence_id = c.occurrence_id)
JOIN catalog.cited_evidence AS ev ON ev.id = o.evidence_id
WHERE c.element_kind = 'combat'
  AND ($1 IS NULL OR catalog.context_has_term(c.variant_id, c.occurrence_id, 'combat-type', $1))
  AND o.fact_code = $2 AND o.value_number <= $3
  AND ($4 IS NULL OR o.mode = $4)
  AND ($5 IS NULL OR o.difficulty = $5)
ORDER BY o.value_number, o.id, c.occurrence_id;

PREPARE stories_and_characters (
    catalog.tree_path, catalog.tree_path, catalog.tree_path, catalog.tree_path
) AS
SELECT c.*
FROM catalog.element_context AS c
WHERE (
    (c.element_kind IN ('story', 'arc')
     AND ($1 IS NULL OR catalog.context_has_term(c.variant_id, c.occurrence_id, 'story-type', $1)))
    OR (c.element_kind = 'character'
        AND ($2 IS NULL OR catalog.context_has_term(c.variant_id, c.occurrence_id, 'character-archetype', $2)))
)
AND ($3 IS NULL OR catalog.context_has_term(c.variant_id, c.occurrence_id, 'setting-period', $3))
AND (
    $4 IS NULL OR catalog.context_has_term(c.variant_id, c.occurrence_id, 'visual-style', $4)
    OR EXISTS (
        SELECT 1
        FROM catalog.build_variant AS bv
        JOIN catalog.element AS e ON e.id = bv.element_id
        WHERE bv.build_id = c.build_id AND e.kind = 'overview'
          AND catalog.context_has_term(bv.variant_id, NULL, 'visual-style', $4)
    )
)
ORDER BY c.game_code, c.element_kind, c.element_code, c.build_id, c.occurrence_path;

PREPARE scene_paths (bigint, catalog.tree_path, integer) AS
WITH RECURSIVE walk AS (
    SELECT o.build_id, o.id AS occurrence_id, 0 AS depth,
           ARRAY[o.id] AS visited_ids, ARRAY[o.path] AS route,
           ARRAY[]::text[] AS conditions, ARRAY[]::bigint[] AS transition_evidence_ids
    FROM catalog.occurrence AS o
    WHERE o.build_id = $1 AND o.path = $2
    UNION ALL
    SELECT next_occurrence.build_id, next_occurrence.id, w.depth + 1,
           w.visited_ids || next_occurrence.id, w.route || next_occurrence.path,
           array_append(w.conditions, edge.condition_text),
           w.transition_evidence_ids || edge.evidence_id
    FROM walk AS w
    JOIN catalog.occurrence_relation AS edge
      ON edge.build_id = w.build_id AND edge.from_occurrence_id = w.occurrence_id
     AND edge.kind = 'transition'
    JOIN catalog.occurrence AS next_occurrence
      ON next_occurrence.build_id = edge.build_id AND next_occurrence.id = edge.to_occurrence_id
    WHERE w.depth < $3 AND next_occurrence.id <> ALL (w.visited_ids)
)
SELECT c.*, w.depth, w.route, w.conditions, w.transition_evidence_ids
FROM walk AS w
JOIN catalog.element_context AS c ON c.build_id = w.build_id AND c.occurrence_id = w.occurrence_id
ORDER BY w.depth, w.route, w.conditions;

PREPARE compare_variants (catalog.slug, catalog.slug) AS
SELECT g.id AS game_id, g.title AS game_title, g.is_fixture,
       e.id AS element_id, e.code AS element_code,
       ed.id AS edition_id, ed.title AS edition_title, ed.kind AS edition_kind,
       r.id AS release_id, r.platform_code, r.release_year, r.release_month, r.release_day,
       b.id AS build_id, b.code AS build_code, b.version_label,
       v.id AS variant_id, v.code AS variant_code, v.title AS variant_title,
       ev.id AS evidence_id, ev.source_title, ev.source_url, ev.locator AS evidence_locator
FROM catalog.game AS g
JOIN catalog.element AS e ON e.game_id = g.id
JOIN catalog.build_variant AS bv ON bv.element_id = e.id
JOIN catalog.variant AS v ON v.id = bv.variant_id
JOIN catalog.build AS b ON b.id = bv.build_id
JOIN catalog.game_release AS r ON r.id = b.release_id
JOIN catalog.edition AS ed ON ed.id = r.edition_id
JOIN catalog.cited_evidence AS ev ON ev.id = bv.evidence_id
WHERE g.code = $1 AND e.code = $2
ORDER BY r.release_year NULLS LAST, r.release_month NULLS LAST, r.release_day NULLS LAST, b.id;

PREPARE search_catalog (catalog.content_language, text, catalog.slug, boolean, boolean) AS
SELECT d.document_id, d.kind AS document_kind, d.language, d.revision, d.origin,
       d.title AS document_title, d.body AS document_body, d.pattern_id,
       d.adaptation_id, d.generation_run_id,
       ts_rank(d.search_vector, catalog.text_query($1, $2)) AS rank,
       d.evidence_id AS document_evidence_id, d.source_title AS document_source_title,
       d.source_url AS document_source_url, d.evidence_locator AS document_evidence_locator,
       c.*
FROM catalog.search_document AS d
LEFT JOIN LATERAL (
    SELECT d.variant_id WHERE d.variant_id IS NOT NULL
    UNION ALL
    SELECT vp.variant_id FROM catalog.variant_pattern AS vp
    WHERE d.kind = 'pattern' AND vp.pattern_id = d.pattern_id
) AS link ON true
LEFT JOIN catalog.element_context AS c ON c.variant_id = link.variant_id
WHERE d.language = $1
  AND d.search_vector @@ catalog.text_query($1, $2)
  AND ($3 IS NULL OR c.element_kind = $3)
  AND (d.kind <> 'adaptation' OR $4)
  AND ($5 OR c.is_fixture IS FALSE)
ORDER BY rank DESC, d.document_id, c.build_id, c.occurrence_id;
