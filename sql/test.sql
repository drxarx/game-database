\set ON_ERROR_STOP on
\pset pager off
\ir seed.sql

CREATE TEMP VIEW pilot_counts AS
    SELECT 'source' AS entity, count(*) AS total FROM catalog.source
    UNION ALL SELECT 'evidence', count(*) FROM catalog.evidence
    UNION ALL SELECT 'game', count(*) FROM catalog.game
    UNION ALL SELECT 'edition', count(*) FROM catalog.edition
    UNION ALL SELECT 'release', count(*) FROM catalog.game_release
    UNION ALL SELECT 'build', count(*) FROM catalog.build
    UNION ALL SELECT 'element', count(*) FROM catalog.element
    UNION ALL SELECT 'variant', count(*) FROM catalog.variant
    UNION ALL SELECT 'presence', count(*) FROM catalog.build_variant
    UNION ALL SELECT 'occurrence', count(*) FROM catalog.occurrence
    UNION ALL SELECT 'relation', count(*) FROM catalog.occurrence_relation
    UNION ALL SELECT 'variant term', count(*) FROM catalog.variant_term
    UNION ALL SELECT 'occurrence term', count(*) FROM catalog.occurrence_term
    UNION ALL SELECT 'pattern', count(*) FROM catalog.design_pattern
    UNION ALL SELECT 'applied pattern', count(*) FROM catalog.variant_pattern
    UNION ALL SELECT 'observation', count(*) FROM catalog.fact_observation
    UNION ALL SELECT 'generation run', count(*) FROM catalog.generation_run
    UNION ALL SELECT 'adaptation', count(*) FROM catalog.adaptation
    UNION ALL SELECT 'adaptation theme', count(*) FROM catalog.adaptation_theme
    UNION ALL SELECT 'document', count(*) FROM catalog.design_document;
CREATE TEMP TABLE before_repeat AS TABLE pilot_counts;
\ir seed.sql
\ir queries.sql

BEGIN;
SET LOCAL plpgsql.check_asserts = on;
SET LOCAL search_path = catalog, pg_catalog, pg_temp;

DO $test$
BEGIN
    ASSERT NOT EXISTS (
        (TABLE before_repeat EXCEPT TABLE pilot_counts)
        UNION ALL
        (TABLE pilot_counts EXCEPT TABLE before_repeat)
    ), 'A segunda carga alterou as contagens';
    ASSERT (SELECT count(*) FROM game WHERE id < 0 AND is_fixture) = 3,
        'A carga deve conter três jogos fictícios';
    ASSERT (SELECT count(*) FROM game WHERE id < 0 AND NOT is_fixture) = 3,
        'A carga deve conter três jogos documentados';
END;
$test$;

CREATE TEMP TABLE test_minigames AS
    EXECUTE minigames_by_pattern('rotate-to-connect', 'technology', NULL, 1990, 2020);
CREATE TEMP TABLE test_scene_theme AS
    EXECUTE minigames_by_pattern('rotate-to-connect', 'technology/electronics-repair', 'windows', 2000, NULL);
CREATE TEMP TABLE test_adaptations AS
    EXECUTE thematic_adaptations('technology/hacking', 'pt-BR', 'hacking', 'dos');
CREATE TEMP TABLE test_combat AS
    EXECUTE combat_by_number('turn-based', 'movement-limit', 4, 'campaign', 'normal');
CREATE TEMP TABLE test_narrative AS
    EXECUTE stories_and_characters('mystery', 'mentor', 'historical', 'pixel-art');
CREATE TEMP TABLE test_paths AS
    EXECUTE scene_paths(-1001, 'torre/painel', 8);
CREATE TEMP TABLE test_comparison AS
    EXECUTE compare_variants('estacao-de-vidro', 'religar-gerador');
CREATE TEMP TABLE test_myst AS
    EXECUTE compare_variants('myst', 'exploracao');

