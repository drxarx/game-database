# Benchmark do piloto AGE

PostgreSQL 18.6 (Debian 18.6-1.pgdg13+2) / AGE 1.8.0. 10.000 elementos sintéticos adicionados. Projeção total com 21.374 vértices e 52.062 relações.

Mediana de 5 primeiras execuções em conexões novas. Mediana e p95 de 25 execuções após aquecimento na mesma conexão.
O delta de RSS é medido no backend PostgreSQL após preparar as consultas e depois das execuções. Inclui páginas compartilhadas residentes.

| Consulta | Motor | Linhas | Fria p50 (ms) | Quente p50 (ms) | Quente p95 (ms) | Δ RSS fria p50 (MiB) | Δ RSS quente (MiB) |
|---|---|---:|---:|---:|---:|---:|---:|
| spells | SQL | 418 | 35.52 | 25.50 | 30.95 | 12.4 | 12.5 |
| spells | AGE | 418 | 81.39 | 67.73 | 79.90 | 13.9 | 14.2 |
| counters | SQL | 2 | 3.36 | 1.67 | 3.16 | 2.5 | 2.6 |
| counters | AGE | 2 | 83.08 | 1.30 | 3.54 | 27.3 | 27.8 |
| minigames | SQL | 1001 | 188.26 | 163.37 | 180.76 | 18.0 | 18.4 |
| minigames | AGE | 1001 | 226.19 | 200.25 | 267.25 | 21.3 | 22.1 |

## Leitura dos resultados

- **Feitiços.** A combinação de tipo de combate, tipo de habilidade e tom da build teve a mesma resposta nos dois motores. SQL ficou em 31 ms no p95 quente. AGE ficou em 80 ms.
- **Neutralizações.** Cypher representa a cadeia de um a três passos com um padrão de comprimento variável. A mediana quente ficou próxima entre os motores. Na primeira consulta da sessão, AGE levou 83 ms e acrescentou 27,3 MiB de RSS. SQL levou 3,4 ms e acrescentou 2,5 MiB.
- **Minigames.** O padrão compartilhado gerou 1.001 resultados com contexto temático. SQL ficou em 181 ms no p95 quente. AGE ficou em 267 ms.
- **Decisão.** Usar SQL para filtros de catálogo e consultas por padrão. Manter AGE como opção de exploração de cadeias com tipos de relação definidos. Os resultados medem esta carga sintética com uma conexão por vez.
