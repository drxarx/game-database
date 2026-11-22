\set ON_ERROR_STOP on
\ir queries.sql
\ir parameters.sql
BEGIN;
SET LOCAL plpgsql.check_asserts = on;
\ir parity.sql

CREATE TEMP TABLE effect_analogies AS EXECUTE graph_effect_analogies(:'efeito_geada');

DO $test$
BEGIN
    ASSERT (SELECT array_agg(ability_id) FROM age_spells_result)
        IS NOT DISTINCT FROM ARRAY[-41012]::bigint[],
        'A busca deve excluir feitiços em tempo real, na mesma build ou em outra build';
    ASSERT (SELECT use_id = -41010 AND battle_id = -41010 AND build_id = -41000 FROM age_spells_result)
        IS TRUE, 'A busca deve retornar a batalha, a build e a relação que serve de evidência';
    ASSERT (SELECT jsonb_agg(effects ORDER BY jsonb_array_length(effects)) FROM age_counters_result)
        IS NOT DISTINCT FROM '[[-41020,-41021],[-41020,-41021,-41022]]'::jsonb,
        'A cadeia deve percorrer dois níveis e excluir a ancoragem parecida sem uma relação de neutralização';
    ASSERT (SELECT jsonb_agg(counters ORDER BY jsonb_array_length(counters)) FROM age_counters_result)
        IS NOT DISTINCT FROM '[[-41014],[-41014,-41015]]'::jsonb,
        'A cadeia deve carregar as relações que sustentam cada passo';
    ASSERT (SELECT array_agg(variant_id) FROM age_minigames_result)
        IS NOT DISTINCT FROM ARRAY[-2101]::bigint[],
        'O padrão deve cruzar jogos e excluir o minigame de reflexo com o mesmo tema';
    ASSERT (SELECT scene_occurrence_id = -2102
        AND term_path = 'technology/electronics-repair'
        AND theme_evidence_id = -2001 AND matched_evidence_id = -2001
        FROM age_minigames_result) IS TRUE, 'O resultado deve preservar cena, tema e evidência';
    ASSERT (SELECT array_agg(ability_id) FROM effect_analogies)
        IS NOT DISTINCT FROM ARRAY[-41100]::bigint[],
        'O efeito compartilhado deve encontrar o torno como analogia entre jogos';
    ASSERT (SELECT count(*) FROM catalog.occurrence_relation AS r
        JOIN catalog.cited_evidence AS ev ON ev.id = r.evidence_id
        WHERE r.id IN (-41010, -41013, -41014, -41015, -41016)) = 5,
        'As relações da projeção precisam ter evidência recuperável';
    ASSERT (SELECT f.value_number = 2 AND d.unit_code = 'turns'
        FROM catalog.fact_observation AS f
        JOIN catalog.fact_definition AS d ON d.code = f.fact_code
        WHERE f.id = -41004) IS TRUE, 'A recuperação deve manter o fato tipado no catálogo';

    BEGIN
        INSERT INTO catalog.occurrence_relation (build_id, from_occurrence_id, to_occurrence_id, kind, evidence_id)
        VALUES (-41000, -41010, -41014, 'uses_ability', -41001);
        RAISE EXCEPTION 'Aceitou uso de habilidade de outra build';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;
END;
$test$;

INSERT INTO catalog.occurrence_relation (id, build_id, from_occurrence_id, to_occurrence_id, kind, evidence_id)
VALUES (-41999, -41000, -41012, -41020, 'uses_ability', -41001);
DO $test$
BEGIN
    ASSERT EXISTS (SELECT FROM catalog_graph.invalid_relationship WHERE id = -41999),
        'A validação precisa detectar os tipos inválidos antes de projetar';
END;
$test$;

ROLLBACK;
\echo 'OK: paridade, escopo de build, contra-efeitos, analogias e evidências.'