DO $test$
BEGIN
    ASSERT (SELECT array_agg(build_id ORDER BY build_id) FROM test_minigames)
        IS NOT DISTINCT FROM ARRAY[-2001, -1003, -1002, -1001]::bigint[],
        'O padrão deve cruzar dois jogos e excluir o minigame de reflexo com o mesmo tema';
    ASSERT (SELECT array_agg(scene_title) FROM test_scene_theme)
        IS NOT DISTINCT FROM ARRAY['Bancada de rádio'],
        'O filtro deve considerar o tema da cena mais próxima';
    ASSERT (SELECT array_agg(document_id) FROM test_adaptations)
        IS NOT DISTINCT FROM ARRAY[-1301]::bigint[],
        'A busca deve retornar somente a adaptação publicada para hacking no DOS';
    ASSERT (SELECT array_agg(observation_id) FROM test_combat)
        IS NOT DISTINCT FROM ARRAY[-3001]::bigint[],
        'Combate deve respeitar descendentes de combate por turnos, alcance, modo e dificuldade';
    ASSERT (SELECT value_number = 3 AND unit_code = 'cells' FROM test_combat)
        IS TRUE, 'A unidade de medida do limite precisa ser explícita';
    ASSERT (SELECT array_agg(variant_id ORDER BY variant_id) FROM test_narrative)
        IS NOT DISTINCT FROM ARRAY[-1107, -1107, -1106]::bigint[],
        'A busca deve encontrar a história e as duas aparições da mesma mentora';
    ASSERT (SELECT array_agg(occurrence_id ORDER BY occurrence_id) FROM test_paths)
        IS NOT DISTINCT FROM ARRAY[-1105, -1104, -1102]::bigint[],
        'O percurso deve alcançar as duas rotas e encerrar o caminho circular';
    ASSERT (SELECT conditions = ARRAY['Usar chave de manutenção'] FROM test_paths
        WHERE occurrence_path = 'torre/subsolo') IS TRUE,
        'O percurso deve expor a condição da rota';
    ASSERT (SELECT array_agg(variant_id ORDER BY release_year) FROM test_comparison)
        IS NOT DISTINCT FROM ARRAY[-1103, -1103, -1113]::bigint[],
        'DOS e port compartilham a variante, o remake possui outra';
    ASSERT (SELECT array_agg(variant_id ORDER BY release_year) FROM test_myst)
        IS NOT DISTINCT FROM ARRAY[-201, -202]::bigint[],
        'Myst deve expor as duas variantes documentadas de exploração';
    ASSERT (SELECT release_month = 9 AND release_day IS NULL FROM test_myst WHERE build_id = -201)
        IS TRUE, 'O lançamento documentado apenas por mês deve preservar a incerteza';
    ASSERT (SELECT term_path FROM term_name
        WHERE facet_code = 'theme' AND language = 'pt-BR' AND lower(name) = 'hacking')
        IS NOT DISTINCT FROM 'technology/hacking', 'O alias deve resolver para um termo canônico';
END;
$test$;

CREATE TEMP TABLE test_english AS
    EXECUTE search_catalog('en', '"enemy attacks"', 'combat', false, false);
CREATE TEMP TABLE test_default AS
    EXECUTE search_catalog('pt-BR', 'hacking', NULL, false, true);
CREATE TEMP TABLE test_ideas AS
    EXECUTE search_catalog('pt-BR', 'hacking', NULL, true, true);
CREATE TEMP TABLE test_empty AS
    EXECUTE minigames_by_pattern('rotate-to-connect', 'family', NULL, NULL, NULL);

DO $test$
BEGIN
    ASSERT (SELECT count(*) FROM test_english
        WHERE game_code = 'into-the-breach' AND document_source_url IS NOT NULL AND rank > 0) = 1,
        'A busca em inglês deve retornar o combate documentado com fonte e relevância';
    ASSERT (SELECT count(*) FROM test_default) = 0,
        'Sugestões precisam de inclusão explícita';
    ASSERT (SELECT array_agg(document_id ORDER BY build_id) FROM test_ideas)
        IS NOT DISTINCT FROM ARRAY[-1301, -1301]::bigint[],
        'A busca de inspiração deve excluir o rascunho e retornar os dois contextos da adaptação publicada';
    ASSERT NOT EXISTS (SELECT FROM test_empty), 'Tema sem correspondência deve retornar zero linhas';
    ASSERT NOT EXISTS (SELECT FROM search_document WHERE document_id IN (-1109, -1303)),
        'Rascunhos e revisões substituídas devem ficar fora da busca';
