LOAD 'age';
SET search_path = ag_catalog, pg_catalog, pg_temp;

PREPARE sql_spells (catalog.tree_path, catalog.tree_path, catalog.tree_path) AS
SELECT DISTINCT r.build_id, r.from_occurrence_id AS battle_id,
       r.to_occurrence_id AS ability_id, r.id AS use_id
FROM catalog.occurrence_relation AS r
JOIN catalog.occurrence AS battle ON battle.id = r.from_occurrence_id
JOIN catalog.occurrence AS ability ON ability.id = r.to_occurrence_id
WHERE r.kind = 'uses_ability'
  AND EXISTS (
      SELECT 1 FROM catalog.variant_term AS combat
      WHERE combat.variant_id = battle.variant_id AND combat.facet_code = 'combat-type'
        AND catalog.term_matches($1, combat.term_path)
  )
  AND EXISTS (
      SELECT 1 FROM catalog.variant_term AS type
      WHERE type.variant_id = ability.variant_id AND type.facet_code = 'ability-type'
        AND catalog.term_matches($2, type.term_path)
  )
  AND EXISTS (
      SELECT 1 FROM catalog.build_variant AS bv
      JOIN catalog.element AS e ON e.id = bv.element_id AND e.kind = 'overview'
      JOIN catalog.variant_term AS tone ON tone.variant_id = bv.variant_id
      WHERE bv.build_id = r.build_id AND tone.facet_code = 'narrative-tone'
        AND catalog.term_matches($3, tone.term_path)
  );

PREPARE graph_spells (agtype) AS
SELECT build_key::text::bigint AS build_id, battle_key::text::bigint AS battle_id,
       ability_key::text::bigint AS ability_id, use_id::bigint
FROM cypher('game_design', $cypher$
    MATCH (build:Build)-[:TEM_VARIANTE]->(overview:Variant {kind: 'overview'})
          -[:CLASSIFICADA_COMO]->(tone:Term)
    WHERE tone.key = $tone OR tone.key STARTS WITH ($tone + '/')
    MATCH (build)-[:TEM_OCORRENCIA]->(battle:Occurrence)-[use:USA_HABILIDADE]->(ability:Occurrence)
    MATCH (battle)-[:OCORRE_COMO]->(:Variant)-[:CLASSIFICADA_COMO]->(combat:Term)
    WHERE combat.key = $combat OR combat.key STARTS WITH ($combat + '/')
    MATCH (ability)-[:OCORRE_COMO]->(:Variant)-[:CLASSIFICADA_COMO]->(type:Term)
    WHERE type.key = $ability OR type.key STARTS WITH ($ability + '/')
    RETURN DISTINCT build.key, battle.key, ability.key, use.relation_id
$cypher$, $1) AS result(build_key agtype, battle_key agtype, ability_key agtype, use_id agtype);

PREPARE sql_counters (bigint) AS
WITH RECURSIVE paths AS (
    SELECT e.id AS applies_id, e.build_id, e.to_occurrence_id AS current_effect,
           ARRAY[e.to_occurrence_id] AS effects, ARRAY[]::bigint[] AS counters
    FROM catalog.occurrence_relation AS e
    WHERE e.from_occurrence_id = $1 AND e.kind = 'applies_effect'
    UNION ALL
    SELECT p.applies_id, p.build_id, e.from_occurrence_id,
           p.effects || e.from_occurrence_id, p.counters || e.id
    FROM paths AS p
    JOIN catalog.occurrence_relation AS e
      ON e.build_id = p.build_id AND e.to_occurrence_id = p.current_effect AND e.kind = 'counters_effect'
    WHERE cardinality(p.counters) < 3 AND e.from_occurrence_id <> ALL (p.effects)
)
SELECT applies_id, to_jsonb(effects) AS effects, to_jsonb(counters) AS counters
FROM paths
WHERE cardinality(counters) > 0;

PREPARE graph_counters (agtype) AS
SELECT applies_id::bigint,
       (SELECT jsonb_agg(effect::bigint ORDER BY ord)
        FROM jsonb_array_elements_text(effects::jsonb) WITH ORDINALITY AS n(effect, ord)) AS effects,
       counters::jsonb
FROM cypher('game_design', $cypher$
    MATCH (:Occurrence {key: $ability})-[applies:APLICA_EFEITO]->(base:Occurrence)
    MATCH path = (base)<-[:NEUTRALIZA_EFEITO*1..3]-(:Occurrence)
    RETURN applies.relation_id,
           [node IN nodes(path) | node.key],
           [edge IN relationships(path) | edge.relation_id]
$cypher$, $1) AS result(applies_id agtype, effects agtype, counters agtype)
WHERE jsonb_array_length(effects::jsonb) = (
    SELECT count(DISTINCT key) FROM jsonb_array_elements_text(effects::jsonb) AS n(key)
);

