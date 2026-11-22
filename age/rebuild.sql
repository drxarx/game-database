\set ON_ERROR_STOP on
LOAD 'age';
BEGIN ISOLATION LEVEL REPEATABLE READ;
SET LOCAL search_path = ag_catalog, pg_catalog, pg_temp;
SET LOCAL client_min_messages = warning;

DO $lock$
DECLARE
    invalid record;
BEGIN
    IF NOT pg_try_advisory_xact_lock(hashtextextended('gamesdatabase-age/projection', 0)) THEN
        RAISE EXCEPTION 'Já existe uma reconstrução do grafo em andamento';
    END IF;

    SELECT * INTO invalid FROM catalog_graph.invalid_relationship ORDER BY id LIMIT 1;
    IF FOUND THEN
        RAISE EXCEPTION 'Relação % (%) tem tipos incompatíveis: % e %',
            invalid.id, invalid.kind, invalid.source_kind, invalid.target_kind;
    END IF;
END;
$lock$;

SELECT set_config('catalog_graph.load_directory', :'load_dir', true) AS load_directory \gset
\ir projection.sql

DO $load$
DECLARE
    graph constant name := 'game_design';
    load_directory constant text := current_setting('catalog_graph.load_directory');
    vertex_file constant text := load_directory || '/vertices.csv';
    edge_file constant text := load_directory || '/edges.csv';
    vertex_label name;
    edge_label name;
BEGIN
    IF EXISTS (SELECT FROM ag_graph WHERE name = graph) THEN
        PERFORM drop_graph(graph, true);
    END IF;
    PERFORM create_graph(graph);

    FOR vertex_label IN
        SELECT unnest(ARRAY['Game', 'Build', 'Variant', 'Occurrence', 'Term', 'Pattern'])
    LOOP
        EXECUTE format('SELECT create_vlabel(%L, %L)', graph, vertex_label);
        EXECUTE format($copy$
            COPY (
                SELECT file_id AS id, to_json(key) AS key, to_json(kind) AS kind
                FROM projected_vertex WHERE label = %L ORDER BY file_id
            ) TO %L WITH (FORMAT csv, HEADER)
        $copy$, vertex_label, '/tmp/age/' || vertex_file);
        PERFORM load_labels_from_file(graph, vertex_label, vertex_file, true, true);
    END LOOP;

    FOR edge_label IN
        SELECT DISTINCT graph_label FROM catalog_graph.relationship_type
        UNION
        SELECT unnest(ARRAY[
            'TEM_BUILD', 'TEM_VARIANTE', 'TEM_OCORRENCIA', 'OCORRE_COMO', 'CONTEM',
            'CLASSIFICADA_COMO', 'SUBTIPO_DE', 'EXEMPLIFICA'
        ])
    LOOP
        EXECUTE format('SELECT create_elabel(%L, %L)', graph, edge_label);
        EXECUTE format($copy$
            COPY (
                SELECT source_file_id AS start_id, source_label AS start_vertex_type,
                       target_file_id AS end_id, target_label AS end_vertex_type,
                       coalesce(evidence_id::text, 'null') AS evidence_id,
                       coalesce(relation_id::text, 'null') AS relation_id
                FROM projected_edge WHERE label = %L
                ORDER BY source_file_id, target_file_id, relation_id
            ) TO %L WITH (FORMAT csv, HEADER)
        $copy$, edge_label, '/tmp/age/' || edge_file);
        PERFORM load_edges_from_file(graph, edge_label, edge_file, true);
    END LOOP;
END;
$load$;

CREATE INDEX occurrence_properties_idx ON game_design."Occurrence" USING gin (properties);
CREATE INDEX variant_properties_idx ON game_design."Variant" USING gin (properties);

\ir validate_projection.sql

\if :{?fail_before_commit}
DO $test$ BEGIN RAISE EXCEPTION 'falha de teste antes do COMMIT'; END; $test$;
\endif

COMMIT;
