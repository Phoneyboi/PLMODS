-- Everything that happened to an item: the item itself, its revisions, and their content.
WITH revisions AS (
    SELECT i.id AS item_id, r.id AS revision_id
    FROM plm.item i JOIN plm.item_revision r ON r.item_id = i.id WHERE i.number = %(number)s
), content AS (
    SELECT rel.id AS link_id, rel.target_id AS object_id
    FROM revisions JOIN plm.relationship rel ON rel.source_id = revision_id
    JOIN plm.object o ON o.id = rel.id AND o.core_type IN ('HasMetadataSet', 'HasDataset', 'HasBOM')
), subjects AS (
    SELECT item_id AS id FROM revisions
    UNION SELECT revision_id FROM revisions
    UNION SELECT link_id FROM content
    UNION SELECT object_id FROM content
    UNION SELECT v.id FROM content JOIN plm.version v ON v.versioned_object_id = object_id
    UNION SELECT b.id FROM revisions JOIN plm.baseline b ON b.item_revision_id = revision_id
)
SELECT o.created_at AS at, e.action, a.name AS by, ru.name AS responsible_user,
       coalesce(s.type, 'deleted object') AS subject_type, e.details
FROM plm.audit_event e
JOIN plm.object o ON o.id = e.id
JOIN plm.actor a ON a.id = o.created_by
LEFT JOIN plm.actor ru ON ru.id = e.responsible_user_id
LEFT JOIN plm.object s ON s.id = e.subject
WHERE e.subject IN (SELECT id FROM subjects)
ORDER BY o.created_at, length(e.id), e.id;
