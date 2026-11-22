# Catálogo de design com Apache AGE

O piloto usa Apache AGE no PostgreSQL 18 para explorar caminhos entre elementos de jogos. O schema relacional `catalog` mantém os fatos, textos, revisões e referências. O grafo devolve as chaves das ocorrências, variantes e relações que sustentam uma descoberta.

## Executar o piloto

Com o catálogo base criado pelo Compose principal, rode na raiz do projeto:

```sh
bash age/pilot.sh setup
bash age/pilot.sh demo
bash age/pilot.sh test
bash age/pilot.sh benchmark
```

`setup` inicializa o projeto Compose `gamesdatabase-age`, com volume próprio e acesso por `docker compose exec`. Na primeira execução, copia o schema `catalog` do banco principal com `pg_dump`. As próximas execuções reusam a cópia e reaplicam os dados do piloto de forma idempotente.

`rebuild` reconstrói `game_design` em uma única transação a partir da cópia. A projeção valida tipos das relações, pontas, contagens, chaves lógicas e evidências antes de publicar. Rode `bash age/pilot.sh rebuild` após editar dados na cópia. O teste compara impressões digitais da projeção após nova carga e após uma falha injetada antes do commit.

O benchmark requer Python 3, usa a biblioteca padrão e cria uma base temporária no projeto AGE. Os 10 mil elementos gerados usam termos e padrões compartilhados. A base temporária é removida ao fim. O [relatório local](RESULTS.md) registra os dados medidos.

## Modelo projetado

```mermaid
flowchart LR
    Game["Jogo"] --> Build["Build"]
    Build --> Overview["Visão geral"]
    Overview --> Epic["Tom épico"]
    Build --> Battle["Ocorrência de combate"]
    Battle --> Type["Variante com tipo por turnos"]
    Battle -->|USA_HABILIDADE| Spell["Ocorrência do feitiço"]
    Spell -->|APLICA_EFEITO| Freeze["Ocorrência do congelamento"]
    Warmth["Ocorrência do calor"] -->|NEUTRALIZA_EFEITO| Freeze
    Freeze --> Family["Família de efeitos de imobilização"]
    Snare["Travamento mecânico"] --> Family
```

- O catálogo acrescenta `ability` e `effect` como tipos de elemento. As facetas `ability-type`, `effect-type` e `narrative-tone` registram feitiços, famílias de efeito e tom épico.
- `USA_HABILIDADE` liga combate a habilidade. `APLICA_EFEITO` liga habilidade a efeito. `NEUTRALIZA_EFEITO` liga causa neutralizadora ao efeito que ela neutraliza. São relações sobre ocorrências na mesma build, com evidência e condição opcional no registro SQL.
- Os vértices AGE usam uma propriedade `key` com ID textual do catálogo ou chave de termo `faceta:caminho`. As arestas usam `relation_id` para consultar a relação original e `evidence_id` para recuperar a fonte. As hierarquias e vínculos com padrões são projetados uma vez por relação.
- Família de efeito e padrão em comum sustentam analogias entre jogos. A consulta pode recuperar um torno de contenção como referência para um feitiço que imobiliza. As duas ocorrências mantêm suas respectivas fontes.

## Consultas

Em uma sessão do piloto, use `\i age/queries.sql` e `\i age/parameters.sql`. Os parâmetros do Cypher são mapas `agtype` de consultas preparadas.

| Consulta | Caminho recuperado |
|---|---|
| `graph_spells` | Tom da build, combate e habilidade usada, com os tipos das variantes de cada ocorrência. |
| `graph_counters` | Efeito aplicado e até três neutralizações registradas, em ordem e com IDs das relações. |
| `graph_minigames` | Padrão em comum com outro jogo e tema distinto, incluindo a cena quando conhecida. |
| `graph_effect_analogies` | Habilidades de outros jogos que aplicam efeitos da mesma família. |

`age/demo.sql` cruza os resultados com `catalog` para exibir build, cena, descrição, duração em turnos e citações. As buscas de referência mostram relações registradas. As analogias exibem o conceito em comum e permitem à IA usá-lo como ponto de partida para uma adaptação.

`age/test.sql` compara as três consultas principais com suas equivalentes SQL. Os casos incluem uma habilidade em outra build, uma arena em tempo real na mesma build, um minigame de mesmo tema com dinâmica diferente e um efeito semelhante sem neutralização registrada.

[Documentação do Apache AGE](https://age.apache.org/age-manual/master/clauses/match.html)
