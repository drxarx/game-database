CREATE TEMP TABLE sql_spells_result AS EXECUTE sql_spells('turn-based', 'spell', 'epic');
CREATE TEMP TABLE age_spells_result AS EXECUTE graph_spells(:'spell_terms');
CREATE TEMP TABLE sql_counters_result AS EXECUTE sql_counters(-41012);
CREATE TEMP TABLE age_counters_result AS EXECUTE graph_counters(:'geada');
CREATE TEMP TABLE sql_minigames_result AS EXECUTE sql_minigames(-1103, 'technology/power-restoration');
CREATE TEMP TABLE age_minigames_result AS EXECUTE graph_minigames(:'gerador', 'technology/power-restoration');

DO $parity$
DECLARE
    scenario text;
    sql_result name;
    age_result name;
    different boolean;
BEGIN
    FOREACH scenario IN ARRAY ARRAY['spells', 'counters', 'minigames'] LOOP
        sql_result := 'sql_' || scenario || '_result';
        age_result := 'age_' || scenario || '_result';
        EXECUTE format(
            'SELECT EXISTS ((TABLE pg_temp.%1$I EXCEPT ALL TABLE pg_temp.%2$I)
             UNION ALL (TABLE pg_temp.%2$I EXCEPT ALL TABLE pg_temp.%1$I))',
            sql_result, age_result
        ) INTO different;
        IF different THEN
            RAISE EXCEPTION 'SQL e AGE retornaram resultados diferentes em %', scenario;
        END IF;
    END LOOP;
END;
$parity$;
