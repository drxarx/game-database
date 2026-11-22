\set ON_ERROR_STOP on
\pset pager off
\ir queries.sql
\ir parameters.sql

\echo '\nFeitiço de uma batalha por turnos de um jogo épico'
CREATE TEMP TABLE spells AS EXECUTE graph_spells(:'spell_terms');
SELECT g.title AS jogo, b.code AS build, battle.title AS batalha, ability.title AS habilidade,
       d.body AS explicacao, ev.source_title AS fonte, ev.locator AS localizador
FROM spells AS s
JOIN catalog.build AS b ON b.id = s.build_id
JOIN catalog.game AS g ON g.id = b.game_id
JOIN catalog.occurrence AS bo ON bo.id = s.battle_id
JOIN catalog.variant AS battle ON battle.id = bo.variant_id
JOIN catalog.occurrence AS ao ON ao.id = s.ability_id
JOIN catalog.variant AS ability ON ability.id = ao.variant_id
JOIN catalog.occurrence_relation AS r ON r.id = s.use_id
JOIN catalog.cited_evidence AS ev ON ev.id = r.evidence_id
LEFT JOIN catalog.search_document AS d
    ON d.variant_id = ability.id AND d.kind = 'explanation' AND d.language = 'pt-BR';

\echo '\nEfeito do feitiço e sequência de neutralização'
CREATE TEMP TABLE counters AS EXECUTE graph_counters(:'geada');
SELECT label.route AS cadeia, f.value_number AS duracao, def.unit_code AS unidade,
       links.evidence AS evidencia_das_relacoes
FROM counters AS c
JOIN catalog.occurrence_relation AS applies ON applies.id = c.applies_id
JOIN catalog.fact_observation AS f ON f.occurrence_id = applies.to_occurrence_id AND f.fact_code = 'effect-duration'
JOIN catalog.fact_definition AS def ON def.code = f.fact_code
CROSS JOIN LATERAL (
    SELECT string_agg(v.title, ' / ' ORDER BY ord) AS route
    FROM jsonb_array_elements_text(c.effects) WITH ORDINALITY AS node(key, ord)
    JOIN catalog.occurrence AS o ON o.id = node.key::bigint
    JOIN catalog.variant AS v ON v.id = o.variant_id
) AS label
CROSS JOIN LATERAL (
    SELECT string_agg(ev.source_title || ' [' || ev.locator || ']', ' / ' ORDER BY ord) AS evidence
    FROM jsonb_array_elements_text(jsonb_build_array(c.applies_id) || c.counters)
         WITH ORDINALITY AS edge(key, ord)
    JOIN catalog.occurrence_relation AS r ON r.id = edge.key::bigint
    JOIN catalog.cited_evidence AS ev ON ev.id = r.evidence_id
) AS links
ORDER BY jsonb_array_length(c.effects);

\echo '\nMinigame de outro tema apoiado pelo mesmo padrão'
CREATE TEMP TABLE minigames AS EXECUTE graph_minigames(:'gerador', 'technology/power-restoration');
SELECT ctx.game_title AS jogo, ctx.element_title AS minigame, ctx.scene_title AS cena,
       term.name AS tema, p.code AS padrao, ev.source_title AS fonte, ev.locator AS localizador
FROM minigames AS m
JOIN catalog.element_context AS ctx ON ctx.build_id = m.build_id AND ctx.variant_id = m.variant_id
    AND ctx.occurrence_id IS NOT DISTINCT FROM m.occurrence_id
JOIN catalog.design_pattern AS p ON p.id = m.pattern_id
JOIN catalog.term_name AS term ON term.facet_code = 'theme' AND term.term_path = m.term_path
    AND term.language = 'pt-BR' AND term.is_preferred
JOIN catalog.cited_evidence AS ev ON ev.id = m.theme_evidence_id;

\echo '\nAnalogia criativa pela família de efeitos, com evidência nos dois lados'
CREATE TEMP TABLE analogies AS EXECUTE graph_effect_analogies(:'efeito_geada');
SELECT v.title AS referencia, g.title AS jogo, a.base_effect_term, a.ability_effect_term,
       base_evidence.locator AS evidencia_original, other_evidence.locator AS evidencia_referencia
FROM analogies AS a
JOIN catalog.occurrence AS o ON o.id = a.ability_id
JOIN catalog.variant AS v ON v.id = o.variant_id
JOIN catalog.game AS g ON g.id = v.game_id
JOIN catalog.occurrence_relation AS base ON base.id = a.base_effect_link
JOIN catalog.cited_evidence AS base_evidence ON base_evidence.id = base.evidence_id
JOIN catalog.occurrence_relation AS other ON other.id = a.ability_effect_link
JOIN catalog.cited_evidence AS other_evidence ON other_evidence.id = other.evidence_id;
