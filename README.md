# Catálogo de design de jogos

Banco PostgreSQL para pesquisar elementos de jogos de várias eras e recuperar referências para novos projetos. O piloto tem três jogos fictícios com casos controlados e três jogos reais com recortes citados.

## Executar

Requer Docker e o plugin Docker Compose.

```sh
docker compose up -d --wait
docker compose exec -T db psql -X -U games -d games -f seed.sql
docker compose exec -T db psql -X -U games -d games -f demo.sql
docker compose exec -T db psql -Xq -U games -d games -f test.sql
```

O banco `games` usa o schema `catalog`. O Compose mantém os dados no volume `pgdata` e oferece acesso local via `docker compose exec db psql -U games -d games`. O serviço inicia sem porta publicada no host. A variável `GAMES_DB_PASSWORD` permite configurar a senha antes da primeira inicialização.

O PostgreSQL aplica o DDL e os vocabulários de `sql/init/` ao criar um volume vazio. A carga em `sql/seed.sql` é transacional e pode rodar novamente. IDs negativos identificam linhas do piloto. Novos registros usam IDs positivos gerados pelo banco. O teste executa a carga duas vezes, verifica os resultados e reverte as alterações feitas para testar integridade e edição.

## Como o catálogo representa um jogo

```mermaid
erDiagram
    GAME ||--o{ EDITION : "tem"
    EDITION ||--o{ GAME_RELEASE : "é distribuída em"
    PLATFORM ||--o{ GAME_RELEASE : "recebe"
    GAME_RELEASE ||--o{ BUILD : "tem"
    GAME ||--o{ ELEMENT : "contém"
    ELEMENT ||--o{ VARIANT : "varia"
    VARIANT ||--o{ BUILD_VARIANT : "é encontrada em"
    BUILD ||--o{ BUILD_VARIANT : "registra"
    BUILD_VARIANT ||--o{ OCCURRENCE : "aparece em"
    BUILD_VARIANT ||--o{ FACT_OBSERVATION : "tem evidência de"
    VARIANT }o--o{ DESIGN_PATTERN : "exemplifica"
    VARIANT ||--o{ ADAPTATION : "inspira"
```

- **Elemento.** Identidade estável de um minigame, mecânica, sistema, regra, física, história, personagem, fase ou cena. Em Estação de Vidro, a mesma variante aparece em DOS e no port Windows. O remake tem outra variante do mesmo elemento.
- **Variante e ocorrência.** Cada build associa uma variante ao elemento. Use ocorrências para indicar onde a variante aparece. Um caminho como `torre/painel/gerador` identifica uma aparição. A mesma personagem pode aparecer em duas cenas. Sistemas globais podem existir na build com zero ocorrências.
- **Progressão.** Use `occurrence_relation` para transições, pré-requisitos e outras ligações dentro da build. A condição fica na aresta. A árvore indica onde os elementos estão e o grafo registra como a partida avança.
- **Padrão.** Descreve uma dinâmica ou estrutura reaproveitável. A ligação `variant_pattern` permite encontrar “girar peças para conectar terminais” em cenas de gerador e de reparo de rádio.
- **Facetas.** `facet`, `term` e `term_name` guardam vocabulário, hierarquia e nomes por idioma. Um filtro por `turn-based` inclui `turn-based/tactical`. Para resolver um alias, filtre `term_name` por faceta, idioma e `lower(name)`. A época narrada vem da faceta `setting-period`. A data de lançamento vem do lançamento, com mês e dia opcionais.
- **Fatos e fontes.** `fact_definition` fixa o tipo e, para número, a unidade canônica. `fact_observation` registra o valor de uma build e variante, com ocorrência opcional, modo, dificuldade, método e evidência. Uma evidência aponta para uma fonte e um localizador como página, seção ou timestamp. Mantenha medições divergentes em linhas distintas. Para um valor desconhecido, deixe a observação ausente.
- **Texto e autoria.** `design_document` guarda explicações, temas observados, descrições de padrões e sugestões de adaptação. Há uma revisão publicada por proprietário, papel e idioma. Para editar, crie outra revisão em rascunho e substitua a anterior em uma transação. Registros de IA referenciam `generation_run`. A geração do piloto está marcada como sintética.
- **Adaptação.** Vincula a variante que inspirou a ideia, um padrão quando aplicável e um ou mais temas-alvo. Essas sugestões têm um papel próprio na busca e podem ser incluídas explicitamente.

## Consultar

`catalog.element_context` expõe jogo, edição, plataforma, build, variante, ocorrência, cena mais próxima e evidência de presença. Uma variante retorna uma linha por ocorrência ou uma linha sem ocorrência se for global. `catalog.search_document` expõe documentos publicados, papel textual, autoria, revisão, vetor lexical e citação. `catalog.cited_evidence` resolve IDs de evidência para fonte e localizador.

`sql/queries.sql` prepara as consultas na sessão do `psql`. `sql/demo.sql` executa os exemplos. Para trocar parâmetros, abra uma sessão interativa, rode `\i queries.sql` e use `EXECUTE`.

| Consulta | Parâmetros em ordem |
|---|---|
| `minigames_by_pattern` | Padrão, caminho do tema, plataforma, ano inicial, ano final. O tema pode vir da variante, da ocorrência ou da cena mais próxima. |
| `thematic_adaptations` | Caminho do tema-alvo, idioma, texto de busca, plataforma. |
| `combat_by_number` | Caminho do tipo de combate, código do fato, valor máximo na unidade canônica, modo, dificuldade. |
| `stories_and_characters` | Caminho do tipo de história, arquétipo, época ficcional, estilo visual. |
| `scene_paths` | ID da build, caminho inicial, profundidade máxima em transições. O resultado inclui condições e IDs de evidência passíveis de consulta. |
| `compare_variants` | Código do jogo, código do elemento. |
| `search_catalog` | Idioma, texto, tipo de elemento, incluir adaptações, incluir jogos fictícios. |

