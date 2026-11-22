\set ON_ERROR_STOP on
\pset pager off
\pset format wrapped
\pset columns 150
\ir queries.sql

\echo '\nMinigames com a mesma dinâmica'
CREATE TEMP TABLE example AS EXECUTE minigames_by_pattern('rotate-to-connect', 'technology', NULL, 1990, 2020);
SELECT game_title, platform_name, element_title, scene_title, pattern_code FROM example;
DROP TABLE example;

\echo '\nAdaptações com tema de hacking'
CREATE TEMP TABLE example AS EXECUTE thematic_adaptations('technology/hacking', 'pt-BR', 'hacking', 'dos');
SELECT adaptation_title, adaptation_body, origin, pattern_code, game_title, scene_title FROM example;
DROP TABLE example;

\echo '\nCombate por turnos com alcance de até quatro células'
CREATE TEMP TABLE example AS EXECUTE combat_by_number('turn-based', 'movement-limit', 4, 'campaign', 'normal');
SELECT element_title, value_number, unit_code, difficulty, fact_locator FROM example;
DROP TABLE example;

\echo '\nHistória de mistério e personagem mentora com cenário industrial e pixel art'
CREATE TEMP TABLE example AS EXECUTE stories_and_characters('mystery', 'mentor', 'historical', 'pixel-art');
SELECT game_title, element_kind, element_title, scene_title, release_year FROM example;
DROP TABLE example;

\echo '\nCaminhos a partir do quadro de controle'
CREATE TEMP TABLE example AS EXECUTE scene_paths(-1001, 'torre/painel', 8);
SELECT element_title, depth, route, conditions FROM example;
DROP TABLE example;

\echo '\nVariantes do mesmo elemento em três edições'
CREATE TEMP TABLE example AS EXECUTE compare_variants('estacao-de-vidro', 'religar-gerador');
SELECT edition_title, platform_code, release_year, variant_id, variant_title FROM example;
DROP TABLE example;

\echo '\nBusca textual em inglês no acervo documentado'
CREATE TEMP TABLE example AS EXECUTE search_catalog('en', '"enemy attacks"', 'combat', false, false);
SELECT game_title, document_title, rank, document_source_url FROM example;
DROP TABLE example;
