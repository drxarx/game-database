INSERT INTO source (id, title, kind, author, url) VALUES
    (-10, 'DOOM shareware 1.8: README.TXT', 'manual', 'id Software',
        'https://www.doomclassic.com/doominfo.htm'),
    (-11, '35 anos da id Software: cronologia', 'developer', 'Bethesda',
        'https://slayersclub.bethesda.net/en-US/news/id-software-35th-anniversary'),
    (-20, 'Myst: About the Original', 'developer', 'Cyan',
        'https://cyan.com/games/myst/'),
    (-21, 'Myst: manual para Macintosh', 'manual', 'Brøderbund Software e Cyan',
        'https://www.mocagh.org/broderbund/myst-manual-mac.pdf'),
    (-22, 'Myst (remake): página oficial no Steam', 'developer', 'Cyan Worlds',
        'https://store.steampowered.com/app/1255560/Myst/'),
    (-30, 'Into the Breach: página oficial no Steam', 'developer', 'Subset Games',
        'https://store.steampowered.com/app/590380/Into_The_Breach/')
ON CONFLICT (id) DO NOTHING;

INSERT INTO evidence (id, source_id, locator, note) VALUES
    (-101, -10, 'Cabeçalho; Installing Doom; Quit Game', 'O README identifica a versão shareware 1.8 e descreve instalação e retorno ao DOS.'),
    (-102, -10, 'Using the Doom Menu > Quicksave', 'O manual indica F6 para salvamento rápido durante o jogo.'),
    (-103, -10, 'Story; Object of the Game', 'A apresentação situa o personagem em uma operação de sobrevivência em uma base.'),
    (-104, -11, '1993', 'A cronologia registra o lançamento original e a distribuição shareware.'),
    (-201, -20, 'About the Original', 'A Cyan registra o lançamento em setembro de 1993 e o uso de imagens pré-renderizadas.'),
    (-202, -21, 'p. 3, Moving Around', 'O manual de Macintosh descreve movimento e rotação via cliques nas vistas.'),
    (-203, -22, 'Release Date; System Requirements > Windows', 'A edição para Windows no Steam foi lançada em 26 de agosto de 2021.'),
    (-204, -22, 'About This Game; Built for both VR and 2D Displays', 'A Cyan descreve exploração em 3D, interações revistas e randomização opcional de puzzles.'),
    (-301, -30, 'Release Date; System Requirements > Windows', 'O lançamento no Steam tem data de 27 de fevereiro de 2018 e suporte a Windows.'),
    (-302, -30, 'Key Features > Perfect Your Strategy', 'O adversário anuncia seus ataques antes de executá-los no combate por turnos.'),
    (-303, -30, 'About This Game', 'Os jogadores controlam máquinas para enfrentar uma ameaça à sobrevivência humana.')
ON CONFLICT (id) DO NOTHING;

INSERT INTO game (id, code, title) VALUES
    (-10, 'doom-1993', 'DOOM'),
    (-20, 'myst', 'Myst'),
    (-30, 'into-the-breach', 'Into the Breach')
ON CONFLICT (id) DO NOTHING;

INSERT INTO edition (id, game_id, code, title, kind) VALUES
    (-101, -10, 'shareware', 'DOOM shareware', 'original'),
    (-201, -20, 'original', 'Myst original', 'original'),
    (-301, -30, 'original', 'Into the Breach', 'original')
ON CONFLICT (id) DO NOTHING;

INSERT INTO edition (id, game_id, code, title, kind, derived_from_id) VALUES
    (-202, -20, 'remake', 'Myst remake', 'remake', -201)
ON CONFLICT (id) DO NOTHING;

INSERT INTO game_release (id, game_id, edition_id, platform_code, region_code, channel,
                          release_year, release_month, release_day, evidence_id) VALUES
    (-101, -10, -101, 'dos', NULL, 'shareware', 1993, NULL, NULL, -104),
    (-201, -20, -201, 'macintosh', NULL, 'cd-rom', 1993, 9, NULL, -201),
    (-202, -20, -202, 'windows', NULL, 'steam', 2021, 8, 26, -203),
    (-301, -30, -301, 'windows', NULL, 'steam', 2018, 2, 27, -301)
ON CONFLICT (id) DO NOTHING;

INSERT INTO build (id, game_id, release_id, code, version_label, evidence_id) VALUES
    (-101, -10, -101, 'v1-8', '1.8', -101),
    (-201, -20, -201, 'manual-original', NULL, -202),
    (-202, -20, -202, 'edicao-documentada', NULL, -204),
    (-301, -30, -301, 'edicao-documentada', NULL, -302)
ON CONFLICT (id) DO NOTHING;

INSERT INTO element (id, game_id, kind, code) VALUES
    (-101, -10, 'mechanic', 'salvamento-rapido'),
    (-102, -10, 'story', 'sobrevivencia-na-base'),
    (-201, -20, 'mechanic', 'exploracao'),
    (-202, -20, 'system', 'configuracao-de-puzzles'),
    (-203, -20, 'overview', 'visao-geral'),
    (-301, -30, 'combat', 'combate-tatico')
