-- What one Baseline recorded: the exact revision at every position.
WITH RECURSIVE tree AS (
    SELECT e.id, 0 AS level, e.item_revision_id, e.bom_line_id, ARRAY[]::text[] AS sort_key
    FROM plm.baseline_entry e WHERE e.baseline_id = %(baseline_id)s AND e.parent_entry_id IS NULL
    UNION ALL
    SELECT e.id, t.level + 1, e.item_revision_id, e.bom_line_id, t.sort_key || lpad(l.find_number, 12, '0')
    FROM tree t JOIN plm.baseline_entry e ON e.parent_entry_id = t.id
    JOIN plm.bom_line l ON l.id = e.bom_line_id
)
SELECT t.level, l.find_number, d.number, d.name, d.revision, l.quantity, l.unit
FROM tree t
JOIN plm.revision_detail d ON d.revision_id = t.item_revision_id
LEFT JOIN plm.bom_line l ON l.id = t.bom_line_id
ORDER BY t.sort_key;
