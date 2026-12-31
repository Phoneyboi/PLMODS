-- The full BOM of an assembly, at every level.
-- rule is 'latestReleased' or 'latest'. It picks each child revision, and the top one when revision is null.
-- A line whose part has no matching revision is kept and explained in the problem column.
-- total_quantity multiplies the quantities down the tree, so it is the amount in one top-level assembly.
WITH RECURSIVE tree AS (
    SELECT 0 AS level, NULL AS find_number, d.item_id, d.revision_id, NULL AS quantity, NULL AS unit,
           1.0 AS total_quantity, '/' || d.item_id || '/' AS path, '' AS sort_key
    FROM revision_detail d
    WHERE d.number = :number
      AND CASE WHEN :revision IS NOT NULL THEN d.revision = :revision
               WHEN :rule = 'latest' THEN d.is_latest
               ELSE d.is_latest_released END
    UNION ALL
    SELECT t.level + 1, l.find_number, l.child_item_id,
           (SELECT d.revision_id FROM revision_detail d
            WHERE d.item_id = l.child_item_id
              AND CASE WHEN :rule = 'latest' THEN d.is_latest ELSE d.is_latest_released END),
           l.quantity, l.unit, t.total_quantity * l.quantity, t.path || l.child_item_id || '/',
           t.sort_key || '/' || substr('000000000000' || l.find_number, -12)
    FROM tree t
    JOIN revision_bom_line l ON l.revision_id = t.revision_id
    WHERE instr(t.path, '/' || l.child_item_id || '/') = 0
)
SELECT t.level, t.find_number, i.number, i.name, r.revision_label AS revision, s.label AS state,
       t.quantity, t.unit, t.total_quantity,
       CASE WHEN t.revision_id IS NULL THEN 'No revision matches the rule' END AS problem
FROM tree t
JOIN item i ON i.id = t.item_id
LEFT JOIN item_revision r ON r.id = t.revision_id
LEFT JOIN lifecycle_state s ON s.id = r.lifecycle_state_id
ORDER BY t.sort_key;
