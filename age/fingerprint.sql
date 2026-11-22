BEGIN;
SET LOCAL search_path = ag_catalog, pg_catalog, pg_temp;
\ir read_projection.sql
SELECT count(*), md5(string_agg(jsonb_build_array(label, key, kind)::text, E'\n'
    ORDER BY label, key))
FROM loaded_vertex;
SELECT count(*), md5(string_agg(to_jsonb(loaded_edge)::text, E'\n'
    ORDER BY label, source_label, source_key, target_label, target_key, relation_id, evidence_id))
FROM loaded_edge;
ROLLBACK;
