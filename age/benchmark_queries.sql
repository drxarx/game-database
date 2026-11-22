\ir queries.sql
\ir parameters.sql
\ir parity.sql
SELECT 'spells', count(*) FROM age_spells_result
UNION ALL SELECT 'counters', count(*) FROM age_counters_result
UNION ALL SELECT 'minigames', count(*) FROM age_minigames_result;
