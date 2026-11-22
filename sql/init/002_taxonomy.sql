BEGIN;
SET LOCAL search_path = catalog, pg_catalog;

INSERT INTO platform (code, name) VALUES
    ('dos', 'MS-DOS'),
    ('macintosh', 'Macintosh (clássico)'),
    ('windows', 'Windows'),
    ('linux', 'Linux');

INSERT INTO element_kind (code, name) VALUES
    ('overview', 'Visão geral'),
    ('system', 'Sistema'),
    ('mechanic', 'Mecânica'),
    ('rule', 'Regra'),
    ('physics', 'Física'),
    ('combat', 'Combate'),
    ('story', 'História'),
    ('arc', 'Arco narrativo'),
    ('character', 'Personagem'),
    ('level', 'Fase'),
    ('area', 'Área'),
    ('scene', 'Cena'),
    ('puzzle', 'Puzzle'),
    ('minigame', 'Minigame'),
    ('item', 'Item'),
    ('interface', 'Interface');

INSERT INTO facet (code, name) VALUES
    ('genre', 'Gênero de jogo'),
    ('theme', 'Tema'),
    ('setting-period', 'Época ficcional'),
    ('visual-style', 'Estilo visual'),
    ('perspective', 'Perspectiva'),
    ('story-type', 'Tipo de história'),
    ('character-archetype', 'Arquétipo de personagem'),
    ('combat-type', 'Tipo de combate'),
    ('movement-type', 'Tipo de movimento'),
    ('challenge-type', 'Tipo de desafio');

WITH vocabulary (facet_code, path, name_pt, name_en) AS (
    VALUES
        ('genre', 'adventure', 'Aventura', 'Adventure'),
        ('genre', 'adventure/puzzle-adventure', 'Aventura de puzzles', 'Puzzle adventure'),
        ('genre', 'strategy', 'Estratégia', 'Strategy'),
        ('genre', 'shooter', 'Jogo de tiro', 'Shooter'),
        ('theme', 'technology', 'Tecnologia', 'Technology'),
        ('theme', 'technology/power-restoration', 'Restauração de energia', 'Power restoration'),
        ('theme', 'technology/electronics-repair', 'Reparo de eletrônicos', 'Electronics repair'),
        ('theme', 'technology/hacking', 'Invasão digital', 'Hacking'),
        ('theme', 'family', 'Família', 'Family'),
        ('theme', 'family/betrayal', 'Traição familiar', 'Family betrayal'),
        ('theme', 'survival', 'Sobrevivência', 'Survival'),
        ('setting-period', 'historical', 'Passado histórico', 'Historical past'),
        ('setting-period', 'historical/industrial', 'Era industrial', 'Industrial era'),
        ('setting-period', 'contemporary', 'Contemporâneo', 'Contemporary'),
        ('setting-period', 'future', 'Futuro', 'Future'),
        ('visual-style', 'pixel-art', 'Arte em pixels', 'Pixel art'),
        ('visual-style', 'prerendered', 'Pré-renderizado', 'Pre-rendered'),
        ('visual-style', 'real-time-3d', '3D em tempo real', 'Real-time 3D'),
        ('perspective', 'first-person', 'Primeira pessoa', 'First person'),
        ('perspective', 'top-down', 'Vista superior', 'Top-down'),
        ('story-type', 'mystery', 'Mistério', 'Mystery'),
        ('story-type', 'mystery/investigation', 'Investigação', 'Investigation'),
        ('story-type', 'survival', 'História de sobrevivência', 'Survival story'),
        ('character-archetype', 'mentor', 'Mentor', 'Mentor'),
        ('character-archetype', 'rival', 'Rival', 'Rival'),
        ('character-archetype', 'explorer', 'Explorador', 'Explorer'),
        ('combat-type', 'turn-based', 'Por turnos', 'Turn-based'),
        ('combat-type', 'turn-based/tactical', 'Tático por turnos', 'Tactical turn-based'),
        ('combat-type', 'real-time', 'Em tempo real', 'Real-time'),
        ('movement-type', 'grid', 'Por células', 'Grid movement'),
        ('movement-type', 'continuous', 'Contínuo', 'Continuous movement'),
        ('challenge-type', 'logic', 'Lógica', 'Logic'),
        ('challenge-type', 'logic/connection', 'Conexão', 'Connection'),
        ('challenge-type', 'reaction', 'Reflexo', 'Reaction')
), inserted_terms AS (
    INSERT INTO term (facet_code, path)
    SELECT facet_code, path FROM vocabulary
    RETURNING facet_code, path
)
INSERT INTO term_name (facet_code, term_path, language, name, is_preferred)
SELECT t.facet_code, t.path, label.language, label.name, true
FROM inserted_terms AS t
JOIN vocabulary AS vocab ON vocab.facet_code = t.facet_code AND vocab.path = t.path
CROSS JOIN LATERAL (VALUES ('pt-BR', vocab.name_pt), ('en', vocab.name_en)) AS label (language, name);

INSERT INTO term_name (facet_code, term_path, language, name) VALUES
    ('theme', 'technology/hacking', 'pt-BR', 'Hacking'),
    ('genre', 'adventure', 'pt-BR', 'Adventure'),
    ('movement-type', 'grid', 'pt-BR', 'Grade'),
    ('challenge-type', 'logic/connection', 'en', 'Circuit puzzle');

INSERT INTO unit_of_measure (code, name) VALUES
    ('degrees', 'graus'),
    ('cells', 'células'),
    ('seconds', 'segundos'),
    ('world-units-per-second-squared', 'unidades do mundo por segundo ao quadrado'),
    ('points', 'pontos');

INSERT INTO fact_definition (code, name, value_type, unit_code) VALUES
    ('rotation-step', 'Ângulo por ação de rotação', 'number', 'degrees'),
    ('movement-limit', 'Alcance de movimento por turno', 'number', 'cells'),
    ('time-limit', 'Limite de tempo', 'number', 'seconds'),
    ('gravity-acceleration', 'Aceleração gravitacional', 'number', 'world-units-per-second-squared'),
    ('score-on-success', 'Pontuação ao concluir', 'number', 'points'),
    ('attacks-telegraphed', 'Ataques inimigos anunciados com antecedência', 'boolean', NULL),
    ('optional-puzzle-randomization', 'Opção de randomizar puzzles', 'boolean', NULL),
    ('movement-rule', 'Tipo de movimento', 'term', NULL),
    ('success-condition', 'Condição de sucesso', 'text', NULL),
    ('quicksave-input', 'Comando padrão para salvamento rápido', 'text', NULL);

COMMIT;
