BEGIN;
CREATE EXTENSION IF NOT EXISTS age;
CREATE SCHEMA IF NOT EXISTS catalog_graph;

INSERT INTO catalog.element_kind (code, name) VALUES
    ('ability', 'Habilidade'),
    ('effect', 'Efeito')
ON CONFLICT DO NOTHING;

INSERT INTO catalog.facet (code, name) VALUES
    ('ability-type', 'Tipo de habilidade'),
    ('effect-type', 'Tipo de efeito'),
    ('narrative-tone', 'Tom narrativo')
ON CONFLICT DO NOTHING;

INSERT INTO catalog.unit_of_measure (code, name) VALUES ('turns', 'turnos')
ON CONFLICT DO NOTHING;

INSERT INTO catalog.fact_definition (code, name, value_type, unit_code)
VALUES ('effect-duration', 'Duração do efeito', 'number', 'turns')
ON CONFLICT DO NOTHING;

CREATE TEMP TABLE design_terms (facet_code catalog.slug, path catalog.tree_path, pt text, en text)
ON COMMIT DROP;
INSERT INTO design_terms VALUES
    ('ability-type', 'spell', 'Feitiço', 'Spell'),
    ('ability-type', 'device', 'Dispositivo', 'Device'),
    ('effect-type', 'immobilization', 'Imobilização', 'Immobilization'),
    ('effect-type', 'immobilization/freezing', 'Congelamento', 'Freezing'),
    ('effect-type', 'immobilization/snare', 'Aprisionamento', 'Snare'),
    ('effect-type', 'warmth', 'Aquecimento', 'Warmth'),
    ('effect-type', 'dimming', 'Abafamento', 'Dimming'),
    ('narrative-tone', 'epic', 'Épico', 'Epic');

INSERT INTO catalog.term (facet_code, path)
SELECT facet_code, path FROM design_terms
ON CONFLICT DO NOTHING;

INSERT INTO catalog.term_name (facet_code, term_path, language, name, is_preferred)
SELECT t.facet_code, t.path, label.language, label.name, true
FROM design_terms AS t
CROSS JOIN LATERAL (VALUES ('pt-BR', t.pt), ('en', t.en)) AS label (language, name)
ON CONFLICT DO NOTHING;

ALTER TABLE catalog.occurrence_relation DROP CONSTRAINT occurrence_relation_kind_check;
ALTER TABLE catalog.occurrence_relation ADD CONSTRAINT occurrence_relation_kind_check
    CHECK (kind IN (
        'transition', 'requires', 'features', 'uses',
        'uses_ability', 'applies_effect', 'counters_effect'
    ));

-- Keep the endpoint rule together with the projected relationship name.
CREATE OR REPLACE VIEW catalog_graph.relationship_type
    (kind, graph_label, source_kind, target_kind) AS
VALUES
    ('transition', 'TRANSITA_PARA', NULL::text, NULL::text),
    ('requires', 'REQUER', NULL, NULL),
    ('features', 'APRESENTA', NULL, NULL),
    ('uses', 'USA', NULL, NULL),
    ('uses_ability', 'USA_HABILIDADE', 'combat', 'ability'),
    ('applies_effect', 'APLICA_EFEITO', 'ability', 'effect'),
    ('counters_effect', 'NEUTRALIZA_EFEITO', 'effect', 'effect');

CREATE OR REPLACE VIEW catalog_graph.invalid_relationship AS
SELECT r.id, r.kind, source.kind AS source_kind, target.kind AS target_kind
FROM catalog.occurrence_relation AS r
JOIN catalog.occurrence AS origin ON origin.id = r.from_occurrence_id
JOIN catalog.occurrence AS destination ON destination.id = r.to_occurrence_id
JOIN catalog.variant AS origin_variant ON origin_variant.id = origin.variant_id
JOIN catalog.variant AS destination_variant ON destination_variant.id = destination.variant_id
JOIN catalog.element AS source ON source.id = origin_variant.element_id
JOIN catalog.element AS target ON target.id = destination_variant.element_id
LEFT JOIN catalog_graph.relationship_type AS t ON t.kind = r.kind
WHERE t.kind IS NULL OR (
    t.source_kind IS NOT NULL AND (source.kind <> t.source_kind OR target.kind <> t.target_kind)
);

COMMIT;
