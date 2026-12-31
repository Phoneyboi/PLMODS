-- Find items by part of their number or name, optionally of one type and the types derived from it.
SELECT d.number, d.name, d.item_type, d.revision, d.state, d.released_at
FROM plm.revision_detail d
WHERE (d.is_latest OR NOT EXISTS (SELECT 1 FROM plm.revision_detail x WHERE x.item_id = d.item_id AND x.is_latest)
       AND d.revision_sequence = (SELECT max(revision_sequence) FROM plm.item_revision r WHERE r.item_id = d.item_id))
  AND (d.number ILIKE '%%' || %(search)s || '%%' OR d.name ILIKE '%%' || %(search)s || '%%')
  AND (%(item_type)s::text IS NULL OR d.item_type IN (SELECT plm.subtypes(%(item_type)s)))
ORDER BY d.number
LIMIT 500;
