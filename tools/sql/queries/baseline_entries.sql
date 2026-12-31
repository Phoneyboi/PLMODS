-- What one Baseline recorded: the exact revision at every position.
WITH RECURSIVE tree AS (
    SELECT e.id, 0 AS level, e.item_revision_id, e.bom_line_id, '' AS sort_key
    FROM baseline_entry e WHERE e.baseline_id = :baseline_id AND e.parent_entry_id IS NULL
    UNION ALL
    SELECT e.id, t.level + 1, e.item_revision_id, e.bom_line_id, t.sort_key || '/' || substr('000000000000' || l.find_number, -12)
    FROM tree t JOIN baseline_entry e ON e.parent_entry_id = t.id
    JOIN bom_line l ON l.id = e.bom_line_id
)
SELECT t.level, l.find_number, d.number, d.name, d.revision, l.quantity, l.unit
FROM tree t
JOIN revision_detail d ON d.revision_id = t.item_revision_id
LEFT JOIN bom_line l ON l.id = t.bom_line_id
ORDER BY t.sort_key;
