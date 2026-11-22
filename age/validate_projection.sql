\ir read_projection.sql

DO $validate$
BEGIN
    IF EXISTS (
        (SELECT label, key, kind FROM projected_vertex EXCEPT ALL SELECT label, key, kind FROM loaded_vertex)
        UNION ALL
        (SELECT label, key, kind FROM loaded_vertex EXCEPT ALL SELECT label, key, kind FROM projected_vertex)
    ) THEN
        RAISE EXCEPTION 'Vértices do AGE divergem do catálogo';
    END IF;

    IF EXISTS (
        (SELECT label, source_label, source_key, target_label, target_key, relation_id, evidence_id
         FROM projected_edge EXCEPT ALL TABLE loaded_edge)
        UNION ALL
        (TABLE loaded_edge EXCEPT ALL
         SELECT label, source_label, source_key, target_label, target_key, relation_id, evidence_id FROM projected_edge)
    ) THEN
        RAISE EXCEPTION 'Relações do AGE divergem do catálogo';
    END IF;
END;
$validate$;

SELECT (SELECT count(*) FROM loaded_vertex) AS vertices,
       (SELECT count(*) FROM loaded_edge) AS arestas;