END;
$test$;

DO $test$
BEGIN
    BEGIN
        INSERT INTO build_variant (build_id, element_id, variant_id, game_id, evidence_id)
        VALUES (-1001, -2101, -2101, -1000, -1001);
        RAISE EXCEPTION 'Aceitou variante de outro jogo';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO occurrence (build_id, variant_id, path, position, evidence_id)
        VALUES (-1001, -1103, 'pai-ausente/filho', 1, -1001);
        RAISE EXCEPTION 'Aceitou ocorrência que aponta para pai inexistente';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO occurrence_relation (build_id, from_occurrence_id, to_occurrence_id, kind, evidence_id)
        VALUES (-1001, -1102, -2102, 'transition', -1001);
        RAISE EXCEPTION 'Aceitou transição entre builds diferentes';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO fact_observation (build_id, variant_id, occurrence_id, fact_code, value_type,
                                      value_number, method, evidence_id)
        VALUES (-1001, -1103, -1102, 'rotation-step', 'number', 90, 'documented', -1001);
        RAISE EXCEPTION 'Aceitou observação em ocorrência de outro elemento';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO fact_observation (build_id, variant_id, fact_code, value_type,
                                      value_boolean, method, evidence_id)
        VALUES (-1001, -1103, 'rotation-step', 'boolean', true, 'documented', -1001);
        RAISE EXCEPTION 'Aceitou fato com tipo diferente da definição';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO fact_observation (build_id, variant_id, fact_code, value_type,
                                      value_boolean, method, evidence_id)
        VALUES (-1001, -1103, 'rotation-step', 'number', true, 'documented', -1001);
        RAISE EXCEPTION 'Aceitou booleano na coluna de fato numérico';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO adaptation (variant_id, pattern_id, code) VALUES (-1103, -1002, 'outro-padrao');
        RAISE EXCEPTION 'Aceitou adaptação de padrão ausente na variante';
    EXCEPTION WHEN foreign_key_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO design_document (variant_id, kind, language, revision, state, title, body, origin, author)
        VALUES (-1103, 'observed_theme', 'en', 1, 'published', 'Theme', 'Survival.', 'human', 'Fixture');
        RAISE EXCEPTION 'Aceitou uma descrição publicada sem fonte';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;

    BEGIN
        INSERT INTO design_document (variant_id, kind, language, revision, state,
                                     title, body, origin, author, evidence_id)
        VALUES (-1103, 'explanation', 'pt-BR', 3, 'published',
                'Outra versão', 'Outra descrição.', 'human', 'Fixture', -1001);
        RAISE EXCEPTION 'Aceitou duas revisões publicadas simultaneamente';
    EXCEPTION WHEN unique_violation THEN
        NULL;
    END;

    BEGIN
        UPDATE design_document SET body = 'Texto modificado sem nova revisão' WHERE id = -1103;
        RAISE EXCEPTION 'Modificou o conteúdo de revisão publicada';
    EXCEPTION WHEN check_violation THEN
        NULL;
    END;
END;
$test$;

INSERT INTO design_document (id, variant_id, kind, language, revision, title, body, origin, author, evidence_id)
VALUES (-9999, -1103, 'explanation', 'pt-BR', 3,
        'Uma revisão da explicação', 'Gire as peças para conectar os dois terminais.', 'human', 'Fixture', -1001);
UPDATE design_document SET state = 'superseded' WHERE id = -1103;
UPDATE design_document SET state = 'published' WHERE id = -9999;

DO $test$
BEGIN
    ASSERT EXISTS (SELECT FROM search_document WHERE document_id = -9999 AND revision = 3),
        'Publicar uma nova revisão deve substituí-la na busca';
    ASSERT NOT EXISTS (SELECT FROM search_document WHERE document_id = -1103),
        'A revisão anterior deve sair da busca';
END;
$test$;

ROLLBACK;
\echo 'OK: carga repetível, buscas, fontes, integridade e revisão editorial.'
