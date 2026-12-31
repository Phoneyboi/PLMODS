-- The Datasets of one revision, with the files in their current version as a JSON list.
SELECT ds.name, t.label AS kind, ds.role, c.version_number AS version,
       (SELECT json_group_array(file_name) FROM (
            SELECT f.file_name FROM dataset_version_file vf JOIN file f ON f.id = vf.file_id
            WHERE vf.dataset_version_id = c.version_id ORDER BY vf.position)) AS files
FROM revision_detail d
JOIN current_content c ON c.revision_id = d.revision_id
JOIN dataset ds ON ds.id = c.versioned_object_id
JOIN dataset_type t ON t.id = ds.dataset_type_id
JOIN object o ON o.id = ds.id
WHERE d.number = :number AND d.revision = :revision
ORDER BY o.created_at, length(ds.id), ds.id;
