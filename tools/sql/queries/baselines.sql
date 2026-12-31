-- The Baselines made from any revision of one item.
SELECT b.id, b.name, b.description, d.revision, b.selection_rule, o.created_at, a.name AS created_by
FROM plm.baseline b
JOIN plm.object o ON o.id = b.id
JOIN plm.actor a ON a.id = o.created_by
JOIN plm.revision_detail d ON d.revision_id = b.item_revision_id
WHERE d.number = %(number)s
ORDER BY o.created_at;
