-- Find items by part of their number or name, optionally of one type and the types derived from it.
SELECT d.number, d.name, d.item_type, d.revision, d.state, d.released_at
FROM revision_detail d
WHERE d.revision_sequence = coalesce(
        (SELECT x.revision_sequence FROM revision_detail x WHERE x.item_id = d.item_id AND x.is_latest),
        (SELECT max(r.revision_sequence) FROM item_revision r WHERE r.item_id = d.item_id))
  AND (instr(lower(d.number), lower(:search)) OR instr(lower(d.name), lower(:search)))
  AND (:item_type IS NULL OR d.item_type IN (SELECT name FROM subtype WHERE ancestor = :item_type))
ORDER BY d.number
LIMIT 500;
