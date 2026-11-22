INSERT INTO source (id, title, kind, author) VALUES
    (-1000, 'Fixture: Estação de Vidro', 'fixture', 'Catálogo de jogos'),
    (-2000, 'Fixture: Oficina de Sinais', 'fixture', 'Catálogo de jogos'),
    (-3000, 'Fixture: Bastião de Névoa', 'fixture', 'Catálogo de jogos')
ON CONFLICT (id) DO NOTHING;

INSERT INTO evidence (id, source_id, locator, note) VALUES
    (-1001, -1000, 'original DOS', 'Na estação, o gerador é restaurado girando peças em passos de 90 graus.'),
    (-1002, -1000, 'port Windows', 'A versão Windows conserva o minigame original.'),
    (-1003, -1000, 'remake Linux', 'A variante moderna usa peças com oito direções e um limite de 45 segundos.'),
    (-1004, -1000, 'roteiro da estação', 'O quadro de controle abre duas rotas. A galeria retorna ao quadro.'),
    (-2001, -2000, 'oficina de rádio', 'O minigame conecta terminais. O contexto de reparo está na cena.'),
    (-3001, -3000, 'provas e arena', 'A prova de energia usa reflexo. Os combates usam alcances distintos.'),
    (-3002, -3000, 'medição na torre', 'Medição sintética sem modificador de movimento.')
ON CONFLICT (id) DO NOTHING;

