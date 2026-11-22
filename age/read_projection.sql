-- Compare loaded AGE data against the snapshot without exposing AGE physical IDs.
CREATE TEMP TABLE loaded_vertex ON COMMIT DROP AS
SELECT v.id, tbl.relname::text AS label,
       v.properties::jsonb ->> 'key' AS key, v.properties::jsonb ->> 'kind' AS kind
FROM game_design."_ag_label_vertex" AS v
JOIN pg_class AS tbl ON tbl.oid = v.tableoid;
ALTER TABLE loaded_vertex ADD PRIMARY KEY (id);

CREATE TEMP TABLE loaded_edge ON COMMIT DROP AS
SELECT tbl.relname::text AS label,
       origin.label AS source_label, origin.key AS source_key,
       destination.label AS target_label, destination.key AS target_key,
       (e.properties::jsonb ->> 'relation_id')::bigint AS relation_id,
       (e.properties::jsonb ->> 'evidence_id')::bigint AS evidence_id
FROM game_design."_ag_label_edge" AS e
JOIN pg_class AS tbl ON tbl.oid = e.tableoid
LEFT JOIN loaded_vertex AS origin ON origin.id = e.start_id
LEFT JOIN loaded_vertex AS destination ON destination.id = e.end_id;
