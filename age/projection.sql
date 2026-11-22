CREATE TEMP TABLE projected_vertex ON COMMIT DROP AS
SELECT vertex.*,
       row_number() OVER (PARTITION BY label ORDER BY key COLLATE "C") AS file_id
FROM (
    SELECT 'Game' AS label, id::text AS key, 'game' AS kind FROM catalog.game
    UNION ALL
    SELECT 'Build', id::text, 'build' FROM catalog.build
    UNION ALL
    SELECT 'Variant', v.id::text, e.kind FROM catalog.variant AS v
        JOIN catalog.element AS e ON e.id = v.element_id
    UNION ALL
    SELECT 'Occurrence', id::text, 'occurrence' FROM catalog.occurrence
    UNION ALL
    SELECT 'Term', facet_code || ':' || path, facet_code FROM catalog.term
    UNION ALL
    SELECT 'Pattern', id::text, kind FROM catalog.design_pattern
) AS vertex;
ALTER TABLE projected_vertex ADD PRIMARY KEY (label, key);

CREATE TEMP TABLE projected_edge ON COMMIT DROP AS
SELECT edge.*,
       source.file_id AS source_file_id, target.file_id AS target_file_id
FROM (
    SELECT 'TEM_BUILD' AS label,
        'Game' AS source_label, game_id::text AS source_key,
        'Build' AS target_label, id::text AS target_key,
        NULL::bigint AS relation_id, evidence_id
    FROM catalog.build
    UNION ALL
    SELECT 'TEM_VARIANTE', 'Build', build_id::text, 'Variant', variant_id::text, NULL, evidence_id
    FROM catalog.build_variant
    UNION ALL
    SELECT 'TEM_OCORRENCIA', 'Build', build_id::text, 'Occurrence', id::text, NULL, evidence_id
    FROM catalog.occurrence
    UNION ALL
    SELECT 'OCORRE_COMO', 'Occurrence', id::text, 'Variant', variant_id::text, NULL, evidence_id
    FROM catalog.occurrence
    UNION ALL
    SELECT 'CONTEM', 'Occurrence', parent.id::text, 'Occurrence', child.id::text, NULL, child.evidence_id
    FROM catalog.occurrence AS child
    JOIN catalog.occurrence AS parent ON parent.build_id = child.build_id AND parent.path = child.parent_path
    UNION ALL
    SELECT t.graph_label, 'Occurrence', r.from_occurrence_id::text,
        'Occurrence', r.to_occurrence_id::text, r.id, r.evidence_id
    FROM catalog.occurrence_relation AS r
    JOIN catalog_graph.relationship_type AS t ON t.kind = r.kind
    UNION ALL
    SELECT 'CLASSIFICADA_COMO', 'Variant', variant_id::text, 'Term',
        facet_code || ':' || term_path, NULL, evidence_id
    FROM catalog.variant_term
    UNION ALL
    SELECT 'CLASSIFICADA_COMO', 'Occurrence', occurrence_id::text, 'Term',
        facet_code || ':' || term_path, NULL, evidence_id
    FROM catalog.occurrence_term
    UNION ALL
    SELECT 'SUBTIPO_DE', 'Term', facet_code || ':' || path, 'Term',
        facet_code || ':' || parent_path, NULL, NULL
    FROM catalog.term
    WHERE parent_path IS NOT NULL
    UNION ALL
    SELECT 'EXEMPLIFICA', 'Variant', variant_id::text, 'Pattern', pattern_id::text, NULL, evidence_id
    FROM catalog.variant_pattern
) AS edge
LEFT JOIN projected_vertex AS source ON (source.label, source.key) = (edge.source_label, edge.source_key)
LEFT JOIN projected_vertex AS target ON (target.label, target.key) = (edge.target_label, edge.target_key);
ALTER TABLE projected_edge ALTER COLUMN source_file_id SET NOT NULL;
ALTER TABLE projected_edge ALTER COLUMN target_file_id SET NOT NULL;