INSERT INTO game (id, code, title, is_fixture) VALUES
    (-1000, 'estacao-de-vidro', 'Estação de Vidro', true),
    (-2000, 'oficina-de-sinais', 'Oficina de Sinais', true),
    (-3000, 'bastiao-de-nevoa', 'Bastião de Névoa', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO edition (id, game_id, code, title, kind, derived_from_id) VALUES
    (-1001, -1000, 'original', 'Edição original', 'original', NULL),
    (-2001, -2000, 'original', 'Edição original', 'original', NULL),
    (-3001, -3000, 'original', 'Edição original', 'original', NULL)
ON CONFLICT (id) DO NOTHING;

INSERT INTO edition (id, game_id, code, title, kind, derived_from_id) VALUES
    (-1002, -1000, 'port-windows', 'Port para Windows', 'port', -1001),
    (-1003, -1000, 'remake', 'Edição reconstruída', 'remake', -1001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO game_release (id, game_id, edition_id, platform_code, region_code, channel,
                          release_year, release_month, release_day, evidence_id) VALUES
    (-1001, -1000, -1001, 'dos', NULL, 'retail', 1992, NULL, NULL, -1001),
    (-1002, -1000, -1002, 'windows', NULL, 'retail', 1998, 6, NULL, -1002),
    (-1003, -1000, -1003, 'linux', NULL, 'digital', 2020, 8, 5, -1003),
    (-2001, -2000, -2001, 'windows', NULL, 'retail', 2003, 3, NULL, -2001),
    (-3001, -3000, -3001, 'windows', NULL, 'digital', 2018, NULL, NULL, -3001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO build (id, game_id, release_id, code, version_label, evidence_id) VALUES
    (-1001, -1000, -1001, 'v1', '1.0', -1001),
    (-1002, -1000, -1002, 'v1', '1.0', -1002),
    (-1003, -1000, -1003, 'v2', '2.0', -1003),
    (-2001, -2000, -2001, 'v1', '1.0', -2001),
    (-3001, -3000, -3001, 'v1', '1.0', -3001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO element (id, game_id, kind, code) VALUES
    (-1101, -1000, 'level', 'torre'),
    (-1102, -1000, 'scene', 'quadro-de-controle'),
    (-1103, -1000, 'minigame', 'religar-gerador'),
    (-1104, -1000, 'scene', 'galeria'),
    (-1105, -1000, 'scene', 'subsolo'),
    (-1106, -1000, 'story', 'desaparecimento'),
    (-1107, -1000, 'character', 'maquinista'),
    (-1108, -1000, 'overview', 'visao-geral'),
    (-2101, -2000, 'minigame', 'alinhar-contatos'),
    (-2102, -2000, 'scene', 'bancada'),
    (-2103, -2000, 'story', 'ultimo-sinal'),
    (-3101, -3000, 'minigame', 'picos-de-energia'),
    (-3102, -3000, 'combat', 'duelo-de-patrulhas'),
    (-3103, -3000, 'combat', 'carga-da-cavalaria'),
    (-3104, -3000, 'physics', 'gravidade-da-torre')
ON CONFLICT (id) DO NOTHING;

INSERT INTO variant (id, game_id, element_id, code, title) VALUES
    (-1101, -1000, -1101, 'padrao', 'Torre da estação'),
    (-1102, -1000, -1102, 'padrao', 'Quadro de controle'),
    (-1103, -1000, -1103, 'quatro-direcoes', 'Religar o gerador'),
    (-1113, -1000, -1103, 'oito-direcoes', 'Religar o gerador sob pressão'),
    (-1104, -1000, -1104, 'padrao', 'Galeria'),
    (-1105, -1000, -1105, 'padrao', 'Subsolo'),
    (-1106, -1000, -1106, 'padrao', 'Desaparecimento na estação'),
    (-1107, -1000, -1107, 'padrao', 'Maquinista aposentada'),
    (-1108, -1000, -1108, 'padrao', 'Estação de Vidro'),
    (-2101, -2000, -2101, 'padrao', 'Alinhar contatos'),
    (-2102, -2000, -2102, 'padrao', 'Bancada de rádio'),
    (-2103, -2000, -2103, 'padrao', 'O último sinal'),
    (-3101, -3000, -3101, 'padrao', 'Conter picos de energia'),
    (-3102, -3000, -3102, 'padrao', 'Duelo de patrulhas'),
    (-3103, -3000, -3103, 'padrao', 'Carga da cavalaria'),
    (-3104, -3000, -3104, 'padrao', 'Gravidade da torre')
ON CONFLICT (id) DO NOTHING;

INSERT INTO build_variant (build_id, element_id, variant_id, game_id, evidence_id)
SELECT mapping.build_id, v.element_id, v.id, v.game_id, mapping.evidence_id
FROM (VALUES
    (-1001, -1001, ARRAY[-1101,-1102,-1103,-1104,-1105,-1106,-1107,-1108]),
    (-1002, -1002, ARRAY[-1103]),
    (-1003, -1003, ARRAY[-1101,-1102,-1113]),
    (-2001, -2001, ARRAY[-2101,-2102,-2103]),
    (-3001, -3001, ARRAY[-3101,-3102,-3103,-3104])
) AS mapping (build_id, evidence_id, variants)
JOIN variant AS v ON v.id = ANY (mapping.variants)
ON CONFLICT (build_id, element_id) DO NOTHING;

INSERT INTO occurrence (id, build_id, variant_id, path, position, evidence_id) VALUES
    (-1101, -1001, -1101, 'torre', 1, -1004),
    (-1102, -1001, -1102, 'torre/painel', 1, -1004),
    (-1103, -1001, -1103, 'torre/painel/gerador', 1, -1001),
    (-1107, -1001, -1107, 'torre/painel/maquinista', 2, -1004),
    (-1104, -1001, -1104, 'torre/galeria', 2, -1004),
    (-1109, -1001, -1107, 'torre/galeria/maquinista', 1, -1004),
    (-1105, -1001, -1105, 'torre/subsolo', 3, -1004),
    (-1111, -1003, -1101, 'torre', 1, -1003),
    (-1112, -1003, -1102, 'torre/painel', 1, -1003),
    (-1113, -1003, -1113, 'torre/painel/gerador', 1, -1003),
    (-2102, -2001, -2102, 'bancada', 1, -2001),
    (-2101, -2001, -2101, 'bancada/contatos', 1, -2001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO occurrence_relation (id, build_id, from_occurrence_id, to_occurrence_id,
                                 kind, condition_text, evidence_id) VALUES
    (-1101, -1001, -1102, -1104, 'transition', 'Restaurar energia', -1004),
    (-1102, -1001, -1102, -1105, 'transition', 'Usar chave de manutenção', -1004),
    (-1103, -1001, -1104, -1102, 'transition', NULL, -1004),
    (-1104, -1001, -1104, -1103, 'requires', NULL, -1004),
    (-1105, -1001, -1102, -1107, 'features', NULL, -1004)
ON CONFLICT (id) DO NOTHING;

INSERT INTO variant_term (variant_id, facet_code, term_path, evidence_id) VALUES
    (-1103, 'theme', 'technology/power-restoration', -1001),
    (-1103, 'challenge-type', 'logic/connection', -1001),
    (-1113, 'theme', 'technology/power-restoration', -1003),
    (-1113, 'challenge-type', 'logic/connection', -1003),
    (-1106, 'story-type', 'mystery/investigation', -1004),
    (-1106, 'setting-period', 'historical/industrial', -1004),
    (-1107, 'character-archetype', 'mentor', -1004),
    (-1107, 'setting-period', 'historical/industrial', -1004),
    (-1108, 'genre', 'adventure/puzzle-adventure', -1004),
    (-1108, 'visual-style', 'pixel-art', -1004),
    (-2101, 'challenge-type', 'logic/connection', -2001),
    (-2103, 'story-type', 'survival', -2001),
    (-2103, 'setting-period', 'contemporary', -2001),
    (-3101, 'theme', 'technology/power-restoration', -3001),
    (-3101, 'challenge-type', 'reaction', -3001),
    (-3102, 'combat-type', 'turn-based/tactical', -3001),
    (-3102, 'movement-type', 'grid', -3001),
    (-3103, 'combat-type', 'turn-based/tactical', -3001)
ON CONFLICT (variant_id, facet_code, term_path) DO NOTHING;

INSERT INTO occurrence_term (occurrence_id, facet_code, term_path, evidence_id) VALUES
    (-1102, 'theme', 'technology/power-restoration', -1004),
    (-2102, 'theme', 'technology/electronics-repair', -2001)
ON CONFLICT (occurrence_id, facet_code, term_path) DO NOTHING;

INSERT INTO design_pattern (id, code, kind) VALUES
    (-1001, 'rotate-to-connect', 'mechanic'),
    (-1002, 'timed-reaction', 'mechanic'),
    (-1003, 'investigation-by-clues', 'narrative'),
    (-1004, 'mentor-with-local-knowledge', 'character'),
    (-1005, 'branching-hub', 'level')
ON CONFLICT (id) DO NOTHING;

INSERT INTO variant_pattern (variant_id, pattern_id, evidence_id) VALUES
    (-1103, -1001, -1001),
    (-1113, -1001, -1003),
    (-2101, -1001, -2001),
    (-3101, -1002, -3001),
    (-1106, -1003, -1004),
    (-1107, -1004, -1004),
    (-1101, -1005, -1004)
ON CONFLICT (variant_id, pattern_id) DO NOTHING;

INSERT INTO fact_observation (id, build_id, variant_id, occurrence_id, fact_code, value_type,
                              value_number, mode, difficulty, context_details, method, evidence_id) VALUES
    (-1001, -1001, -1103, -1103, 'rotation-step', 'number', 90, NULL, NULL, '{}', 'documented', -1001),
    (-1002, -1002, -1103, NULL, 'rotation-step', 'number', 90, NULL, NULL, '{}', 'documented', -1002),
    (-1003, -1003, -1113, -1113, 'rotation-step', 'number', 45, NULL, NULL, '{}', 'documented', -1003),
    (-1004, -1003, -1113, -1113, 'time-limit', 'number', 45, NULL, NULL, '{}', 'documented', -1003),
    (-3001, -3001, -3102, NULL, 'movement-limit', 'number', 3, 'campaign', 'normal', '{}', 'documented', -3001),
    (-3002, -3001, -3103, NULL, 'movement-limit', 'number', 6, 'campaign', 'normal', '{}', 'documented', -3001),
    (-3003, -3001, -3102, NULL, 'movement-limit', 'number', 2, 'campaign', 'hard', '{}', 'documented', -3001),
    (-3004, -3001, -3104, NULL, 'gravity-acceleration', 'number', 9.5, 'campaign', 'normal',
        '{"sample_size": 10, "location": "torre"}', 'measured', -3002),
    (-3006, -3001, -3102, NULL, 'score-on-success', 'number', 20, 'campaign', 'normal', '{}', 'documented', -3001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO fact_observation (id, build_id, variant_id, occurrence_id, fact_code, value_type,
                              value_text, method, evidence_id) VALUES
    (-1005, -1001, -1103, -1103, 'success-condition', 'text',
        'Conectar o terminal de origem ao terminal de destino.', 'documented', -1001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO fact_observation (id, build_id, variant_id, fact_code, value_type,
                              value_term_facet, value_term_path, method, evidence_id) VALUES
    (-3005, -3001, -3102, 'movement-rule', 'term', 'movement-type', 'grid', 'documented', -3001)
ON CONFLICT (id) DO NOTHING;

INSERT INTO generation_run (id, model, prompt_version, created_at, is_fixture) VALUES
    (-1001, 'fixture-sem-execucao', 'tema-v1', '2026-01-01 00:00:00+00', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO adaptation (id, variant_id, pattern_id, code) VALUES
    (-1001, -1103, -1001, 'roteamento-digital'),
    (-1002, -1103, -1001, 'conserto-de-modulo'),
    (-1003, -2101, -1001, 'hacking-em-rascunho')
ON CONFLICT (id) DO NOTHING;

INSERT INTO adaptation_theme (adaptation_id, term_path) VALUES
    (-1001, 'technology/hacking'),
    (-1002, 'technology/electronics-repair'),
    (-1003, 'technology/hacking')
ON CONFLICT (adaptation_id, term_path) DO NOTHING;

INSERT INTO design_document (id, variant_id, kind, language, revision, state, title, body,
                             origin, author, evidence_id) VALUES
    (-1101, -1101, 'explanation', 'pt-BR', 1, 'published', 'Torre da estação',
        'A torre reúne o quadro de controle e duas rotas de saída com pré-requisitos diferentes.', 'human', 'Fixture', -1004),
    (-1102, -1102, 'explanation', 'pt-BR', 1, 'published', 'Quadro de controle',
        'A sala contém o gerador e oferece caminhos para a galeria e o subsolo.', 'human', 'Fixture', -1004),
    (-1103, -1103, 'explanation', 'pt-BR', 2, 'published', 'Religar o gerador',
        'Gire peças de circuito em passos de 90 graus. O caminho acende quando conecta os dois terminais.', 'human', 'Fixture', -1001),
    (-1113, -1113, 'explanation', 'pt-BR', 1, 'published', 'Religar o gerador sob pressão',
        'Gire peças em passos de 45 graus e conclua a conexão antes que se esgotem os 45 segundos.', 'human', 'Fixture', -1003),
    (-1104, -1104, 'explanation', 'pt-BR', 1, 'published', 'Galeria',
        'A galeria abre após o gerador funcionar e permite voltar ao quadro de controle.', 'human', 'Fixture', -1004),
    (-1105, -1105, 'explanation', 'pt-BR', 1, 'published', 'Subsolo',
        'A chave de manutenção abre a rota direta ao subsolo.', 'human', 'Fixture', -1004),
    (-1106, -1106, 'explanation', 'pt-BR', 1, 'published', 'Desaparecimento na estação',
        'Relatos de funcionários e registros da torre dão pistas sobre uma pessoa desaparecida.', 'human', 'Fixture', -1004),
    (-1107, -1107, 'explanation', 'pt-BR', 1, 'published', 'Maquinista aposentada',
        'Uma mentora ensina o funcionamento da estação e pode aparecer em duas cenas.', 'human', 'Fixture', -1004),
    (-1108, -1108, 'explanation', 'pt-BR', 1, 'published', 'Estação de Vidro',
        'Aventura em pixel art sobre uma investigação numa estação da era industrial.', 'human', 'Fixture', -1004),
    (-1109, -1103, 'explanation', 'pt-BR', 1, 'superseded', 'Ajuste antigo',
        'Descrição anterior do puzzle de energia.', 'human', 'Fixture', -1001),
    (-1110, -1103, 'observed_theme', 'pt-BR', 1, 'published', 'Restauração de energia',
        'A religação do gerador restaura energia e libera a galeria.', 'human', 'Fixture', -1004),
    (-1114, -1103, 'explanation', 'en', 1, 'published', 'Restore the generator',
        'Rotate circuit tiles by a quarter turn to connect the terminals. The completed route lights up.', 'human', 'Fixture', -1001),
    (-2101, -2101, 'explanation', 'pt-BR', 1, 'published', 'Alinhar contatos',
        'Gire peças condutoras até o sinal alcançar o receptor de rádio.', 'human', 'Fixture', -2001),
    (-2102, -2102, 'explanation', 'pt-BR', 1, 'published', 'Bancada de rádio',
        'A cena enquadra o minigame como reparo de eletrônicos.', 'human', 'Fixture', -2001),
    (-2103, -2103, 'explanation', 'pt-BR', 1, 'published', 'O último sinal',
        'Uma oficina depende de um rádio reparado para se comunicar durante uma tempestade.', 'human', 'Fixture', -2001),
    (-3101, -3101, 'explanation', 'pt-BR', 1, 'published', 'Conter picos de energia',
        'Pressione no instante indicado para estabilizar oscilações de energia.', 'human', 'Fixture', -3001),
    (-3102, -3102, 'explanation', 'pt-BR', 1, 'published', 'Duelo de patrulhas',
        'Em cada turno, mova em células, depois aja. Vencer o duelo rende vinte pontos.', 'human', 'Fixture', -3001),
    (-3103, -3103, 'explanation', 'pt-BR', 1, 'published', 'Carga da cavalaria',
        'Turnos permitem deslocamentos mais longos ao atravessar terreno aberto.', 'human', 'Fixture', -3001),
    (-3104, -3104, 'explanation', 'pt-BR', 1, 'published', 'Gravidade da torre',
        'Uma medição em modo campanha registra a aceleração aplicada durante a queda.', 'human', 'Fixture', -3002)
ON CONFLICT (id) DO NOTHING;

INSERT INTO design_document (id, pattern_id, kind, language, revision, state, title, body,
                             origin, author, evidence_id) VALUES
    (-1201, -1001, 'pattern', 'pt-BR', 1, 'published', 'Girar peças para conectar terminais',
        'Objetivo: criar um caminho entre os terminais. Ação: girar peças. Regra: segmentos vizinhos precisam se alinhar. Feedback: a conexão ativa se ilumina. Resultado: o circuito fechado conclui o desafio.',
        'human', 'Fixture', -1001),
    (-1202, -1002, 'pattern', 'pt-BR', 1, 'published', 'Reagir no instante indicado',
        'Uma indicação abre uma janela curta de resposta. A precisão determina o resultado e há feedback imediato.', 'human', 'Fixture', -3001),
    (-1203, -1003, 'pattern', 'pt-BR', 1, 'published', 'Investigar combinando pistas',
        'Evidências obtidas por exploração e conversa permitem reconstruir o que aconteceu.', 'human', 'Fixture', -1004),
    (-1204, -1004, 'pattern', 'pt-BR', 1, 'published', 'Mentora com conhecimento local',
        'Uma personagem conhece o local e ensina ao jogador como interpretar sinais e usar equipamentos.', 'human', 'Fixture', -1004),
    (-1205, -1005, 'pattern', 'pt-BR', 1, 'published', 'Área central com rotas condicionais',
        'A área central oferece caminhos com pré-requisitos distintos e permite regressar após explorar.', 'human', 'Fixture', -1004)
ON CONFLICT (id) DO NOTHING;

INSERT INTO design_document (id, adaptation_id, kind, language, revision, state, title, body,
                             origin, author, generation_run_id) VALUES
    (-1301, -1001, 'adaptation', 'pt-BR', 1, 'published', 'Roteamento digital',
        'Num terminal de hacking fictício, rotacione nós de rede para encaminhar um sinal a um destino isolado.', 'ai', 'Fixture', -1001),
    (-1302, -1002, 'adaptation', 'pt-BR', 1, 'published', 'Conserto de módulo',
        'Gire conectores em um módulo eletrônico. Um visor indica a continuidade do sinal.', 'ai', 'Fixture', -1001),
    (-1303, -1003, 'adaptation', 'pt-BR', 1, 'draft', 'Rota de hacking',
        'Rascunho de um puzzle de hacking com nós de rede.', 'ai', 'Fixture', -1001),
    (-1304, -1001, 'adaptation', 'en', 1, 'published', 'Digital routing',
        'In a fictional hacking terminal, rotate network nodes until a signal reaches an isolated destination.', 'ai', 'Fixture', -1001)
ON CONFLICT (id) DO NOTHING;
