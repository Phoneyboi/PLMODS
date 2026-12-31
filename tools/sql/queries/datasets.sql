-- The Datasets of one revision, with the files in their current version.
SELECT ds.name, t.label AS kind, ds.role, c.version_number AS version,
       (SELECT array_agg(f.file_name ORDER BY vf.position)
        FROM plm.dataset_version_file vf JOIN plm.file f ON f.id = vf.file_id
        WHERE vf.dataset_version_id = c.version_id) AS files
FROM plm.revision_detail d
JOIN plm.current_content c ON c.revision_id = d.revision_id
JOIN plm.dataset ds ON ds.id = c.versioned_object_id
JOIN plm.dataset_type t ON t.id = ds.dataset_type_id
JOIN plm.object o ON o.id = ds.id
WHERE d.number = %(number)s AND d.revision = %(revision)s
ORDER BY o.created_at, length(ds.id), ds.id;
