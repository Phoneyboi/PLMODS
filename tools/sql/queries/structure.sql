-- The full BOM of an assembly, at every level.
-- rule is 'latestReleased' or 'latest'. It picks each child revision, and the top one when revision is null.
-- A line whose part has no matching revision is kept and explained in the problem column.
-- total_quantity multiplies the quantities down the tree, so it is the amount in one top-level assembly.
WITH RECURSIVE tree AS (
    SELECT 0 AS level, NULL::text AS find_number, d.item_id, d.number, d.name,
           d.revision_id, d.revision, d.state, NULL::numeric AS quantity, NULL::text AS unit,
           1::numeric AS total_quantity, ARRAY[d.item_id] AS path, ARRAY[]::text[] AS sort_key
    FROM plm.revision_detail d
    WHERE d.number = %(number)s
      AND CASE WHEN %(revision)s::text IS NOT NULL THEN d.revision = %(revision)s
               WHEN %(rule)s = 'latest' THEN d.is_latest
               ELSE d.is_latest_released END
    UNION ALL
    SELECT t.level + 1, l.find_number, i.id, i.number, i.name,
           c.revision_id, c.revision, c.state, l.quantity, l.unit,
           t.total_quantity * l.quantity, t.path || i.id, t.sort_key || lpad(l.find_number, 12, '0')
    FROM tree t
    JOIN plm.revision_bom_line l ON l.revision_id = t.revision_id
    JOIN plm.item i ON i.id = l.child_item_id
    LEFT JOIN LATERAL (
        SELECT d.revision_id, d.revision, d.state FROM plm.revision_detail d
        WHERE d.item_id = i.id
          AND CASE WHEN %(rule)s = 'latest' THEN d.is_latest ELSE d.is_latest_released END
    ) c ON true
    WHERE i.id <> ALL (t.path)
)
SELECT level, find_number, number, name, revision, state, quantity, unit, total_quantity,
       CASE WHEN revision_id IS NULL THEN 'No revision matches the rule' END AS problem
FROM tree
ORDER BY sort_key;