Use `NULL` para omitir os filtros de tema, plataforma, ano, tipo, facetas ou dificuldade quando opcionais. Em `thematic_adaptations`, o tema-alvo é obrigatório e o texto pode ser `NULL`. Em `scene_paths`, uma profundidade de zero retorna só o ponto de partida. O percurso evita revisitar ocorrências na mesma rota.

### Exemplo de recuperação para IA

A consulta abaixo combina período, faceta de combate e texto publicado. Ela retorna citações junto com o texto que pode fundamentar uma resposta ou um complemento de design.

```sql
SELECT c.game_title, c.edition_title, c.version_label, d.document_id, d.revision,
       d.body, d.source_title, d.source_url, d.evidence_locator
FROM catalog.search_document AS d
JOIN catalog.element_context AS c ON c.variant_id = d.variant_id
WHERE d.kind = 'explanation'
  AND d.language = 'pt-BR'
  AND NOT c.is_fixture
  AND c.element_kind = 'combat'
  AND c.release_year >= 1990
  AND catalog.context_has_term(c.variant_id, c.occurrence_id, 'combat-type', 'turn-based')
  AND d.search_vector @@ catalog.text_query('pt-BR', 'ataques')
ORDER BY d.document_id, c.build_id, c.occurrence_id
LIMIT 20;
```

A busca textual usa os dicionários de português e inglês do PostgreSQL e índices GIN. O vocabulário fornece caminhos estáveis entre idiomas. IDs e revisões de documentos permitem associar embeddings em uma migração posterior. Vendas, receita, avaliações e reclamações poderão referenciar `game` ou `game_release` conforme a granularidade da fonte.

## Fontes do piloto documentado

- DOOM shareware para DOS. Lançamento original e salvamento rápido na build 1.8. [Cronologia da id Software](https://slayersclub.bethesda.net/en-US/news/id-software-35th-anniversary) e [README da versão 1.8](https://www.doomclassic.com/doominfo.htm)
- Myst. Exploração por cliques no original e interações revistas no remake, com randomização de puzzles como opção. [Cyan](https://cyan.com/games/myst/), [manual original para Macintosh](https://www.mocagh.org/broderbund/myst-manual-mac.pdf) e [página do remake](https://store.steampowered.com/app/1255560/Myst/)
- Into the Breach. Combate por turnos com ataques inimigos anunciados. [Subset Games no Steam](https://store.steampowered.com/app/590380/Into_The_Breach/)

## Piloto de exploração em grafo

O [piloto Apache AGE](age/README.md) acrescenta consultas de feitiços em contexto de batalha, efeitos e neutralizações, e analogias por padrões compartilhados. Ele usa uma cópia do catálogo em um Compose separado.

## Inventário My Abandonware Puzzle

`data/myabandonware_puzzle_catalog.tsv` guarda metadados das páginas públicas
observadas. `data/myabandonware_page_status.tsv` guarda o estado de cada página
1–235. A coleta atual encontrou 3.112 listagens em 208 páginas. Oito páginas
retornaram conteúdo parcial e 27 rotas retornaram indisponível. O site mudou a
quantidade e a disponibilidade durante a coleta, portanto páginas ausentes ficam
registradas como lacuna, sem nomes inventados.

`data/myabandonware_puzzle_manifest.tsv` aplica exclusões determinísticas para
jogos de tabuleiro ou cartas, Sudoku, caça-palavras e palavras cruzadas, 2048 e
clones de Tetris. O manifesto mantém 2.894 candidatos e 218 excluídos. Revise a
classificação antes de publicar fatos como definitivos.

Carregar o inventário no PostgreSQL:

```sh
docker compose exec -T db psql -X -U games -d games -f /workspace/sql/init/003_external_catalog.sql
docker compose exec -T db psql -X -U games -d games -f /workspace/sql/seed_myabandonware.sql
```

O Compose monta `./data` em `/workspace/data`. As tabelas
`external_catalog_run`, `external_catalog_page` e `external_game_listing`
separam inventário bruto de `game`, `edition`, `build` e fatos confirmados.

## Fila REA

`scripts/build_rea_queue.py` gera `data/myabandonware_rea_queue.jsonl`. A fila
contém só candidatos. Sem arquivo local fornecido pelo usuário ou redistribuível,
o item fica `blocked`. Não baixei arquivos executáveis de abandonware nem os
incluí no Git. Coloque artefatos autorizados em
`artifacts/myabandonware/<listing_key>/` e gere a fila novamente.

`analysis/README.md` define o protocolo REA para overview, strings, recursos,
procedimentos, pseudocódigo, cenas, mecânicas, fatos, confiança e evidência.
Hashes e referências entram no banco. Arquivos binários ficam fora do banco e do
repositório.

## Lote local de artefatos e links selecionados

`data/myabandonware_batch_02.tsv` registra dez links diretos escolhidos para a
próxima rodada. `data/local_artifacts.tsv` registra nove arquivos locais com
hash, tamanho e estado de extração. O relatório resumido REA está em
`analysis/rea/local_batch_01.json`. Arquivos de jogos e snapshot bruto ficam
fora do Git.
