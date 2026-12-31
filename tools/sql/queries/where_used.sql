-- The assembly revisions that use a part. max_level 1 gives direct parents only, and null gives every level.
WITH RECURSIVE used AS (
    SELECT 1 AS level, l.revision_id, l.find_number, l.quantity, l.unit, '/' || i.id || '/' AS path
    FROM item i JOIN revision_bom_line l ON l.child_item_id = i.id
    WHERE i.number = :number
    UNION ALL
    SELECT u.level + 1, l.revision_id, l.find_number, l.quantity, l.unit, u.path || r.item_id || '/'
    FROM used u
    JOIN item_revision r ON r.id = u.revision_id
    JOIN revision_bom_line l ON l.child_item_id = r.item_id
    WHERE instr(u.path, '/' || r.item_id || '/') = 0
      AND (:max_level IS NULL OR u.level < :max_level)
)
SELECT DISTINCT u.level, d.number, d.name, d.revision, d.state, u.find_number, u.quantity, u.unit
FROM used u JOIN revision_detail d ON d.revision_id = u.revision_id
ORDER BY u.level, d.number, d.revision;