CREATE TEMP VIEW minigame_theme AS
SELECT c.game_id, c.variant_id, c.build_id, c.occurrence_id, c.scene_occurrence_id,
       t.term_path, t.evidence_id AS theme_evidence_id
FROM catalog.element_context AS c
CROSS JOIN LATERAL (
    SELECT term_path, evidence_id FROM catalog.variant_term
    WHERE variant_id IN (c.variant_id, c.scene_variant_id) AND facet_code = 'theme'
    UNION
    SELECT term_path, evidence_id FROM catalog.occurrence_term
    WHERE occurrence_id IN (c.occurrence_id, c.scene_occurrence_id) AND facet_code = 'theme'
) AS t
WHERE c.element_kind = 'minigame';

-- Resolve scene ancestry once, including for patterns shared by many variants.
PREPARE sql_minigames (bigint, catalog.tree_path) AS
WITH themes AS MATERIALIZED (
    SELECT * FROM minigame_theme
    WHERE NOT catalog.term_matches($2, term_path)
      AND NOT catalog.term_matches(term_path, $2)
)
SELECT c.*, matched.pattern_id, base.evidence_id AS base_evidence_id,
       matched.evidence_id AS matched_evidence_id
FROM catalog.variant_pattern AS base
JOIN catalog.variant_pattern AS matched ON matched.pattern_id = base.pattern_id
JOIN catalog.variant AS seed ON seed.id = base.variant_id
JOIN themes AS c ON c.variant_id = matched.variant_id AND c.game_id <> seed.game_id
WHERE base.variant_id = $1;

PREPARE graph_minigames (agtype, catalog.tree_path) AS
WITH patterns AS MATERIALIZED (
    SELECT seed_key::text::bigint AS seed_id, candidate_key::text::bigint AS variant_id,
           pattern_key::text::bigint AS pattern_id,
           base_evidence_id::bigint, matched_evidence_id::bigint
    FROM cypher('game_design', $cypher$
        MATCH (seed:Variant {key: $minigame, kind: 'minigame'})-[base:EXEMPLIFICA]->(pattern:Pattern)
              <-[matched:EXEMPLIFICA]-(candidate:Variant {kind: 'minigame'})
        RETURN seed.key, candidate.key, pattern.key, base.evidence_id, matched.evidence_id
    $cypher$, $1) AS result(seed_key agtype, candidate_key agtype, pattern_key agtype,
                           base_evidence_id agtype, matched_evidence_id agtype)
), themes AS MATERIALIZED (
    SELECT * FROM minigame_theme
    WHERE NOT catalog.term_matches($2, term_path)
      AND NOT catalog.term_matches(term_path, $2)
)
SELECT c.*, p.pattern_id, p.base_evidence_id, p.matched_evidence_id
FROM patterns AS p
JOIN catalog.variant AS seed ON seed.id = p.seed_id
JOIN themes AS c ON c.variant_id = p.variant_id AND c.game_id <> seed.game_id;

PREPARE graph_effect_analogies (agtype) AS
WITH links AS (
    SELECT base_key::text::bigint AS base_id, candidate_key::text::bigint AS ability_id,
           own_relation::bigint AS base_effect_link, other_relation::bigint AS ability_effect_link,
           base_term::text AS base_effect_term, candidate_term::text AS ability_effect_term
    FROM cypher('game_design', $cypher$
        MATCH (ability:Occurrence {key: $ability})-[own:APLICA_EFEITO]->(:Occurrence)
              -[:OCORRE_COMO]->(:Variant)-[:CLASSIFICADA_COMO]->(base:Term)
        WHERE base.key = $effect OR base.key STARTS WITH ($effect + '/')
        MATCH (candidate:Occurrence)-[other:APLICA_EFEITO]->(:Occurrence)
              -[:OCORRE_COMO]->(:Variant)-[:CLASSIFICADA_COMO]->(peer:Term)
        WHERE peer.key = $effect OR peer.key STARTS WITH ($effect + '/')
        RETURN DISTINCT ability.key, candidate.key, own.relation_id, other.relation_id, base.key, peer.key
    $cypher$, $1) AS result(base_key agtype, candidate_key agtype, own_relation agtype,
                           other_relation agtype, base_term agtype, candidate_term agtype)
)
SELECT links.*
FROM links
JOIN catalog.occurrence AS origin ON origin.id = links.base_id
JOIN catalog.build AS origin_build ON origin_build.id = origin.build_id
JOIN catalog.occurrence AS candidate ON candidate.id = links.ability_id
JOIN catalog.build AS candidate_build ON candidate_build.id = candidate.build_id
WHERE candidate_build.game_id <> origin_build.game_id;