ON CONFLICT (id) DO NOTHING;

INSERT INTO variant (id, game_id, element_id, code, title) VALUES
    (-101, -10, -101, 'shareware-1-8', 'Salvamento rápido'),
    (-102, -10, -102, 'shareware-1-8', 'Sobrevivência na base'),
    (-201, -20, -201, 'vistas-clicaveis', 'Exploração por vistas clicáveis'),
    (-202, -20, -201, 'exploracao-3d', 'Exploração em ambiente 3D'),
    (-203, -20, -202, 'opcional', 'Randomização opcional de puzzles'),
    (-204, -20, -203, 'original', 'Myst original'),
    (-301, -30, -301, 'avisos-de-ataque', 'Combate com ataques anunciados')
ON CONFLICT (id) DO NOTHING;

INSERT INTO build_variant (build_id, element_id, variant_id, game_id, evidence_id) VALUES
    (-101, -101, -101, -10, -102),
    (-101, -102, -102, -10, -103),
    (-201, -201, -201, -20, -202),
    (-201, -203, -204, -20, -201),
    (-202, -201, -202, -20, -204),
    (-202, -202, -203, -20, -204),
    (-301, -301, -301, -30, -302)
ON CONFLICT (build_id, element_id) DO NOTHING;

INSERT INTO variant_term (variant_id, facet_code, term_path, evidence_id) VALUES
    (-102, 'story-type', 'survival', -103),
    (-102, 'theme', 'survival', -103),
    (-201, 'perspective', 'first-person', -202),
    (-202, 'visual-style', 'real-time-3d', -204),
    (-204, 'visual-style', 'prerendered', -201),
    (-204, 'genre', 'adventure/puzzle-adventure', -201),
    (-301, 'combat-type', 'turn-based/tactical', -302),
    (-301, 'theme', 'survival', -303)
ON CONFLICT (variant_id, facet_code, term_path) DO NOTHING;

INSERT INTO fact_observation (id, build_id, variant_id, fact_code, value_type,
                              value_text, method, evidence_id) VALUES
    (-101, -101, -101, 'quicksave-input', 'text', 'F6', 'documented', -102)
ON CONFLICT (id) DO NOTHING;

INSERT INTO fact_observation (id, build_id, variant_id, fact_code, value_type,
                              value_boolean, method, evidence_id) VALUES
    (-202, -202, -203, 'optional-puzzle-randomization', 'boolean', true, 'documented', -204),
    (-301, -301, -301, 'attacks-telegraphed', 'boolean', true, 'documented', -302)
ON CONFLICT (id) DO NOTHING;

INSERT INTO design_document (id, variant_id, kind, language, revision, state, title, body,
                             origin, author, evidence_id) VALUES
    (-101, -101, 'explanation', 'pt-BR', 1, 'published', 'Salvamento rápido',
        'O jogador pode salvar o estado durante a partida pela tecla F6.', 'human', 'Curadoria do piloto', -102),
    (-102, -102, 'observed_theme', 'pt-BR', 1, 'published', 'Sobrevivência na base',
        'O jogador assume um militar isolado que precisa sobreviver a uma base ocupada por criaturas.', 'human', 'Curadoria do piloto', -103),
    (-201, -201, 'explanation', 'pt-BR', 1, 'published', 'Exploração por vistas clicáveis',
        'O jogador clica em direções disponíveis na vista para avançar ou virar. O cursor indica opções de interação.', 'human', 'Curadoria do piloto', -202),
    (-202, -202, 'explanation', 'pt-BR', 1, 'published', 'Exploração em ambiente 3D',
        'O remake reinterpreta os ambientes e interações para exploração em 3D em tela plana ou realidade virtual.', 'human', 'Curadoria do piloto', -204),
    (-203, -203, 'explanation', 'pt-BR', 1, 'published', 'Randomização de puzzles',
        'A edição reconstruída oferece uma opção de variar a configuração de puzzles.', 'human', 'Curadoria do piloto', -204),
    (-204, -204, 'explanation', 'pt-BR', 1, 'published', 'Myst original',
        'A edição original combina exploração, quebra-cabeças e narrativa com imagens pré-renderizadas.', 'human', 'Curadoria do piloto', -201),
    (-301, -301, 'explanation', 'pt-BR', 1, 'published', 'Ataques anunciados no combate por turnos',
        'A intenção de ataque inimiga aparece antes da resolução. A fase de decisão permite planejar uma resposta a cada ameaça.', 'human', 'Curadoria do piloto', -302),
    (-302, -301, 'explanation', 'en', 1, 'published', 'Telegraphed enemy attacks',
        'Enemy attacks are shown before they resolve, giving the player a turn to plan a response.', 'human', 'Curadoria do piloto', -302),
    (-303, -301, 'observed_theme', 'pt-BR', 1, 'published', 'Sobrevivência humana',
        'Máquinas pilotadas defendem o que restou da humanidade de uma ameaça alienígena.', 'human', 'Curadoria do piloto', -303)
ON CONFLICT (id) DO NOTHING;
