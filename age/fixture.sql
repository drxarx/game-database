BEGIN;
SET LOCAL search_path = catalog, pg_catalog;

INSERT INTO source (id, title, kind, author) VALUES
    (-41000, 'Fixture: Crônicas do Degelo', 'fixture', 'Piloto AGE')
ON CONFLICT (id) DO NOTHING;

INSERT INTO evidence (id, source_id, locator, note) VALUES
    (-41000, -41000, 'roteiro e escopo de cada versão', 'A campanha de fantasia tem tom épico.'),
    (-41001, -41000, 'arena tática da edição original', 'O feitiço de geada é usado em combate tático por turnos.'),
    (-41002, -41000, 'arena em tempo real da edição original', 'O clarão é usado apenas na arena em tempo real.'),
    (-41003, -41000, 'arena do port', 'O feitiço de bruma é usado em combate em tempo real no port.'),
    (-41004, -41000, 'efeitos da arena tática', 'A geada imobiliza por dois turnos. O calor neutraliza a geada. O abafamento neutraliza o calor.'),
    (-41005, -41000, 'teste de analogia na oficina', 'O torno de contenção imobiliza durante o reparo.'),
    (-41006, -41000, 'efeitos independentes da arena tática', 'A âncora imobiliza por contato. Seu efeito não é alvo de neutralização.')
ON CONFLICT (id) DO NOTHING;

