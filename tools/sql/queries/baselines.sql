-- The Baselines made from any revision of one item.
SELECT b.id, b.name, b.description, d.revision, b.selection_rule, o.created_at, a.name AS created_by
FROM baseline b
JOIN object o ON o.id = b.id
JOIN actor a ON a.id = o.created_by
JOIN revision_detail d ON d.revision_id = b.item_revision_id
WHERE d.number = :number
ORDER BY o.created_at;