INSERT INTO game (id, code, title, is_fixture) VALUES
    (-41000, 'cronicas-do-degelo', 'Crônicas do Degelo', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO edition (id, game_id, code, title, kind) VALUES
    (-41000, -41000, 'original', 'Edição original', 'original'),
    (-41001, -41000, 'port', 'Port', 'port')
ON CONFLICT (id) DO NOTHING;

INSERT INTO game_release (id, game_id, edition_id, platform_code, channel, release_year, evidence_id) VALUES
    (-41000, -41000, -41000, 'windows', 'digital', 2014, -41000),
    (-41001, -41000, -41001, 'linux', 'digital', 2016, -41003)
ON CONFLICT (id) DO NOTHING;

INSERT INTO build (id, game_id, release_id, code, version_label, evidence_id) VALUES
    (-41000, -41000, -41000, 'v1', '1.0', -41000),
    (-41001, -41000, -41001, 'v1-port', '1.0 port', -41003)
ON CONFLICT (id) DO NOTHING;

INSERT INTO element (id, game_id, kind, code) VALUES
    (-41000, -41000, 'overview', 'visao-geral'),
    (-41010, -41000, 'combat', 'arena-tatica'),
    (-41011, -41000, 'combat', 'arena-em-tempo-real'),
    (-41012, -41000, 'ability', 'feitico-de-geada'),
    (-41013, -41000, 'ability', 'feitico-de-clarao'),
    (-41014, -41000, 'ability', 'feitico-de-bruma'),
    (-41020, -41000, 'effect', 'congelamento'),
    (-41021, -41000, 'effect', 'calor'),
    (-41022, -41000, 'effect', 'abafamento'),
    (-41023, -41000, 'effect', 'ancoragem'),
    (-41100, -2000, 'ability', 'torno-de-contencao'),
    (-41101, -2000, 'effect', 'travamento-mecanico')
ON CONFLICT (id) DO NOTHING;

INSERT INTO variant (id, game_id, element_id, code, title) VALUES
    (-41000, -41000, -41000, 'padrao', 'Crônicas do Degelo'),
    (-41010, -41000, -41010, 'padrao', 'Arena tática'),
    (-41011, -41000, -41011, 'padrao', 'Arena em tempo real'),
    (-41012, -41000, -41012, 'padrao', 'Feitiço de geada'),
    (-41013, -41000, -41013, 'padrao', 'Feitiço de clarão'),
    (-41014, -41000, -41014, 'padrao', 'Feitiço de bruma'),
    (-41020, -41000, -41020, 'padrao', 'Congelamento'),
    (-41021, -41000, -41021, 'padrao', 'Calor'),
    (-41022, -41000, -41022, 'padrao', 'Abafamento'),
    (-41023, -41000, -41023, 'padrao', 'Ancoragem'),
    (-41100, -2000, -41100, 'padrao', 'Torno de contenção'),
    (-41101, -2000, -41101, 'padrao', 'Travamento mecânico')
ON CONFLICT (id) DO NOTHING;

INSERT INTO build_variant (build_id, element_id, variant_id, game_id, evidence_id)
SELECT mapping.build_id, v.element_id, v.id, v.game_id, mapping.evidence_id
FROM (VALUES
    (-41000, -41000, ARRAY[-41000]),
    (-41000, -41001, ARRAY[-41010,-41012]),
    (-41000, -41002, ARRAY[-41011,-41013]),
    (-41000, -41004, ARRAY[-41020,-41021,-41022]),
    (-41000, -41006, ARRAY[-41023]),
    (-41001, -41003, ARRAY[-41000,-41011,-41014]),
    (-2001, -41005, ARRAY[-41100,-41101])
) AS mapping (build_id, evidence_id, variant_ids)
JOIN variant AS v ON v.id = ANY (mapping.variant_ids)
ON CONFLICT (build_id, element_id) DO NOTHING;

INSERT INTO occurrence (id, build_id, variant_id, path, position, evidence_id) VALUES
    (-41010, -41000, -41010, 'arena-tatica', 1, -41001),
    (-41012, -41000, -41012, 'arena-tatica/geada', 1, -41001),
    (-41020, -41000, -41020, 'arena-tatica/congelamento', 2, -41004),
    (-41021, -41000, -41021, 'arena-tatica/calor', 3, -41004),
    (-41022, -41000, -41022, 'arena-tatica/abafamento', 4, -41004),
    (-41023, -41000, -41023, 'arena-tatica/ancoragem', 5, -41006),
    (-41011, -41000, -41011, 'arena-em-tempo-real', 2, -41002),
    (-41013, -41000, -41013, 'arena-em-tempo-real/clarao', 1, -41002),
    (-41030, -41001, -41011, 'arena-em-tempo-real', 1, -41003),
    (-41014, -41001, -41014, 'arena-em-tempo-real/bruma', 1, -41003),
    (-41100, -2001, -41100, 'bancada/torno', 2, -41005),
    (-41101, -2001, -41101, 'bancada/travamento', 3, -41005)
ON CONFLICT (id) DO NOTHING;

INSERT INTO occurrence_relation (id, build_id, from_occurrence_id, to_occurrence_id,
                                 kind, condition_text, evidence_id) VALUES
    (-41010, -41000, -41010, -41012, 'uses_ability', NULL, -41001),
    (-41011, -41000, -41011, -41013, 'uses_ability', NULL, -41002),
    (-41012, -41001, -41030, -41014, 'uses_ability', NULL, -41003),
    (-41013, -41000, -41012, -41020, 'applies_effect', NULL, -41004),
    (-41014, -41000, -41021, -41020, 'counters_effect', 'Ao ativar o calor', -41004),
    (-41015, -41000, -41022, -41021, 'counters_effect', NULL, -41004),
    (-41016, -2001, -41100, -41101, 'applies_effect', NULL, -41005)
ON CONFLICT (id) DO NOTHING;

INSERT INTO variant_term (variant_id, facet_code, term_path, evidence_id) VALUES
    (-41000, 'narrative-tone', 'epic', -41000),
    (-41010, 'combat-type', 'turn-based/tactical', -41001),
    (-41011, 'combat-type', 'real-time', -41002),
    (-41012, 'ability-type', 'spell', -41001),
    (-41013, 'ability-type', 'spell', -41002),
    (-41014, 'ability-type', 'spell', -41003),
    (-41020, 'effect-type', 'immobilization/freezing', -41004),
    (-41021, 'effect-type', 'warmth', -41004),
    (-41022, 'effect-type', 'dimming', -41004),
    (-41023, 'effect-type', 'immobilization/snare', -41006),
    (-41100, 'ability-type', 'device', -41005),
    (-41101, 'effect-type', 'immobilization/snare', -41005)
ON CONFLICT DO NOTHING;

INSERT INTO fact_observation (id, build_id, variant_id, occurrence_id, fact_code, value_type,
                              value_number, method, evidence_id)
VALUES (-41004, -41000, -41020, -41020, 'effect-duration', 'number', 2, 'documented', -41004)
ON CONFLICT (id) DO NOTHING;

INSERT INTO design_document (id, variant_id, kind, language, revision, state, title, body,
                             origin, author, evidence_id) VALUES
    (-41012, -41012, 'explanation', 'pt-BR', 1, 'published', 'Feitiço de geada',
        'Aplique congelamento para interromper a movimentação de um alvo na arena tática.', 'human', 'Fixture', -41004),
    (-41100, -41100, 'explanation', 'pt-BR', 1, 'published', 'Torno de contenção',
        'Um torno fixa uma peça enquanto o jogador repara o módulo.', 'human', 'Fixture', -41005)
ON CONFLICT (id) DO NOTHING;

COMMIT;
